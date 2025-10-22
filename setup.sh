#!/bin/bash

# Make sure you're in portfolio-tracker directory
cd ~/Downloads/portfolio-tracker

# Create backend/Dockerfile
cat > backend/Dockerfile << 'EOF'
FROM golang:1.21-alpine

WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download || echo "No go.mod yet"

COPY . .
RUN go mod init portfolio-tracker 2>/dev/null || true
RUN go get github.com/ethereum/go-ethereum@latest
RUN go get github.com/go-redis/redis/v8
RUN go get github.com/gorilla/mux
RUN go get github.com/gorilla/handlers
RUN go get github.com/jackc/pgx/v4
RUN go get github.com/joho/godotenv

EXPOSE 8080
CMD ["go", "run", "main.go"]
EOF

# Create frontend/Dockerfile
cat > frontend/Dockerfile << 'EOF'
FROM node:18-alpine

WORKDIR /app
COPY package*.json ./
RUN npm install 2>/dev/null || echo "No package.json yet"

COPY . .
EXPOSE 3000
CMD ["npm", "start"]
EOF

# Create frontend/package.json
cat > frontend/package.json << 'EOF'
{
  "name": "portfolio-tracker-frontend",
  "version": "1.0.0",
  "private": true,
  "dependencies": {
    "react": "^18.2.0",
    "react-dom": "^18.2.0",
    "react-scripts": "5.0.1",
    "lucide-react": "^0.292.0",
    "web3": "^4.2.2"
  },
  "scripts": {
    "start": "react-scripts start",
    "build": "react-scripts build",
    "test": "react-scripts test",
    "eject": "react-scripts eject"
  },
  "eslintConfig": {
    "extends": ["react-app"]
  },
  "browserslist": {
    "production": [">0.2%", "not dead", "not op_mini all"],
    "development": ["last 1 chrome version", "last 1 firefox version", "last 1 safari version"]
  }
}
EOF

# Create frontend/tailwind.config.js
cat > frontend/tailwind.config.js << 'EOF'
module.exports = {
  content: [
    "./src/**/*.{js,jsx,ts,tsx}",
  ],
  theme: {
    extend: {},
  },
  plugins: [],
}
EOF

# Create frontend/src/index.css
mkdir -p frontend/src
cat > frontend/src/index.css << 'EOF'
@tailwind base;
@tailwind components;
@tailwind utilities;

body {
  margin: 0;
  font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', 'Roboto', 'Oxygen',
    'Ubuntu', 'Cantarell', 'Fira Sans', 'Droid Sans', 'Helvetica Neue',
    sans-serif;
  -webkit-font-smoothing: antialiased;
  -moz-osx-font-smoothing: grayscale;
}
EOF

# Create frontend/src/index.js
cat > frontend/src/index.js << 'EOF'
import React from 'react';
import ReactDOM from 'react-dom/client';
import './index.css';
import App from './App';

const root = ReactDOM.createRoot(document.getElementById('root'));
root.render(
  <React.StrictMode>
    <App />
  </React.StrictMode>
);
EOF

# Create frontend/public/index.html
mkdir -p frontend/public
cat > frontend/public/index.html << 'EOF'
<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <meta name="theme-color" content="#000000" />
    <meta name="description" content="Decentralized Portfolio Tracker" />
    <title>DeFi Portfolio Tracker</title>
  </head>
  <body>
    <noscript>You need to enable JavaScript to run this app.</noscript>
    <div id="root"></div>
  </body>
</html>
EOF

# Create backend/go.mod
cat > backend/go.mod << 'EOF'
module portfolio-tracker

go 1.21

require (
    github.com/ethereum/go-ethereum v1.13.5
    github.com/go-redis/redis/v8 v8.11.5
    github.com/gorilla/mux v1.8.1
    github.com/gorilla/handlers v1.5.2
    github.com/jackc/pgx/v4 v4.18.1
    github.com/joho/godotenv v1.5.1
)
EOF

# Create .env file
cat > .env << 'EOF'
ETH_RPC_URL=https://mainnet.infura.io/v3/YOUR_INFURA_KEY
DATABASE_URL=postgres://portfolio_user:portfolio_pass@postgres:5432/portfolio_tracker
REDIS_URL=redis:6379
PORT=8080
EOF

# Create init.sql
cat > init.sql << 'EOF'
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

CREATE TABLE IF NOT EXISTS portfolios (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_address VARCHAR(42) NOT NULL,
    token_address VARCHAR(42) NOT NULL,
    token_symbol VARCHAR(10) NOT NULL,
    token_name VARCHAR(100) NOT NULL,
    balance DECIMAL(36, 18) NOT NULL,
    usd_value DECIMAL(20, 2),
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_portfolio_user_address ON portfolios(user_address);

CREATE TABLE IF NOT EXISTS transactions (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_address VARCHAR(42) NOT NULL,
    transaction_hash VARCHAR(66) UNIQUE NOT NULL,
    block_number BIGINT NOT NULL,
    from_address VARCHAR(42) NOT NULL,
    to_address VARCHAR(42) NOT NULL,
    value DECIMAL(36, 18) NOT NULL,
    gas_used BIGINT,
    timestamp TIMESTAMP NOT NULL,
    status VARCHAR(20) DEFAULT 'pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_tx_user_address ON transactions(user_address);
CREATE INDEX idx_tx_hash ON transactions(transaction_hash);
EOF

# Update docker-compose.yml to not require build
cat > docker-compose.yml << 'EOF'
services:
  postgres:
    image: postgres:15-alpine
    environment:
      POSTGRES_USER: portfolio_user
      POSTGRES_PASSWORD: portfolio_pass
      POSTGRES_DB: portfolio_tracker
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./init.sql:/docker-entrypoint-initdb.d/init.sql
    ports:
      - "5432:5432"
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U portfolio_user"]
      interval: 5s
      timeout: 5s
      retries: 5

  redis:
    image: redis:7-alpine
    command: redis-server --appendonly yes
    volumes:
      - redis_data:/data
    ports:
      - "6379:6379"
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 5s
      timeout: 3s
      retries: 5

  backend:
    build:
      context: ./backend
      dockerfile: Dockerfile
    environment:
      DATABASE_URL: postgres://portfolio_user:portfolio_pass@postgres:5432/portfolio_tracker
      REDIS_URL: redis:6379
      ETH_RPC_URL: https://mainnet.infura.io/v3/YOUR_KEY
      PORT: 8080
    ports:
      - "8080:8080"
    depends_on:
      postgres:
        condition: service_healthy
      redis:
        condition: service_healthy
    volumes:
      - ./backend:/app

  frontend:
    build:
      context: ./frontend
      dockerfile: Dockerfile
    environment:
      REACT_APP_API_URL: http://localhost:8080/api
    ports:
      - "3000:3000"
    depends_on:
      - backend
    volumes:
      - ./frontend/src:/app/src
      - ./frontend/public:/app/public

volumes:
  postgres_data:
  redis_data:
EOF

echo "✅ All files created successfully!"
echo ""
echo "Now you need to:"
echo "1. Copy the backend code from the artifact to backend/main.go"
echo "2. Copy the frontend code from the artifact to frontend/src/App.js"
echo "3. Run: docker-compose up --build"