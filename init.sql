-- Portfolio Tracker Database Schema
-- PostgreSQL initialization script

-- Enable UUID extension for generating unique IDs
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Create portfolios table
CREATE TABLE IF NOT EXISTS portfolios (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_address VARCHAR(42) NOT NULL,
    token_address VARCHAR(42) NOT NULL,
    token_symbol VARCHAR(20) NOT NULL,
    token_name VARCHAR(100) NOT NULL,
    balance VARCHAR(100) NOT NULL,
    usd_value DECIMAL(20, 2) NOT NULL DEFAULT 0,
    last_updated TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT unique_user_token UNIQUE (user_address, token_address)
);

-- Create transactions table
CREATE TABLE IF NOT EXISTS transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_address VARCHAR(42) NOT NULL,
    transaction_hash VARCHAR(66) NOT NULL UNIQUE,
    block_number BIGINT NOT NULL,
    from_address VARCHAR(42) NOT NULL,
    to_address VARCHAR(42) NOT NULL,
    value VARCHAR(100) NOT NULL,
    gas_used BIGINT NOT NULL,
    timestamp TIMESTAMP WITH TIME ZONE NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'confirmed',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for better query performance
CREATE INDEX IF NOT EXISTS idx_portfolios_user_address ON portfolios(user_address);
CREATE INDEX IF NOT EXISTS idx_portfolios_token_address ON portfolios(token_address);
CREATE INDEX IF NOT EXISTS idx_portfolios_last_updated ON portfolios(last_updated DESC);

CREATE INDEX IF NOT EXISTS idx_transactions_user_address ON transactions(user_address);
CREATE INDEX IF NOT EXISTS idx_transactions_hash ON transactions(transaction_hash);
CREATE INDEX IF NOT EXISTS idx_transactions_timestamp ON transactions(timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_transactions_block_number ON transactions(block_number DESC);

-- Insert seed data for demonstration
-- Using Vitalik's address as example (0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045)
INSERT INTO portfolios (user_address, token_address, token_symbol, token_name, balance, usd_value, last_updated)
VALUES
    ('0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045', '0x0000000000000000000000000000000000000000', 'ETH', 'Ethereum', '1250.5', 3125000.00, CURRENT_TIMESTAMP),
    ('0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045', '0x6B175474E89094C44Da98b954EedeAC495271d0F', 'DAI', 'Dai Stablecoin', '50000.00', 50000.00, CURRENT_TIMESTAMP),
    ('0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045', '0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48', 'USDC', 'USD Coin', '25000.00', 25000.00, CURRENT_TIMESTAMP),
    ('0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045', '0xdAC17F958D2ee523a2206206994597C13D831ec7', 'USDT', 'Tether USD', '15000.00', 15000.00, CURRENT_TIMESTAMP),
    ('0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1', '0x0000000000000000000000000000000000000000', 'ETH', 'Ethereum', '42.75', 106875.00, CURRENT_TIMESTAMP),
    ('0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1', '0x6B175474E89094C44Da98b954EedeAC495271d0F', 'DAI', 'Dai Stablecoin', '5000.50', 5000.50, CURRENT_TIMESTAMP),
    ('0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1', '0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48', 'USDC', 'USD Coin', '2500.00', 2500.00, CURRENT_TIMESTAMP)
ON CONFLICT (user_address, token_address) DO NOTHING;

-- Insert sample transactions
INSERT INTO transactions (user_address, transaction_hash, block_number, from_address, to_address, value, gas_used, timestamp, status)
VALUES
    ('0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045', '0x8f3a2b5c9d1e4f6a8b7c9d2e3f4a5b6c7d8e9f0a1b2c3d4e5f6a7b8c9d0e1f2a', 18500000, '0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045', '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1', '1000000000000000000', 21000, CURRENT_TIMESTAMP - INTERVAL '2 days', 'confirmed'),
    ('0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045', '0x1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b', 18499500, '0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045', '0x1234567890123456789012345678901234567890', '5000000000000000000', 21000, CURRENT_TIMESTAMP - INTERVAL '3 days', 'confirmed'),
    ('0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1', '0x2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c', 18501200, '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1', '0xabcdefabcdefabcdefabcdefabcdefabcdefabcd', '2500000000000000000', 21000, CURRENT_TIMESTAMP - INTERVAL '1 day', 'confirmed'),
    ('0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1', '0x3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c4d', 18502000, '0x0000000000000000000000000000000000000000', '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1', '10000000000000000000', 21000, CURRENT_TIMESTAMP - INTERVAL '12 hours', 'confirmed')
ON CONFLICT (transaction_hash) DO NOTHING;

-- Grant necessary permissions
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO portfolio_user;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO portfolio_user;
