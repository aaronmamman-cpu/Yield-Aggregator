# 📊 WattShare - Yield Aggregator

> 🚀 Automated yield optimization protocol that routes your funds to the highest APY pools and rebalances automatically

## 🎯 Overview

WattShare is a smart yield aggregator built on Stacks that automatically optimizes your DeFi returns. The protocol continuously monitors multiple yield pools across different protocols and automatically allocates your funds to maximize returns.

## ✨ Key Features

- **🔄 Auto-Routing**: Funds automatically deposited into the highest APY pool
- **⚖️ Smart Rebalancing**: Automatic rebalancing when better opportunities arise (500+ basis points difference)
- **💰 Reward Tracking**: Real-time calculation of earned rewards based on APY and time staked
- **🛡️ Multi-Protocol Support**: Integration-ready for multiple DeFi protocols
- **📈 TVL Tracking**: Monitor total value locked across all pools
- **💎 Fee Structure**: Configurable rebalancing (0.5%) and performance fees (2%)

## 🏗️ Architecture

The contract implements three main patterns:
1. **Strategy Pattern**: Different pools represent different yield strategies
2. **Multi-Protocol Integration**: Pools can connect to various DeFi protocols
3. **Automated Optimization**: Rebalancing logic triggers based on APY differentials

## 📋 Core Functions

### 👤 User Functions

#### `deposit`
Deposit funds into the aggregator. Automatically routes to the highest APY pool.

```clarity
(contract-call? .wattshare deposit u1000000)
```

#### `withdraw`
Withdraw your funds plus any accrued rewards.

```clarity
(contract-call? .wattshare withdraw u500000)
```

#### `rebalance`
Manually trigger rebalancing to move funds to a better pool (only if threshold met).

```clarity
(contract-call? .wattshare rebalance)
```

#### `claim-rewards`
Claim your earned rewards (applies performance fee).

```clarity
(contract-call? .wattshare claim-rewards)
```

### 🔍 Read-Only Functions

#### `get-user-position`
View your current position details.

```clarity
(contract-call? .wattshare get-user-position tx-sender)
```

#### `calculate-rewards`
Calculate pending rewards for a user.

```clarity
(contract-call? .wattshare calculate-rewards tx-sender)
```

#### `should-rebalance`
Check if rebalancing is recommended for your position.

```clarity
(contract-call? .wattshare should-rebalance tx-sender)
```

#### `get-highest-apy-pool`
Get the pool with the current highest APY.

```clarity
(contract-call? .wattshare get-highest-apy-pool)
```

#### `get-total-tvl`
Get total value locked in the protocol.

```clarity
(contract-call? .wattshare get-total-tvl)
```

### 🔐 Admin Functions

#### `register-pool`
Register a new yield pool (owner only).

```clarity
(contract-call? .wattshare register-pool "Stacking Pool" u1200 "StackingDAO")
```

#### `update-pool-apy`
Update the APY for a pool (owner only).

```clarity
(contract-call? .wattshare update-pool-apy u1 u1500)
```

#### `toggle-pool-status`
Activate or deactivate a pool (owner only).

```clarity
(contract-call? .wattshare toggle-pool-status u1)
```

#### `set-rebalance-fee`
Update the rebalancing fee in basis points (owner only).

```clarity
(contract-call? .wattshare set-rebalance-fee u100)
```

#### `set-performance-fee`
Update the performance fee in basis points (owner only).

```clarity
(contract-call? .wattshare set-performance-fee u300)
```

## 🎮 Usage Example

```clarity
;; 1. Owner registers pools
(contract-call? .wattshare register-pool "Alex Staking" u1000 "ALEX")
(contract-call? .wattshare register-pool "Arkadiko Vault" u1250 "Arkadiko")
(contract-call? .wattshare register-pool "StackingDAO" u1100 "StackingDAO")

;; 2. User deposits (auto-routes to Arkadiko with 12.5% APY)
(contract-call? .wattshare deposit u10000000)

;; 3. Check position
(contract-call? .wattshare get-user-position tx-sender)

;; 4. Later, if better pool emerges, rebalance
(contract-call? .wattshare rebalance)

;; 5. Claim rewards periodically
(contract-call? .wattshare claim-rewards)

;; 6. Withdraw when needed
(contract-call? .wattshare withdraw u5000000)
```

## 💡 How It Works

1. **Deposit**: Users deposit funds, which are automatically allocated to the pool with the highest APY
2. **Yield Accrual**: Rewards accrue based on the pool's APY and time staked (calculated per block)
3. **Monitoring**: The contract tracks all pools and their current APY rates
4. **Rebalancing**: When a pool offers 5%+ better APY, users can rebalance (or it can be automated)
5. **Withdrawal**: Users can withdraw their principal plus earned rewards anytime

## 📊 Fee Structure

- **Rebalance Fee**: 0.5% (50 basis points) - Applied when moving between pools
- **Performance Fee**: 2% (200 basis points) - Applied on claimed rewards
- Both fees are configurable by the contract owner

## 🔐 Security Features

- Owner-only administrative functions
- Active status checks for pools before operations
- Balance validations on withdrawals
- Minimum threshold enforcement for rebalancing
- Protected against reentrancy through state updates

## 🚀 Getting Started

1. Deploy the contract to Stacks blockchain
2. Register initial pools with `register-pool`
3. Update pool APYs regularly with `update-pool-apy`
4. Users can start depositing and earning optimized yields!

## 📈 What This Teaches

- **Strategy Patterns**: Multiple yield strategies (pools) with unified interface
- **Multi-Protocol Integration**: Framework for connecting various DeFi protocols
- **Automated Optimization**: Logic-driven decision making for yield maximization
- **APY Calculations**: Block-based reward computation
- **Fee Management**: Protocol sustainability through configurable fees

## 🛠️ Technical Details

- **Language**: Clarity
- **Blockchain**: Stacks
- **Min Rebalance Threshold**: 500 basis points (5%)
- **Reward Calculation**: APY-based, per-block accrual
- **Pool Limit**: Up to 10 pools supported in current implementation

## 📝 License

MIT

## 🤝 Contributing

This is an MVP implementation. Future enhancements could include:
- Automated rebalancing triggers
- Flash loan integration for gas-free rebalancing
- Multi-asset support
- Advanced strategy compositions
- Governance token integration

---

**⚠️ Disclaimer**: This is an educational MVP. Use at your own risk. Always audit smart contracts before deploying to production.