# Streaming Subscription Decision Paralysis Monitor

A blockchain-based smart contract system that tracks and analyzes streaming behavior patterns, focusing on the modern phenomenon of decision paralysis in content consumption.

## Overview

The Streaming Subscription Decision Paralysis Monitor is a decentralized application built on the Stacks blockchain using Clarity smart contracts. It helps users track their streaming habits, measure browsing versus watching time, and identify patterns in content consumption behavior.

## Problem Statement

Modern streaming platforms offer overwhelming content choices, leading to:
- Extended browsing time with minimal actual watching
- Adding shows to watchlists with good intentions but never watching them
- Repeatedly rewatching comfort shows instead of exploring new content
- Difficulty in making viewing decisions due to analysis paralysis

## System Architecture

The system consists of two core smart contracts:

### 1. Add to Watchlist Abandonment Rate Contract
Tracks shows saved with best intentions that are never actually watched. This contract:
- Records when users add content to their watchlist
- Tracks whether watchlist items are eventually consumed
- Calculates abandonment rates and patterns
- Provides insights into user behavior and content preferences

### 2. Same Comfort Show Rewatch Loop Detector Contract
Counts cycles of rewatching the same comfort shows (like The Office) instead of trying new content. This contract:
- Monitors content rewatching patterns
- Identifies comfort show loops
- Tracks frequency of rewatches vs. new content exploration
- Helps users become aware of their viewing habits

## Features

- **Decentralized Tracking**: All data stored on-chain for transparency and user ownership
- **Privacy-Focused**: Users maintain control over their viewing data
- **Pattern Recognition**: Identifies behavioral patterns in streaming habits
- **Actionable Insights**: Provides metrics to help users make informed viewing decisions
- **Cross-Platform**: Can track habits across multiple streaming services

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Version Control**: Git/GitHub

## Getting Started

### Prerequisites

- Clarinet installed ([Installation Guide](https://docs.hiro.so/clarinet))
- Git
- Node.js and npm (for testing)

### Installation

1. Clone the repository:
```bash
git clone https://github.com/aminaloko4-lgtm/Streaming-Subscription-Decision-Paralysis-Monitor.git
cd Streaming-Subscription-Decision-Paralysis-Monitor
```

2. Install dependencies:
```bash
npm install
```

3. Run contract checks:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage

### For Users
1. Connect your Stacks wallet
2. Grant the contract permission to track your viewing patterns
3. Add streaming sessions and watchlist activities
4. View your personalized metrics and insights

### For Developers
1. Review the contract code in the `contracts/` directory
2. Run tests to ensure functionality
3. Deploy to testnet for testing
4. Deploy to mainnet for production use

## Contract Functions

### Watchlist Abandonment Contract
- `add-to-watchlist`: Record a new watchlist addition
- `mark-as-watched`: Mark a watchlist item as consumed
- `get-abandonment-rate`: Calculate user's abandonment rate
- `get-watchlist-stats`: View detailed watchlist statistics

### Rewatch Loop Detector Contract
- `record-viewing`: Log a viewing session
- `detect-rewatch-loop`: Identify rewatch patterns
- `get-rewatch-count`: Get count of rewatches for specific content
- `get-diversity-score`: Calculate content diversity metric

## Benefits

- **Self-Awareness**: Understand your streaming behavior patterns
- **Time Management**: Identify time spent browsing vs. watching
- **Content Discovery**: Encourages exploration of new content
- **Decision Support**: Data-driven insights for viewing choices
- **Accountability**: Track progress in breaking comfort show loops

## Roadmap

- [ ] Phase 1: Core contract deployment and testing
- [ ] Phase 2: Web interface development
- [ ] Phase 3: Integration with streaming platform APIs
- [ ] Phase 4: Mobile application
- [ ] Phase 5: AI-powered recommendations based on patterns

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contact

Project Link: [https://github.com/aminaloko4-lgtm/Streaming-Subscription-Decision-Paralysis-Monitor](https://github.com/aminaloko4-lgtm/Streaming-Subscription-Decision-Paralysis-Monitor)

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Hiro for Clarinet development tools
- The streaming community for inspiration

---

**Note**: This project is for educational and personal tracking purposes. Always respect content licensing and platform terms of service.
