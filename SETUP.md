# Portfolio Tracker - Setup Guide

This guide will help you get the Portfolio Tracker running locally.

## Prerequisites

- Docker and Docker Compose installed
- (Optional) An Ethereum RPC provider API key (Infura, Alchemy, or QuickNode)

## Quick Start (Works Immediately)

The project now includes seed data and will work out-of-the-box with mock Ethereum data!

### 1. Start the Application

```bash
docker-compose up
```

This will:
- Start PostgreSQL with the database schema and seed data
- Start Redis for caching
- Start the Go backend API on port 8080
- Start the React frontend on port 3000

### 2. Access the Application

- **Frontend**: http://localhost:3000
- **Backend API**: http://localhost:8080/api
- **Health Check**: http://localhost:8080/api/health

### 3. Test with Seed Data

The database comes pre-loaded with demo data for these addresses:
- `0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045` (Vitalik's address)
- `0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1` (Sample address)

Try these API endpoints:
```bash
# Get portfolio for Vitalik's address
curl http://localhost:8080/api/portfolio/0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045

# Get transactions
curl http://localhost:8080/api/transactions/0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045

# Health check
curl http://localhost:8080/api/health
```

## Optional: Real Blockchain Integration

To connect to the real Ethereum blockchain:

### 1. Get an RPC Provider API Key

Sign up for a free account at one of these providers:
- [Infura](https://infura.io/) - Free tier available
- [Alchemy](https://www.alchemy.com/) - Free tier available
- [QuickNode](https://www.quicknode.com/) - Free trial available

### 2. Create Environment File

```bash
cp .env.example .env
```

Edit `.env` and add your RPC URL:
```
ETH_RPC_URL=https://mainnet.infura.io/v3/YOUR_ACTUAL_API_KEY
```

### 3. Restart the Application

```bash
docker-compose down
docker-compose up
```

Now you can use real blockchain features:
```bash
# Get real ETH balance
curl http://localhost:8080/api/balance/0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045

# Verify a real transaction (example tx hash)
curl http://localhost:8080/api/verify/0x5c504ed432cb51138bcf09aa5e8a410dd4a1e204ef84bfed1be16dfba1b22060

# Sync portfolio with blockchain
curl -X POST http://localhost:8080/api/sync/0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045
```

## Development

### Build Individual Services

```bash
# Build backend only
docker-compose build backend

# Build frontend only
docker-compose build frontend
```

### View Logs

```bash
# All services
docker-compose logs -f

# Backend only
docker-compose logs -f backend

# Frontend only
docker-compose logs -f frontend
```

### Run Tests

```bash
# Backend tests
cd backend && go test -v ./...

# Frontend tests (if test files exist)
cd frontend && npm test
```

### Add More Seed Data

You can run the additional seed data script:
```bash
docker-compose exec postgres psql -U portfolio_user -d portfolio_tracker -f /seed-data.sql
```

Note: You'll need to mount the seed-data.sql file in docker-compose.yml first.

## Troubleshooting

### Database Connection Issues

If the backend can't connect to PostgreSQL:
```bash
# Check if postgres is healthy
docker-compose ps

# Restart services
docker-compose restart backend
```

### Port Already in Use

If ports 3000, 8080, 5432, or 6379 are already in use, you can modify them in `docker-compose.yml`.

### Clear Everything and Start Fresh

```bash
# Stop and remove all containers and volumes
docker-compose down -v

# Remove images (optional)
docker-compose down --rmi all

# Start fresh
docker-compose up --build
```

## API Endpoints Reference

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /api/health | Health check |
| GET | /api/portfolio/{address} | Get user portfolio (from DB) |
| POST | /api/portfolio | Create portfolio entry |
| GET | /api/transactions/{address} | Get user transactions (from DB) |
| GET | /api/verify/{txHash} | Verify transaction on-chain (requires RPC) |
| GET | /api/balance/{address} | Get real ETH balance (requires RPC) |
| POST | /api/sync/{address} | Sync portfolio with blockchain (requires RPC) |

## Architecture

```
┌─────────────┐     ┌─────────────┐     ┌──────────────┐
│   React     │────▶│   Golang    │────▶│  PostgreSQL  │
│  Frontend   │     │   Backend   │     │   Database   │
│  (Port 3000)│     │  (Port 8080)│     │              │
└─────────────┘     └─────────────┘     └──────────────┘
                           │
                           ├──────────▶ ┌──────────────┐
                           │            │    Redis     │
                           │            │    Cache     │
                           │            └──────────────┘
                           │
                           └──────────▶ ┌──────────────┐
                                        │  Ethereum    │
                                        │  Blockchain  │
                                        └──────────────┘
```

## Next Steps

1. **Explore the frontend**: Open http://localhost:3000 and interact with the UI
2. **Test API endpoints**: Use curl or Postman to test the backend
3. **Add real blockchain data**: Get an RPC provider key for live Ethereum data
4. **Customize**: Modify the code to add your own features
5. **Deploy**: Follow the deployment guide in README.md for AWS deployment

## Getting Help

If you encounter issues:
1. Check the logs: `docker-compose logs -f`
2. Verify all services are healthy: `docker-compose ps`
3. Ensure ports are not in use: `lsof -i :3000,8080,5432,6379`
4. Try a fresh start: `docker-compose down -v && docker-compose up --build`

## Available Make Commands

```bash
make help          # Show all available commands
make build         # Build Docker images
make run           # Run the application
make test          # Run tests
make clean         # Clean up Docker resources
make logs          # View application logs
make status        # Check service status
```

Enjoy building with the Portfolio Tracker!
