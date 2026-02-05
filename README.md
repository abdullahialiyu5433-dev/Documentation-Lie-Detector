# Documentation Lie Detector

A smart contract system that tracks and measures the accuracy of code documentation over time.

## Overview

The Documentation Lie Detector is a Clarity smart contract project designed to highlight discrepancies between what documentation says code does versus what it actually does. This system provides two key measurement contracts that help developers maintain documentation quality and understand the degradation patterns of their codebase documentation.

## Contracts

### 1. Comment Accuracy Degradation Rate

This contract measures how quickly inline comments become misleading fiction after code changes. It tracks:

- Comment creation timestamps
- Code modification timestamps
- Accuracy score calculations
- Historical degradation patterns
- Alert thresholds for outdated comments

**Key Features:**
- Register code sections with associated comments
- Update code sections and track comment staleness
- Calculate degradation rates over time
- Query accuracy metrics for specific code sections

### 2. Self-Explanatory Code Delusion Index

This contract scores how "self-documenting" your code really is when you can't understand it 3 months later. It evaluates:

- Code readability metrics
- Time-based comprehension decay
- Self-documentation confidence scores
- Reality checks against actual understanding

**Key Features:**
- Submit code snippets for analysis
- Track comprehension scores over time
- Calculate delusion indices based on time elapsed
- Compare initial vs. current understanding

## Project Structure

```
Documentation-Lie-Detector/
├── contracts/
│   ├── comment-accuracy-degradation-rate.clar
│   └── self-explanatory-code-delusion-index.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Git for version control
- Node.js (for testing)

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Documentation-Lie-Detector
```

2. Install dependencies:
```bash
npm install
```

3. Check contracts:
```bash
clarinet check
```

### Running Tests

```bash
npm test
```

### Deploying

Use Clarinet console to interact with contracts locally:

```bash
clarinet console
```

## Usage Examples

### Comment Accuracy Degradation Rate

```clarity
;; Register a code section with its comment
(contract-call? .comment-accuracy-degradation-rate register-comment
  "function-calculate-total"
  "Calculates the total sum of all items"
  u100)

;; Update code and track degradation
(contract-call? .comment-accuracy-degradation-rate update-code-section
  "function-calculate-total"
  u50)

;; Check accuracy score
(contract-call? .comment-accuracy-degradation-rate get-accuracy-score
  "function-calculate-total")
```

### Self-Explanatory Code Delusion Index

```clarity
;; Submit code for evaluation
(contract-call? .self-explanatory-code-delusion-index submit-code
  "complex-algorithm-v1"
  "This elegant recursive solution..."
  u95)

;; Update comprehension after time passes
(contract-call? .self-explanatory-code-delusion-index update-comprehension
  "complex-algorithm-v1"
  u30)

;; Calculate delusion index
(contract-call? .self-explanatory-code-delusion-index calculate-delusion-index
  "complex-algorithm-v1")
```

## How It Works

### Documentation Accuracy Tracking

The system uses blockchain's immutable ledger to create a verifiable history of:
1. When documentation was written
2. When code was modified
3. How accuracy scores change over time
4. Patterns of documentation decay

### Scoring Methodology

**Comment Accuracy Degradation Rate:**
- Initial score: 100 (perfect alignment)
- Degradation factor: Based on time elapsed and code changes
- Alert threshold: Score below 60 triggers warning

**Self-Explanatory Code Delusion Index:**
- Measures gap between claimed clarity and actual understanding
- Factors in time decay (3-month baseline)
- Higher index = greater delusion about code clarity

## Development

### Adding New Features

1. Create a new branch
2. Implement changes in contract files
3. Run `clarinet check` to validate syntax
4. Add tests for new functionality
5. Submit a pull request

### Code Quality

All contracts must:
- Pass `clarinet check` without errors
- Follow Clarity best practices
- Include comprehensive error handling
- Be well-documented with inline comments

## License

MIT License

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## Support

For issues, questions, or contributions, please open an issue in the GitHub repository.

## Acknowledgments

Built with [Clarinet](https://github.com/hirosystems/clarinet) and the Stacks blockchain ecosystem.
