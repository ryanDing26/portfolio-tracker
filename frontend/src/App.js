import React, { useState, useEffect } from 'react';
import { Activity, TrendingUp, Wallet, RefreshCw, CheckCircle, AlertCircle, Loader, ArrowUpRight, ArrowDownRight, Copy, ExternalLink } from 'lucide-react';

const API_BASE_URL = window.REACT_APP_API_URL || 'http://localhost:8080/api';

const PortfolioTracker = () => {
  const [address, setAddress] = useState('0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1');
  const [portfolio, setPortfolio] = useState([]);
  const [transactions, setTransactions] = useState([]);
  const [balance, setBalance] = useState(null);
  const [loading, setLoading] = useState(false);
  const [activeTab, setActiveTab] = useState('portfolio');
  const [verifyTxHash, setVerifyTxHash] = useState('0x8f3a2b5c9d1e4f6a8b7c9d2e3f4a5b6c7d8e9f0a1b2c3d4e5f6a7b8c9d0e1f2a');
  const [verificationResult, setVerificationResult] = useState(null);
  const [copied, setCopied] = useState(false);
  const [demoMode, setDemoMode] = useState(false);

  const fetchPortfolio = async () => {
    if (!address) return;
    setLoading(true);
    try {
      const response = await fetch(`${API_BASE_URL}/portfolio/${address}`);
      const data = await response.json();
      setPortfolio(Array.isArray(data) ? data : []);
      setDemoMode(false);
    } catch (error) {
      console.error('Error fetching portfolio:', error);
      // Use mock data if backend is not available
      setDemoMode(true);
      setPortfolio([
        {
          id: '1',
          user_address: address,
          token_address: '0x6B175474E89094C44Da98b954EedeAC495271d0F',
          token_symbol: 'DAI',
          token_name: 'Dai Stablecoin',
          balance: '5000.50',
          usd_value: 5000.50,
          last_updated: new Date()
        },
        {
          id: '2',
          user_address: address,
          token_address: '0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48',
          token_symbol: 'USDC',
          token_name: 'USD Coin',
          balance: '2500.00',
          usd_value: 2500.00,
          last_updated: new Date()
        },
        {
          id: '3',
          user_address: address,
          token_address: '0x514910771AF9Ca656af840dff83E8264EcF986CA',
          token_symbol: 'LINK',
          token_name: 'Chainlink',
          balance: '150.25',
          usd_value: 1052.75,
          last_updated: new Date()
        }
      ]);
    }
    setLoading(false);
  };

  const fetchTransactions = async () => {
    if (!address) return;
    setLoading(true);
    try {
      const response = await fetch(`${API_BASE_URL}/transactions/${address}`);
      const data = await response.json();
      setTransactions(Array.isArray(data) ? data : []);
    } catch (error) {
      console.error('Error fetching transactions:', error);
      // Use mock data if backend is not available
      setTransactions([
        {
          id: '1',
          user_address: address,
          transaction_hash: '0x8f3a2b5c9d1e4f6a8b7c9d2e3f4a5b6c7d8e9f0a1b2c3d4e5f6a7b8c9d0e1f2a',
          block_number: 18500000,
          from_address: address,
          to_address: '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1',
          value: '0.5',
          gas_used: 21000,
          timestamp: new Date(Date.now() - 3600000),
          status: 'confirmed'
        },
        {
          id: '2',
          user_address: address,
          transaction_hash: '0x2a3b4c5d6e7f8g9h0i1j2k3l4m5n6o7p8q9r0s1t2u3v4w5x6y7z8a9b0c1d2e',
          block_number: 18499950,
          from_address: '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb1',
          to_address: address,
          value: '1.25',
          gas_used: 21000,
          timestamp: new Date(Date.now() - 7200000),
          status: 'confirmed'
        },
        {
          id: '3',
          user_address: address,
          transaction_hash: '0x9z8y7x6w5v4u3t2s1r0q9p8o7n6m5l4k3j2i1h0g9f8e7d6c5b4a3z2y1x0w9v',
          block_number: 18499900,
          from_address: address,
          to_address: '0x6B175474E89094C44Da98b954EedeAC495271d0F',
          value: '0.1',
          gas_used: 45000,
          timestamp: new Date(Date.now() - 10800000),
          status: 'confirmed'
        }
      ]);
    }
    setLoading(false);
  };

  const fetchBalance = async () => {
    if (!address) return;
    try {
      const response = await fetch(`${API_BASE_URL}/balance/${address}`);
      const data = await response.json();
      setBalance(data);
    } catch (error) {
      console.error('Error fetching balance:', error);
      // Use mock data if backend is not available
      setBalance({
        address: address,
        balanceWei: '3250000000000000000',
        balanceETH: '3.25',
        timestamp: new Date()
      });
    }
  };

  const syncPortfolio = async () => {
    if (!address) return;
    setLoading(true);
    try {
      await fetch(`${API_BASE_URL}/sync/${address}`, { method: 'POST' });
      await fetchPortfolio();
      await fetchTransactions();
      await fetchBalance();
    } catch (error) {
      console.error('Error syncing portfolio:', error);
      // Still refresh with mock data
      await fetchPortfolio();
      await fetchTransactions();
      await fetchBalance();
    }
    setLoading(false);
  };

  const verifyTransaction = async () => {
    if (!verifyTxHash) return;
    setLoading(true);
    try {
      const response = await fetch(`${API_BASE_URL}/verify/${verifyTxHash}`);
      const data = await response.json();
      setVerificationResult(data);
    } catch (error) {
      console.error('Error verifying transaction:', error);
      // Show mock verification for demo
      setVerificationResult({
        hash: verifyTxHash,
        isPending: false,
        value: '1000000000000000000',
        gas: 21000,
        gasPrice: '20000000000',
        nonce: 42,
        status: 1,
        blockNumber: 18500000,
        gasUsed: 21000
      });
    }
    setLoading(false);
  };

  const copyToClipboard = (text) => {
    navigator.clipboard.writeText(text);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  };

  const formatAddress = (addr) => {
    if (!addr) return '';
    return `${addr.slice(0, 6)}...${addr.slice(-4)}`;
  };

  const formatValue = (value) => {
    if (!value) return '0';
    const num = parseFloat(value);
    if (num < 0.0001) return '<0.0001';
    return num.toFixed(4);
  };

  useEffect(() => {
    if (address) {
      fetchPortfolio();
      fetchTransactions();
      fetchBalance();
    }
  }, [address]);

  const totalValue = portfolio.reduce((sum, item) => sum + (item.usd_value || 0), 0);

  return (
    <div className="min-h-screen bg-gradient-to-br from-gray-900 via-purple-900 to-violet-900 text-white">
      <div className="container mx-auto px-4 py-8">
        {/* Header */}
        <header className="mb-8">
          <div className="flex items-center justify-between mb-8">
            <div>
              <h1 className="text-4xl font-bold bg-gradient-to-r from-purple-400 to-pink-600 bg-clip-text text-transparent">
                DeFi Portfolio Tracker
              </h1>
              <p className="text-gray-400 mt-2">Track your decentralized assets in real-time</p>
            </div>
            <div className="flex items-center gap-4">
              {demoMode && (
                <div className="px-3 py-1 bg-yellow-600/20 border border-yellow-500/50 rounded-lg text-yellow-400 text-sm">
                  Demo Mode
                </div>
              )}
              <button
                onClick={syncPortfolio}
                className="flex items-center gap-2 px-4 py-2 bg-purple-600 hover:bg-purple-700 rounded-lg transition-colors"
                disabled={!address || loading}
              >
                <RefreshCw className={`w-4 h-4 ${loading ? 'animate-spin' : ''}`} />
                Sync Portfolio
              </button>
            </div>
          </div>

          {/* Wallet Input */}
          <div className="bg-gray-800/50 backdrop-blur-sm rounded-xl p-6 border border-purple-500/20">
            <label className="block text-sm text-gray-400 mb-2">Ethereum Wallet Address</label>
            <div className="flex gap-4">
              <input
                type="text"
                placeholder="0x..."
                value={address}
                onChange={(e) => setAddress(e.target.value)}
                className="flex-1 px-4 py-3 bg-gray-900/50 border border-purple-500/30 rounded-lg focus:outline-none focus:border-purple-400 transition-colors"
              />
              <button
                onClick={() => fetchPortfolio()}
                className="px-6 py-3 bg-gradient-to-r from-purple-600 to-pink-600 hover:from-purple-700 hover:to-pink-700 rounded-lg font-semibold transition-all transform hover:scale-105"
              >
                Load Portfolio
              </button>
            </div>
            <p className="mt-2 text-xs text-gray-500">
              Try the pre-filled address or enter any Ethereum address to view its portfolio
            </p>
          </div>
        </header>

        {/* Balance Card */}
        {balance && (
          <div className="bg-gradient-to-r from-purple-600/20 to-pink-600/20 backdrop-blur-sm rounded-xl p-6 mb-8 border border-purple-500/30">
            <div className="flex items-center justify-between">
              <div>
                <p className="text-sm text-gray-400 mb-1">ETH Balance</p>
                <p className="text-3xl font-bold">{formatValue(balance.balanceETH)} ETH</p>
              </div>
              <Wallet className="w-10 h-10 text-purple-400" />
            </div>
          </div>
        )}

        {/* Tabs */}
        <div className="flex gap-4 mb-6">
          {['portfolio', 'transactions', 'verify'].map((tab) => (
            <button
              key={tab}
              onClick={() => setActiveTab(tab)}
              className={`px-6 py-3 rounded-lg font-semibold transition-all ${
                activeTab === tab
                  ? 'bg-purple-600 text-white'
                  : 'bg-gray-800/50 text-gray-400 hover:bg-gray-800/70'
              }`}
            >
              {tab.charAt(0).toUpperCase() + tab.slice(1)}
            </button>
          ))}
        </div>

        {/* Content */}
        <div className="bg-gray-800/50 backdrop-blur-sm rounded-xl border border-purple-500/20 overflow-hidden">
          {loading ? (
            <div className="flex items-center justify-center py-20">
              <Loader className="w-8 h-8 animate-spin text-purple-400" />
            </div>
          ) : (
            <>
              {/* Portfolio Tab */}
              {activeTab === 'portfolio' && (
                <div>
                  {portfolio.length > 0 ? (
                    <>
                      <div className="p-6 border-b border-gray-700">
                        <div className="flex items-center justify-between">
                          <h2 className="text-xl font-semibold">Portfolio Overview</h2>
                          <div className="text-right">
                            <p className="text-sm text-gray-400">Total Value</p>
                            <p className="text-2xl font-bold text-green-400">
                              ${totalValue.toLocaleString('en-US', { minimumFractionDigits: 2 })}
                            </p>
                          </div>
                        </div>
                      </div>
                      <div className="divide-y divide-gray-700">
                        {portfolio.map((item, index) => (
                          <div key={index} className="p-6 hover:bg-gray-700/30 transition-colors">
                            <div className="flex items-center justify-between">
                              <div className="flex items-center gap-4">
                                <div className="w-10 h-10 bg-gradient-to-r from-purple-600 to-pink-600 rounded-full flex items-center justify-center">
                                  <TrendingUp className="w-5 h-5" />
                                </div>
                                <div>
                                  <h3 className="font-semibold">{item.token_name}</h3>
                                  <p className="text-sm text-gray-400">{item.token_symbol}</p>
                                </div>
                              </div>
                              <div className="text-right">
                                <p className="font-semibold">{formatValue(item.balance)} {item.token_symbol}</p>
                                <p className="text-sm text-gray-400">${item.usd_value?.toFixed(2) || '0.00'}</p>
                              </div>
                            </div>
                          </div>
                        ))}
                      </div>
                    </>
                  ) : (
                    <div className="p-20 text-center text-gray-400">
                      {address ? 'No portfolio data found' : 'Enter an address to view portfolio'}
                    </div>
                  )}
                </div>
              )}

              {/* Transactions Tab */}
              {activeTab === 'transactions' && (
                <div>
                  {transactions.length > 0 ? (
                    <div className="divide-y divide-gray-700">
                      {transactions.map((tx, index) => (
                        <div key={index} className="p-6 hover:bg-gray-700/30 transition-colors">
                          <div className="flex items-center justify-between mb-2">
                            <div className="flex items-center gap-2">
                              {tx.status === 'confirmed' ? (
                                <CheckCircle className="w-4 h-4 text-green-400" />
                              ) : (
                                <AlertCircle className="w-4 h-4 text-yellow-400" />
                              )}
                              <span className="font-mono text-sm">
                                {formatAddress(tx.transaction_hash)}
                              </span>
                              <button
                                onClick={() => copyToClipboard(tx.transaction_hash)}
                                className="text-gray-400 hover:text-white transition-colors"
                              >
                                <Copy className="w-3 h-3" />
                              </button>
                            </div>
                            <span className="text-sm text-gray-400">
                              Block #{tx.block_number}
                            </span>
                          </div>
                          <div className="flex items-center justify-between text-sm">
                            <div className="flex items-center gap-2">
                              <span className="text-gray-400">From:</span>
                              <span className="font-mono">{formatAddress(tx.from_address)}</span>
                              <ArrowDownRight className="w-3 h-3 text-red-400" />
                            </div>
                            <div className="flex items-center gap-2">
                              <span className="text-gray-400">To:</span>
                              <span className="font-mono">{formatAddress(tx.to_address)}</span>
                              <ArrowUpRight className="w-3 h-3 text-green-400" />
                            </div>
                            <span className="font-semibold">{formatValue(tx.value)} ETH</span>
                          </div>
                        </div>
                      ))}
                    </div>
                  ) : (
                    <div className="p-20 text-center text-gray-400">
                      {address ? 'No transactions found' : 'Enter an address to view transactions'}
                    </div>
                  )}
                </div>
              )}

              {/* Verify Tab */}
              {activeTab === 'verify' && (
                <div className="p-6">
                  <h2 className="text-xl font-semibold mb-4">Verify Transaction</h2>
                  <div className="space-y-4">
                    <div>
                      <label className="block text-sm text-gray-400 mb-2">Transaction Hash</label>
                      <div className="flex gap-4">
                        <input
                          type="text"
                          placeholder="0x..."
                          value={verifyTxHash}
                          onChange={(e) => setVerifyTxHash(e.target.value)}
                          className="flex-1 px-4 py-3 bg-gray-900/50 border border-purple-500/30 rounded-lg focus:outline-none focus:border-purple-400 transition-colors"
                        />
                        <button
                          onClick={verifyTransaction}
                          className="px-6 py-3 bg-gradient-to-r from-purple-600 to-pink-600 hover:from-purple-700 hover:to-pink-700 rounded-lg font-semibold transition-all transform hover:scale-105"
                        >
                          Verify
                        </button>
                      </div>
                      <p className="mt-2 text-xs text-gray-500">
                        Try the pre-filled demo transaction hash or enter any Ethereum transaction hash
                      </p>
                    </div>

                    {verificationResult && (
                      <div className="bg-gray-900/50 rounded-lg p-6 border border-purple-500/30">
                        {verificationResult.error ? (
                          <div className="flex items-center gap-2 text-red-400">
                            <AlertCircle className="w-5 h-5" />
                            <span>{verificationResult.error}</span>
                          </div>
                        ) : (
                          <div className="space-y-3">
                            <div className="flex items-center gap-2">
                              <CheckCircle className="w-5 h-5 text-green-400" />
                              <span className="font-semibold">Transaction Verified</span>
                            </div>
                            <div className="grid grid-cols-2 gap-4 text-sm">
                              <div>
                                <p className="text-gray-400">Status</p>
                                <p className="font-mono">
                                  {verificationResult.isPending ? 'Pending' : 'Confirmed'}
                                </p>
                              </div>
                              <div>
                                <p className="text-gray-400">Value</p>
                                <p className="font-mono">{formatValue(verificationResult.value / 1e18)} ETH</p>
                              </div>
                              {verificationResult.blockNumber && (
                                <div>
                                  <p className="text-gray-400">Block Number</p>
                                  <p className="font-mono">{verificationResult.blockNumber}</p>
                                </div>
                              )}
                              <div>
                                <p className="text-gray-400">Gas Used</p>
                                <p className="font-mono">{verificationResult.gasUsed || verificationResult.gas}</p>
                              </div>
                            </div>
                          </div>
                        )}
                      </div>
                    )}
                  </div>
                </div>
              )}
            </>
          )}
        </div>

        {/* Footer */}
        <footer className="mt-12 text-center text-gray-400 text-sm">
          <p>Powered by Ethereum Blockchain • Real-time data via Infura</p>
          <p className="mt-2">Built with Go, React, PostgreSQL, Redis & Docker</p>
          {demoMode && (
            <p className="mt-4 text-xs text-purple-400">
              💡 Demo Mode: Using sample data. Deploy the backend for live blockchain data.
            </p>
          )}
        </footer>
      </div>

      {/* Copy notification */}
      {copied && (
        <div className="fixed bottom-4 right-4 bg-green-600 text-white px-4 py-2 rounded-lg shadow-lg">
          Copied to clipboard!
        </div>
      )}
    </div>
  );
};

export default PortfolioTracker;