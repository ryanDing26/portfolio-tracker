package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"math/big"
	"net/http"
	"os"
	"time"

	"github.com/gorilla/mux"
	"github.com/gorilla/handlers"
	"github.com/ethereum/go-ethereum/common"
	"github.com/ethereum/go-ethereum/ethclient"
	"github.com/go-redis/redis/v8"
	"github.com/jackc/pgx/v4/pgxpool"
	"github.com/joho/godotenv"
)

type Portfolio struct {
	ID            string    `json:"id"`
	UserAddress   string    `json:"user_address"`
	TokenAddress  string    `json:"token_address"`
	TokenSymbol   string    `json:"token_symbol"`
	TokenName     string    `json:"token_name"`
	Balance       string    `json:"balance"`
	USDValue      float64   `json:"usd_value"`
	LastUpdated   time.Time `json:"last_updated"`
}

type Transaction struct {
	ID              string    `json:"id"`
	UserAddress     string    `json:"user_address"`
	TransactionHash string    `json:"transaction_hash"`
	BlockNumber     uint64    `json:"block_number"`
	FromAddress     string    `json:"from_address"`
	ToAddress       string    `json:"to_address"`
	Value           string    `json:"value"`
	GasUsed         uint64    `json:"gas_used"`
	Timestamp       time.Time `json:"timestamp"`
	Status          string    `json:"status"`
}

type Server struct {
	db          *pgxpool.Pool
	redis       *redis.Client
	ethClient   *ethclient.Client
	router      *mux.Router
}

func NewServer() (*Server, error) {
	godotenv.Load()
	
	// Initialize PostgreSQL
	dbURL := os.Getenv("DATABASE_URL")
	if dbURL == "" {
		dbURL = "postgres://user:password@localhost:5432/portfolio_tracker"
	}
	
	db, err := pgxpool.Connect(context.Background(), dbURL)
	if err != nil {
		return nil, fmt.Errorf("unable to connect to database: %v", err)
	}
	
	// Initialize Redis
	redisAddr := os.Getenv("REDIS_URL")
	if redisAddr == "" {
		redisAddr = "localhost:6379"
	}
	
	rdb := redis.NewClient(&redis.Options{
		Addr:     redisAddr,
		Password: os.Getenv("REDIS_PASSWORD"),
		DB:       0,
	})
	
	// Initialize Ethereum client
	ethURL := os.Getenv("ETH_RPC_URL")
	if ethURL == "" {
		ethURL = "https://mainnet.infura.io/v3/YOUR_INFURA_KEY"
	}
	
	ethClient, err := ethclient.Dial(ethURL)
	if err != nil {
		return nil, fmt.Errorf("failed to connect to Ethereum client: %v", err)
	}
	
	s := &Server{
		db:        db,
		redis:     rdb,
		ethClient: ethClient,
		router:    mux.NewRouter(),
	}
	
	s.routes()
	return s, nil
}

func (s *Server) routes() {
	s.router.HandleFunc("/api/health", s.handleHealth).Methods("GET")
	s.router.HandleFunc("/api/portfolio/{address}", s.handleGetPortfolio).Methods("GET")
	s.router.HandleFunc("/api/portfolio", s.handleCreatePortfolio).Methods("POST")
	s.router.HandleFunc("/api/transactions/{address}", s.handleGetTransactions).Methods("GET")
	s.router.HandleFunc("/api/verify/{txHash}", s.handleVerifyTransaction).Methods("GET")
	s.router.HandleFunc("/api/balance/{address}", s.handleGetBalance).Methods("GET")
	s.router.HandleFunc("/api/sync/{address}", s.handleSyncPortfolio).Methods("POST")
}

func (s *Server) handleHealth(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(map[string]string{"status": "healthy"})
}

func (s *Server) handleGetPortfolio(w http.ResponseWriter, r *http.Request) {
	vars := mux.Vars(r)
	address := vars["address"]
	
	ctx := context.Background()
	cacheKey := fmt.Sprintf("portfolio:%s", address)
	
	// Try Redis cache first (cache-aside pattern)
	cachedData, err := s.redis.Get(ctx, cacheKey).Result()
	if err == nil {
		w.Header().Set("Content-Type", "application/json")
		w.Write([]byte(cachedData))
		return
	}
	
	// Query PostgreSQL
	query := `
		SELECT id, user_address, token_address, token_symbol, token_name, 
		       balance, usd_value, last_updated 
		FROM portfolios 
		WHERE user_address = $1
	`
	
	rows, err := s.db.Query(ctx, query, address)
	if err != nil {
		http.Error(w, "Failed to fetch portfolio", http.StatusInternalServerError)
		return
	}
	defer rows.Close()
	
	portfolios := []Portfolio{}
	for rows.Next() {
		var p Portfolio
		err := rows.Scan(&p.ID, &p.UserAddress, &p.TokenAddress, 
			&p.TokenSymbol, &p.TokenName, &p.Balance, &p.USDValue, &p.LastUpdated)
		if err != nil {
			continue
		}
		portfolios = append(portfolios, p)
	}
	
	// Cache the result
	jsonData, _ := json.Marshal(portfolios)
	s.redis.Set(ctx, cacheKey, jsonData, 5*time.Minute)
	
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(portfolios)
}

