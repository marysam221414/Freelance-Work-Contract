# 🤝 Freelance Work Contract

A **Clarity smart contract** for managing freelance work agreements with **escrow functionality** and **milestone-based payments**. Perfect for learning about decentralized escrow systems and milestone management! 

## ✨ Features

- 📋 **Contract Creation**: Clients can create work contracts with freelancers
- 💰 **Escrow System**: Secure fund holding until work completion
- 🎯 **Milestone Management**: Break work into trackable milestones
- ✅ **Approval Process**: Client approval required for payments
- 🔒 **Secure Payments**: Automated STX transfers upon milestone approval
- 🚫 **Contract Cancellation**: Emergency contract termination with fund recovery

## 🚀 Quick Start

### Deploy the Contract

```bash
clarinet deploy
```

### Basic Usage Flow

1. **Create Contract** 📝
   ```clarity
   (contract-call? .freelance-work-contract create-contract 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u1000000)
   ```

2. **Add Milestone** 🎯
   ```clarity
   (contract-call? .freelance-work-contract add-milestone u1 "Design homepage mockup" u300000)
   ```

3. **Fund Escrow** 💳
   ```clarity
   (contract-call? .freelance-work-contract fund-escrow u1 u500000)
   ```

4. **Complete Milestone** (Freelancer) ✅
   ```clarity
   (contract-call? .freelance-work-contract complete-milestone u1)
   ```

5. **Approve & Pay** (Client) 💸
   ```clarity
   (contract-call? .freelance-work-contract approve-milestone u1)
   ```

## 📚 Contract Functions

### 🔍 Read-Only Functions
- `get-contract(contract-id)` - Get contract details
- `get-milestone(milestone-id)` - Get milestone information  
- `get-escrow-balance(contract-id)` - Check escrow funds
- `get-contract-milestones(contract-id)` - List all milestones

### ✍️ Public Functions
- `create-contract(freelancer, total-amount)` - Create new work contract
- `add-milestone(contract-id, description, amount)` - Add work milestone
- `fund-escrow(contract-id, amount)` - Add funds to escrow
- `complete-milestone(milestone-id)` - Mark milestone as done
- `approve-milestone(milestone-id)` - Approve and pay milestone
- `cancel-contract(contract-id)` - Cancel contract and refund
- `complete-contract(contract-id)` - Mark entire contract complete
- `withdraw-remaining-funds(contract-id)` - Withdraw leftover funds

## 🎭 User Roles

### 👔 Client
- Creates contracts and milestones
- Funds escrow account
- Approves completed work
- Can cancel contracts

### 💻 Freelancer  
- Accepts work contracts
- Marks milestones as completed
- Receives payments automatically

## 🔐 Security Features

- **Role-based access control** - Only authorized users can perform actions
- **Escrow protection** - Funds held securely until work approval
- **Status validation** - Prevents invalid state transitions
- **Amount verification** - Ensures sufficient funds before payments

## 🧪 Testing

```bash
clarinet test
```

## 📖 Learning Concepts

This contract demonstrates:
- **Escrow Systems** 🏦 - Secure fund holding
- **Milestone Payments** 📊 - Incremental work compensation  
- **State Management** 🔄 - Contract and milestone status tracking
- **Access Control** 🛡️ - Role-based permissions
- **STX Transfers** 💱 - Automated cryptocurrency payments

## 🤝 Contributing

Feel free to submit issues and enhancement requests!

## 📄 License

MIT License - Build amazing things! 🚀
```

**Git Commit Message:**
```
feat: implement freelance work contract with escrow and milestone payments
```

**GitHub Pull Request Title:**
```
🤝 Add Freelance Work Contract with Escrow & Milestone Payments
```

**GitHub Pull Request Description:**
```
## 🚀 New Feature: Freelance Work Contract

This PR introduces a comprehensive smart contract system for managing freelance work agreements with built-in escrow functionality and milestone-based payments.

### ✨ What's Added
- Complete Clarity smart contract for freelance work management
- Escrow system for secure fund holding
- Milestone-based payment structure
- Role-based access control (client/freelancer)
- Contract lifecycle management (active/completed/cancelled)
- Comprehensive README with