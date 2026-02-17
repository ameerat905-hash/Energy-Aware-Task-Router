# Energy-Aware Task Router

A smart contract system that optimizes work scheduling based on circadian rhythm patterns and productivity metrics.

## Overview

The Energy-Aware Task Router is a blockchain-based productivity management system that leverages Clarity smart contracts to intelligently schedule and manage tasks based on an individual's energy levels and circadian rhythms. By tracking productivity patterns and fatigue indicators, the system helps users maximize their efficiency by aligning tasks with their optimal performance windows.

## Problem Statement

Traditional productivity systems treat all hours equally, ignoring the natural fluctuations in human energy, focus, and cognitive capacity throughout the day. This leads to:

- Scheduling creative work during low-energy periods
- Wasting peak mental capacity on routine administrative tasks
- Ignoring fatigue signals that lead to burnout and decreased productivity
- Lack of personalized optimization based on individual circadian rhythms

## Solution

The Energy-Aware Task Router addresses these challenges through two complementary smart contracts:

### 1. Peak Time Detector
Learns and identifies optimal hours for different types of work (creative vs. administrative) by analyzing historical productivity data and task completion patterns.

**Key Features:**
- Tracks task completion times and associated productivity metrics
- Identifies peak performance windows for creative and administrative work
- Provides personalized scheduling recommendations
- Adapts to changing patterns over time

### 2. Fatigue Responder
Monitors productivity indicators in real-time and suggests breaks or task swaps when fatigue is detected.

**Key Features:**
- Monitors continuous work duration and task performance
- Detects productivity drops that signal fatigue
- Suggests appropriate breaks or task type changes
- Prevents burnout through proactive intervention

## Smart Contracts

### peak-time-detector.clar
Analyzes productivity patterns to determine optimal work hours for different task types.

### fatigue-responder.clar
Monitors real-time productivity signals and responds to fatigue indicators with actionable suggestions.

## Architecture

The system operates entirely on-chain, ensuring:
- **Transparency**: All productivity data and algorithms are verifiable
- **Privacy**: Users maintain full control over their productivity data
- **Portability**: Productivity insights travel with the user across platforms
- **Immutability**: Historical patterns are permanently recorded for long-term analysis

## Use Cases

- **Knowledge Workers**: Optimize deep work sessions during peak cognitive hours
- **Creative Professionals**: Schedule creative tasks during high-energy windows
- **Remote Teams**: Coordinate collaboration based on team members' optimal hours
- **Productivity Coaches**: Provide data-driven recommendations to clients
- **Personal Development**: Track and improve productivity patterns over time

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/ameerat905-hash/Energy-Aware-Task-Router.git
cd Energy-Aware-Task-Router

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Check contracts for syntax errors
clarinet check

# Run interactive console
clarinet console
```

## Project Structure

```
Energy-Aware-Task-Router/
├── contracts/
│   ├── peak-time-detector.clar
│   └── fatigue-responder.clar
├── tests/
│   ├── peak-time-detector_test.ts
│   └── fatigue-responder_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Testing

The project includes comprehensive test suites for both contracts:

```bash
# Run all tests
clarinet test

# Run specific contract tests
clarinet test --filter peak-time-detector
clarinet test --filter fatigue-responder
```

## Deployment

Deployment configurations for different networks are provided in the `settings/` directory:

- **Devnet.toml**: Local development network
- **Testnet.toml**: Stacks testnet configuration
- **Mainnet.toml**: Production deployment configuration

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## License

This project is open source and available under the MIT License.

## Roadmap

- [ ] Machine learning integration for pattern recognition
- [ ] Multi-user coordination and team scheduling
- [ ] Integration with calendar and task management systems
- [ ] Mobile application for real-time notifications
- [ ] Advanced analytics and visualization dashboard
- [ ] Support for custom task categories and energy metrics

## Contact

Project Link: [https://github.com/ameerat905-hash/Energy-Aware-Task-Router](https://github.com/ameerat905-hash/Energy-Aware-Task-Router)

## Acknowledgments

- Built with [Clarinet](https://github.com/hirosystems/clarinet)
- Powered by [Stacks Blockchain](https://www.stacks.co/)
- Inspired by circadian rhythm research and productivity science
