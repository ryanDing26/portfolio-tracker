-- Additional Seed Data for Portfolio Tracker Demo
-- This file can be used to add more demo data beyond the initial seed data

-- Add more sample wallets and portfolios
INSERT INTO portfolios (user_address, token_address, token_symbol, token_name, balance, usd_value, last_updated)
VALUES
    -- Whale wallet example
    ('0x47ac0Fb4F2D84898e4D9E7b4DaB3C24507a6D503', '0x0000000000000000000000000000000000000000', 'ETH', 'Ethereum', '5000.25', 12500625.00, CURRENT_TIMESTAMP),
    ('0x47ac0Fb4F2D84898e4D9E7b4DaB3C24507a6D503', '0x6B175474E89094C44Da98b954EedeAC495271d0F', 'DAI', 'Dai Stablecoin', '100000.00', 100000.00, CURRENT_TIMESTAMP),
    ('0x47ac0Fb4F2D84898e4D9E7b4DaB3C24507a6D503', '0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48', 'USDC', 'USD Coin', '75000.00', 75000.00, CURRENT_TIMESTAMP),

    -- Moderate portfolio
    ('0x1234567890123456789012345678901234567890', '0x0000000000000000000000000000000000000000', 'ETH', 'Ethereum', '12.5', 31250.00, CURRENT_TIMESTAMP),
    ('0x1234567890123456789012345678901234567890', '0x6B175474E89094C44Da98b954EedeAC495271d0F', 'DAI', 'Dai Stablecoin', '1000.00', 1000.00, CURRENT_TIMESTAMP),

    -- Small portfolio
    ('0xabcdefabcdefabcdefabcdefabcdefabcdefabcd', '0x0000000000000000000000000000000000000000', 'ETH', 'Ethereum', '0.5', 1250.00, CURRENT_TIMESTAMP),
    ('0xabcdefabcdefabcdefabcdefabcdefabcdefabcd', '0xdAC17F958D2ee523a2206206994597C13D831ec7', 'USDT', 'Tether USD', '500.00', 500.00, CURRENT_TIMESTAMP)
ON CONFLICT (user_address, token_address) DO UPDATE
SET
    balance = EXCLUDED.balance,
    usd_value = EXCLUDED.usd_value,
    last_updated = EXCLUDED.last_updated;

-- Add more sample transactions
INSERT INTO transactions (user_address, transaction_hash, block_number, from_address, to_address, value, gas_used, timestamp, status)
VALUES
    ('0x47ac0Fb4F2D84898e4D9E7b4DaB3C24507a6D503', '0xabcd1234abcd1234abcd1234abcd1234abcd1234abcd1234abcd1234abcd1234', 18503000, '0x47ac0Fb4F2D84898e4D9E7b4DaB3C24507a6D503', '0xd8dA6BF26964aF9D7eEd9e03E53415D37aA96045', '100000000000000000000', 21000, CURRENT_TIMESTAMP - INTERVAL '5 hours', 'confirmed'),
    ('0x1234567890123456789012345678901234567890', '0x5678efab5678efab5678efab5678efab5678efab5678efab5678efab5678efab', 18502500, '0x0000000000000000000000000000000000000000', '0x1234567890123456789012345678901234567890', '5000000000000000000', 21000, CURRENT_TIMESTAMP - INTERVAL '8 hours', 'confirmed'),
    ('0xabcdefabcdefabcdefabcdefabcdefabcdefabcd', '0x9012cdef9012cdef9012cdef9012cdef9012cdef9012cdef9012cdef9012cdef', 18502800, '0xabcdefabcdefabcdefabcdefabcdefabcdefabcd', '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1', '250000000000000000', 21000, CURRENT_TIMESTAMP - INTERVAL '6 hours', 'confirmed')
ON CONFLICT (transaction_hash) DO NOTHING;

-- Display summary
SELECT 'Seed data loaded successfully!' as message;
SELECT COUNT(*) as total_portfolios FROM portfolios;
SELECT COUNT(*) as total_transactions FROM transactions;
SELECT COUNT(DISTINCT user_address) as unique_wallets FROM portfolios;
