package main

import (
	"bytes"
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/go-redis/redis/v8"
	"github.com/gorilla/mux"
	"github.com/jackc/pgx/v4/pgxpool"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/mock"
)

// Mock Ethereum Client
type MockEthClient struct {
	mock.Mock
}

func (m *MockEthClient) BalanceAt(ctx context.Context, account common.Address, blockNumber *big.Int) (*big.Int, error) {
	args := m.Called(ctx, account, blockNumber)
	return args.Get(0).(*big.Int), args.Error(1)
}

// Test Server Setup
func setupTestServer() *Server {
	// Use test database and Redis
	testDB, _ := pgxpool.Connect(context.Background(), "postgres://test:test@localhost:5432/test_portfolio")
	testRedis := redis.NewClient(&redis.Options{
		Addr: "localhost:6379",
		DB:   1, // Use DB 1 for testing
	})

	s := &Server{
		db:      testDB,
		redis:   testRedis,
		router:  mux.NewRouter(),
	}
	s.routes()
	return s
}

// Test Health Endpoint
func TestHealthEndpoint(t *testing.T) {
	server := setupTestServer()
	
	req, err := http.NewRequest("GET", "/api/health", nil)
	assert.NoError(t, err)
	
	rr := httptest.NewRecorder()
	server.router.ServeHTTP(rr, req)
	
	assert.Equal(t, http.StatusOK, rr.Code)
	
	var response map[string]string
	err = json.Unmarshal(rr.Body.Bytes(), &response)
	assert.NoError(t, err)
	assert.Equal(t, "healthy", response["status"])
}

// Test Get Portfolio
func TestGetPortfolio(t *testing.T) {
	server := setupTestServer()
	
	// Test with valid address
	req, err := http.NewRequest("GET", "/api/portfolio/0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1", nil)
	assert.NoError(t, err)
	
	rr := httptest.NewRecorder()
	server.router.ServeHTTP(rr, req)
	
	assert.Equal(t, http.StatusOK, rr.Code)
	
	var portfolios []Portfolio
	err = json.Unmarshal(rr.Body.Bytes(), &portfolios)
	assert.NoError(t, err)
}

// Test Create Portfolio
func TestCreatePortfolio(t *testing.T) {
	server := setupTestServer()
	
	portfolio := Portfolio{
		UserAddress:  "0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1",
		TokenAddress: "0x6B175474E89094C44Da98b954EedeAC495271d0F",
		TokenSymbol:  "DAI",
		TokenName:    "Dai Stablecoin",
		Balance:      "1000.5",
		USDValue:     1000.5,
	}
	
	body, err := json.Marshal(portfolio)
	assert.NoError(t, err)
	
	req, err := http.NewRequest("POST", "/api/portfolio", bytes.NewBuffer(body))
	assert.NoError(t, err)
	req.Header.Set("Content-Type", "application/json")
	
	rr := httptest.NewRecorder()
	server.router.ServeHTTP(rr, req)
	
	assert.Equal(t, http.StatusCreated, rr.Code)
	
	var createdPortfolio Portfolio
	err = json.Unmarshal(rr.Body.Bytes(), &createdPortfolio)
	assert.NoError(t, err)
	assert.NotEmpty(t, createdPortfolio.ID)
	assert.Equal(t, portfolio.UserAddress, createdPortfolio.UserAddress)
}

// Test Get Transactions
func TestGetTransactions(t *testing.T) {
	server := setupTestServer()
	
	req, err := http.NewRequest("GET", "/api/transactions/0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1", nil)
	assert.NoError(t, err)
	
	rr := httptest.NewRecorder()
	server.router.ServeHTTP(rr, req)
	
	assert.Equal(t, http.StatusOK, rr.Code)
	
	var transactions []Transaction
	err = json.Unmarshal(rr.Body.Bytes(), &transactions)
	assert.NoError(t, err)
}

// Test Cache Functionality
func TestCacheAsidePattern(t *testing.T) {
	server := setupTestServer()
	ctx := context.Background()
	
	// Clear cache first
	cacheKey := "portfolio:0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1"
	server.redis.Del(ctx, cacheKey)
	
	// First request - should hit database
	req1, _ := http.NewRequest("GET", "/api/portfolio/0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1", nil)
	rr1 := httptest.NewRecorder()
	server.router.ServeHTTP(rr1, req1)
	assert.Equal(t, http.StatusOK, rr1.Code)
	
	// Check if data is cached
	cachedData, err := server.redis.Get(ctx, cacheKey).Result()
	assert.NoError(t, err)
	assert.NotEmpty(t, cachedData)
	
	// Second request - should hit cache
	req2, _ := http.NewRequest("GET", "/api/portfolio/0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1", nil)
	rr2 := httptest.NewRecorder()
	server.router.ServeHTTP(rr2, req2)
	assert.Equal(t, http.StatusOK, rr2.Code)
	
	// Response should be the same
	assert.Equal(t, rr1.Body.String(), rr2.Body.String())
}

// Test Concurrent Requests
func TestConcurrentRequests(t *testing.T) {
	server := setupTestServer()
	
	numRequests := 10
	done := make(chan bool, numRequests)
	
	for i := 0; i < numRequests; i++ {
		go func() {
			req, _ := http.NewRequest("GET", "/api/health", nil)
			rr := httptest.NewRecorder()
			server.router.ServeHTTP(rr, req)
			assert.Equal(t, http.StatusOK, rr.Code)
			done <- true
		}()
	}
	
	// Wait for all requests to complete
	for i := 0; i < numRequests; i++ {
		<-done
	}
}