func (s *Server) handleCreatePortfolio(w http.ResponseWriter, r *http.Request) {
	var p Portfolio
	if err := json.NewDecoder(r.Body).Decode(&p); err != nil {
		http.Error(w, "Invalid request body", http.StatusBadRequest)
		return
	}
	
	ctx := context.Background()
	query := `
		INSERT INTO portfolios (user_address, token_address, token_symbol, 
		                        token_name, balance, usd_value, last_updated)
		VALUES ($1, $2, $3, $4, $5, $6, $7)
		RETURNING id
	`
	
	var id string
	err := s.db.QueryRow(ctx, query, p.UserAddress, p.TokenAddress, 
		p.TokenSymbol, p.TokenName, p.Balance, p.USDValue, time.Now()).Scan(&id)
	
	if err != nil {
		http.Error(w, "Failed to create portfolio", http.StatusInternalServerError)
		return
	}
	
	// Invalidate cache
	cacheKey := fmt.Sprintf("portfolio:%s", p.UserAddress)
	s.redis.Del(ctx, cacheKey)
	
	p.ID = id
	p.LastUpdated = time.Now()
	
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(http.StatusCreated)
	json.NewEncoder(w).Encode(p)
}

func (s *Server) handleGetTransactions(w http.ResponseWriter, r *http.Request) {
	vars := mux.Vars(r)
	address := vars["address"]
	
	ctx := context.Background()
	cacheKey := fmt.Sprintf("transactions:%s", address)
	
	// Check cache
	cachedData, err := s.redis.Get(ctx, cacheKey).Result()
	if err == nil {
		w.Header().Set("Content-Type", "application/json")
		w.Write([]byte(cachedData))
		return
	}
	
	query := `
		SELECT id, user_address, transaction_hash, block_number, 
		       from_address, to_address, value, gas_used, timestamp, status
		FROM transactions 
		WHERE user_address = $1 
		ORDER BY timestamp DESC 
		LIMIT 100
	`
	
	rows, err := s.db.Query(ctx, query, address)
	if err != nil {
		http.Error(w, "Failed to fetch transactions", http.StatusInternalServerError)
		return
	}
	defer rows.Close()
	
	transactions := []Transaction{}
	for rows.Next() {
		var t Transaction
		err := rows.Scan(&t.ID, &t.UserAddress, &t.TransactionHash, 
			&t.BlockNumber, &t.FromAddress, &t.ToAddress, &t.Value, 
			&t.GasUsed, &t.Timestamp, &t.Status)
		if err != nil {
			continue
		}
		transactions = append(transactions, t)
	}
	
	// Cache result
	jsonData, _ := json.Marshal(transactions)
	s.redis.Set(ctx, cacheKey, jsonData, 3*time.Minute)
	
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(transactions)
}

func (s *Server) handleVerifyTransaction(w http.ResponseWriter, r *http.Request) {
	vars := mux.Vars(r)
	txHash := vars["txHash"]
	
	ctx := context.Background()
	
	// Verify transaction on blockchain
	tx, isPending, err := s.ethClient.TransactionByHash(ctx, common.HexToHash(txHash))
	if err != nil {
		http.Error(w, "Transaction not found", http.StatusNotFound)
		return
	}
	
	result := map[string]interface{}{
		"hash":      tx.Hash().Hex(),
		"isPending": isPending,
		"value":     tx.Value().String(),
		"gas":       tx.Gas(),
		"gasPrice":  tx.GasPrice().String(),
		"nonce":     tx.Nonce(),
	}
	
	if !isPending {
		receipt, err := s.ethClient.TransactionReceipt(ctx, tx.Hash())
		if err == nil {
			result["status"] = receipt.Status
			result["blockNumber"] = receipt.BlockNumber.Uint64()
			result["gasUsed"] = receipt.GasUsed
		}
	}
	
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(result)
}

func (s *Server) handleGetBalance(w http.ResponseWriter, r *http.Request) {
	vars := mux.Vars(r)
	address := vars["address"]
	
	ctx := context.Background()
	
	// Get ETH balance from blockchain
	account := common.HexToAddress(address)
	balance, err := s.ethClient.BalanceAt(ctx, account, nil)
	if err != nil {
		http.Error(w, "Failed to get balance", http.StatusInternalServerError)
		return
	}
	
	// Convert wei to ether
	fbalance := new(big.Float)
	fbalance.SetString(balance.String())
	ethValue := new(big.Float).Quo(fbalance, big.NewFloat(1e18))
	
	result := map[string]interface{}{
		"address":    address,
		"balanceWei": balance.String(),
		"balanceETH": ethValue.String(),
		"timestamp":  time.Now(),
	}
	
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(result)
}

func (s *Server) handleSyncPortfolio(w http.ResponseWriter, r *http.Request) {
	vars := mux.Vars(r)
	address := vars["address"]
	
	ctx := context.Background()
	
	// Get latest block number
	blockNumber, err := s.ethClient.BlockNumber(ctx)
	if err != nil {
		http.Error(w, "Failed to sync", http.StatusInternalServerError)
		return
	}
	
	// Invalidate caches
	s.redis.Del(ctx, fmt.Sprintf("portfolio:%s", address))
	s.redis.Del(ctx, fmt.Sprintf("transactions:%s", address))
	
	result := map[string]interface{}{
		"address":     address,
		"syncedBlock": blockNumber,
		"timestamp":   time.Now(),
		"status":      "synced",
	}
	
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(result)
}

func main() {
	server, err := NewServer()
	if err != nil {
		log.Fatal(err)
	}
	defer server.db.Close()
	
	// Setup CORS
	cors := handlers.CORS(
		handlers.AllowedOrigins([]string{"*"}),
		handlers.AllowedMethods([]string{"GET", "POST", "PUT", "DELETE", "OPTIONS"}),
		handlers.AllowedHeaders([]string{"Content-Type", "Authorization"}),
	)
	
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	
	log.Printf("Server starting on port %s", port)
	if err := http.ListenAndServe(":"+port, cors(server.router)); err != nil {
		log.Fatal(err)
	}
}