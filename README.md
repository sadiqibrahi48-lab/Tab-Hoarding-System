# Tab-Hoarding-System

A Clarity smart contract system that manages infrastructure like browser tabs you'll read later - because we all know how that ends.

## Overview

The Tab-Hoarding-System is a blockchain-based solution for managing digital procrastination. Instead of letting your browser tabs multiply like tribbles, this system provides a decentralized approach to task management with built-in acceptance of human nature.

## Philosophy

This system embraces three universal truths:
1. You will mark things as "someday"
2. You will never close anything willingly
3. Eventually, you'll declare bankruptcy and start fresh

## Smart Contracts

### 1. Someday Scheduler (`someday-scheduler.clar`)
Queues tasks marked as "definitely will do this" - a digital monument to optimism.

**Features:**
- Add tasks with priority levels
- Mark tasks as "someday" (the default state)
- Track how long tasks have been pending
- Set deadlines that are purely decorative

### 2. Memory Leak Enthusiast (`memory-leak-enthusiast.clar`)
Never closes anything, just opens more - because closing is for quitters.

**Features:**
- Open unlimited items simultaneously
- Track the growing collection with pride
- View statistics on your hoarding prowess
- Zero deletion functionality (by design)

## Technical Stack

- **Language:** Clarity
- **Framework:** Clarinet
- **Blockchain:** Stacks
- **Testing:** Vitest

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm

### Installation

```bash
git clone <repository-url>
cd Tab-Hoarding-System
npm install
```

### Running Tests

```bash
clarinet test
```

### Contract Verification

```bash
clarinet check
```

## Project Structure

```
Tab-Hoarding-System/
├── contracts/
│   ├── someday-scheduler.clar
│   └── memory-leak-enthusiast.clar
├── tests/
│   ├── someday-scheduler.test.ts
│   └── memory-leak-enthusiast.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Usage Examples

### Adding a Task to Someday Scheduler

```clarity
(contract-call? .someday-scheduler add-task 
  u"Read that article" 
  u1 
  u999999)
```

### Opening Yet Another Item

```clarity
(contract-call? .memory-leak-enthusiast open-item 
  u"Important bookmark #847" 
  u"research")
```

## Contract Design

Both contracts follow these principles:
- No cross-contract dependencies
- Simple, readable code
- Clear error handling
- Optimistic storage patterns
- Gas-efficient operations

## Deployment

Deploy to Stacks blockchain using Clarinet:

```bash
clarinet deployments generate --devnet
clarinet deployments apply --devnet
```

## Contributing

Contributions welcome! Please ensure:
- All contracts pass `clarinet check`
- Tests are included
- Code follows Clarity best practices

## License

MIT License - Feel free to hoard this code indefinitely.

## Disclaimer

This project is satirical in nature but functionally complete. Use at your own risk, especially if you're prone to actual tab hoarding.

## Support

For issues, questions, or to share your tab count: Open an issue (but let's be honest, you'll mark it as "to read later").

---

*"The road to browser bankruptcy is paved with good intentions and unread tabs."*
