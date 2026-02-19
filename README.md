# Fitness App Reality Check

A blockchain-based fitness tracking system that measures the gap between ambitious workout plans and actual couch time. Built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Fitness App Reality Check is a decentralized application that tracks fitness commitments and measures real-world adherence to workout goals. It brings transparency and accountability to personal fitness journeys through two core smart contracts.

## Architecture

The system consists of two independent smart contracts:

### 1. New Year Resolution Decay Rate Contract
This contract measures the lifecycle of gym memberships and tracks the infamous "New Year's resolution decay" - the time it takes for a gym membership to transform from an ambitious fitness commitment into an expensive storage locker.

**Key Features:**
- Track gym membership registration dates
- Monitor actual gym visits and check-ins
- Calculate decay rates based on usage patterns
- Generate accountability metrics
- Store historical data for long-term analysis

### 2. Step Counter Gaming Detector Contract
This contract identifies suspicious activity patterns that suggest users are gaming the system by shaking their phones instead of actually walking.

**Key Features:**
- Analyze step count patterns and timestamps
- Detect abnormal acceleration patterns
- Flag suspicious activity spikes
- Validate legitimate walking patterns
- Maintain fraud detection scores

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet testing framework

## Smart Contract Design Principles

- **No Cross-Contract Calls**: Each contract operates independently
- **Simple and Clean**: Focused on core functionality without unnecessary complexity
- **Data Integrity**: Immutable records on the blockchain
- **Privacy**: User data is pseudonymous through wallet addresses

## Project Structure

```
Fitness-App-Reality-Check/
├── contracts/
│   ├── new-year-resolution-decay-rate.clar
│   └── step-counter-gaming-detector.clar
├── tests/
├── settings/
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/fatimaabubakar625272-glitch/Fitness-App-Reality-Check.git

# Navigate to project directory
cd Fitness-App-Reality-Check

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Usage

### New Year Resolution Decay Rate

Track when users register for gym memberships and monitor their actual usage:

```clarity
;; Register a new gym membership
(contract-call? .new-year-resolution-decay-rate register-membership)

;; Record a gym visit
(contract-call? .new-year-resolution-decay-rate record-visit)

;; Check decay rate
(contract-call? .new-year-resolution-decay-rate calculate-decay-rate tx-sender)
```

### Step Counter Gaming Detector

Submit step counts and detect gaming patterns:

```clarity
;; Submit daily step count
(contract-call? .step-counter-gaming-detector submit-steps u10000)

;; Check if user is gaming the system
(contract-call? .step-counter-gaming-detector check-gaming-status tx-sender)
```

## Development

### Creating New Contracts

```bash
clarinet contract new <contract-name>
```

### Running Checks

```bash
clarinet check
```

### Running Tests

```bash
clarinet test
```

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is open source and available under the MIT License.

## Contact

Project Link: [https://github.com/fatimaabubakar625272-glitch/Fitness-App-Reality-Check](https://github.com/fatimaabubakar625272-glitch/Fitness-App-Reality-Check)

## Acknowledgments

- Built with Clarinet by Hiro Systems
- Powered by Stacks blockchain
- Inspired by the eternal struggle between fitness goals and Netflix