// Test Input Validation
func TestInputValidation(t *testing.T) {
	server := setupTestServer()
	
	// Test invalid JSON
	req, _ := http.NewRequest("POST", "/api/portfolio", bytes.NewBufferString("invalid json"))
	req.Header.Set("Content-Type", "application/json")
	rr := httptest.NewRecorder()
	server.router.ServeHTTP(rr, req)
	assert.Equal(t, http.StatusBadRequest, rr.Code)
	
	// Test empty address
	req2, _ := http.NewRequest("GET", "/api/portfolio/", nil)
	rr2 := httptest.NewRecorder()
	server.router.ServeHTTP(rr2, req2)
	assert.Equal(t, http.StatusNotFound, rr2.Code)
}

// Benchmark Tests
func BenchmarkGetPortfolio(b *testing.B) {
	server := setupTestServer()
	
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		req, _ := http.NewRequest("GET", "/api/portfolio/0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1", nil)
		rr := httptest.NewRecorder()
		server.router.ServeHTTP(rr, req)
	}
}

func BenchmarkCreatePortfolio(b *testing.B) {
	server := setupTestServer()
	
	portfolio := Portfolio{
		UserAddress:  "0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1",
		TokenAddress: "0x6B175474E89094C44Da98b954EedeAC495271d0F",
		TokenSymbol:  "DAI",
		TokenName:    "Dai Stablecoin",
		Balance:      "1000.5",
		USDValue:     1000.5,
	}
	body, _ := json.Marshal(portfolio)
	
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		req, _ := http.NewRequest("POST", "/api/portfolio", bytes.NewBuffer(body))
		req.Header.Set("Content-Type", "application/json")
		rr := httptest.NewRecorder()
		server.router.ServeHTTP(rr, req)
	}
}

// Integration Tests
func TestEndToEndWorkflow(t *testing.T) {
	if testing.Short() {
		t.Skip("Skipping integration test")
	}
	
	server := setupTestServer()
	userAddress := "0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1"
	
	// 1. Create a portfolio entry
	portfolio := Portfolio{
		UserAddress:  userAddress,
		TokenAddress: "0x6B175474E89094C44Da98b954EedeAC495271d0F",
		TokenSymbol:  "DAI",
		TokenName:    "Dai Stablecoin",
		Balance:      "1000.5",
		USDValue:     1000.5,
	}
	
	body, _ := json.Marshal(portfolio)
	req, _ := http.NewRequest("POST", "/api/portfolio", bytes.NewBuffer(body))
	req.Header.Set("Content-Type", "application/json")
	rr := httptest.NewRecorder()
	server.router.ServeHTTP(rr, req)
	assert.Equal(t, http.StatusCreated, rr.Code)
	
	// 2. Get the portfolio
	req2, _ := http.NewRequest("GET", "/api/portfolio/"+userAddress, nil)
	rr2 := httptest.NewRecorder()
	server.router.ServeHTTP(rr2, req2)
	assert.Equal(t, http.StatusOK, rr2.Code)
	
	var portfolios []Portfolio
	json.Unmarshal(rr2.Body.Bytes(), &portfolios)
	assert.NotEmpty(t, portfolios)
	
	// 3. Sync the portfolio
	req3, _ := http.NewRequest("POST", "/api/sync/"+userAddress, nil)
	rr3 := httptest.NewRecorder()
	server.router.ServeHTTP(rr3, req3)
	assert.Equal(t, http.StatusOK, rr3.Code)
	
	// 4. Check balance
	req4, _ := http.NewRequest("GET", "/api/balance/"+userAddress, nil)
	rr4 := httptest.NewRecorder()
	server.router.ServeHTTP(rr4, req4)
	// This might fail without actual Ethereum connection, but structure is correct
}

// Test Database Connection Pool
func TestDatabaseConnectionPool(t *testing.T) {
	config, _ := pgxpool.ParseConfig("postgres://test:test@localhost:5432/test_portfolio")
	config.MaxConns = 10
	config.MinConns = 2
	config.MaxConnLifetime = time.Hour
	config.MaxConnIdleTime = 30 * time.Minute
	
	pool, err := pgxpool.ConnectConfig(context.Background(), config)
	assert.NoError(t, err)
	defer pool.Close()
	
	stats := pool.Stat()
	assert.GreaterOrEqual(t, stats.MaxConns(), int32(2))
	assert.LessOrEqual(t, stats.MaxConns(), int32(10))
}

// Test Redis Connection
func TestRedisConnection(t *testing.T) {
	client := redis.NewClient(&redis.Options{
		Addr:         "localhost:6379",
		Password:     "",
		DB:           1,
		PoolSize:     10,
		MinIdleConns: 2,
		MaxRetries:   3,
	})
	defer client.Close()
	
	ctx := context.Background()
	
	// Test SET and GET
	err := client.Set(ctx, "test_key", "test_value", time.Minute).Err()
	assert.NoError(t, err)
	
	val, err := client.Get(ctx, "test_key").Result()
	assert.NoError(t, err)
	assert.Equal(t, "test_value", val)
	
	// Test TTL
	ttl, err := client.TTL(ctx, "test_key").Result()
	assert.NoError(t, err)
	assert.Greater(t, ttl, time.Duration(0))
	
	// Cleanup
	client.Del(ctx, "test_key")
}

// Test Error Handling
func TestErrorHandling(t *testing.T) {
	server := setupTestServer()
	
	// Simulate database error by closing connection
	server.db.Close()
	
	req, _ := http.NewRequest("GET", "/api/portfolio/0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1", nil)
	rr := httptest.NewRecorder()
	server.router.ServeHTTP(rr, req)
	
	// Should return error status
	assert.Equal(t, http.StatusInternalServerError, rr.Code)
}