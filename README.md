
A decentralized reputation system for small businesses built on the Stacks blockchain using Clarity smart contracts. This system provides transparent, immutable tracking of business transactions and customer reviews, creating a trustworthy reputation score that cannot be manipulated or deleted.

## Overview

The Business Reputation Ledger enables small businesses to build verifiable credibility through blockchain technology. Every transaction and review is permanently recorded, creating an auditable history that customers can trust. Businesses earn reputation points through verified transactions and positive reviews, while negative experiences are also transparently recorded.

## Key Features

### Business Registration
- Register businesses with unique identifiers
- Store business metadata (name, category, contact information)
- Track registration timestamp and ownership
- Manage business verification status

### Transaction Recording
- Record verified business transactions with amounts and descriptions
- Link transactions to specific businesses
- Timestamp all transaction records
- Track cumulative transaction volume

### Review System
- Customers submit ratings (1-5 scale) with detailed feedback
- Reviews are permanently stored and cannot be altered
- Each review links to the reviewing customer's principal
- Timestamped review history

### Reputation Scoring
- Automated reputation calculation based on:
  - Total transaction volume
  - Number of successful transactions
  - Average review rating
  - Review count and consistency
- Real-time reputation updates
- Public reputation queries

### Administrative Controls
- Contract owner can verify businesses
- Dispute resolution mechanisms
- Business suspension capabilities
- Verification badge system

## Contract Architecture

The smart contract maintains several key data structures:

- **Business Registry**: Maps business IDs to complete business profiles
- **Transaction Ledger**: Chronological record of all verified transactions
- **Review Database**: Immutable storage of customer reviews
- **Reputation Scores**: Calculated reputation metrics per business

## Use Cases

1. **Customer Due Diligence**: Customers can verify a business's track record before engaging
2. **Business Credibility**: Businesses build provable reputation over time
3. **Dispute Resolution**: Transparent history aids in resolving conflicts
4. **Market Differentiation**: High-reputation businesses stand out from competitors
5. **Lending Decisions**: Financial institutions can assess business reliability

## Security Features

- Principal-based authentication for all operations
- Immutable transaction and review records
- Owner-only administrative functions
- Input validation on all data submissions
- Prevention of duplicate entries and manipulation

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd business-reputation-ledger

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Testing

```bash
# Syntax validation
clarinet check

# Run test suite
npm test
```

## Contract Functions

### Public Functions

- `register-business`: Register a new business on the ledger
- `record-transaction`: Record a verified transaction
- `submit-review`: Submit a customer review with rating
- `get-business-info`: Query business details
- `get-reputation-score`: Retrieve calculated reputation
- `verify-business`: Admin function to mark business as verified
- `suspend-business`: Admin function to suspend a business

### Read-Only Functions

- `get-business-details`: Fetch complete business information
- `get-transaction-count`: Count transactions for a business
- `get-review-average`: Calculate average review rating
- `get-total-volume`: Sum of all transaction amounts
- `check-verification-status`: Query if business is verified

## Data Privacy

While transactions and reviews are public for transparency, personal identifying information is minimized. Only Stacks principals (wallet addresses) are recorded, maintaining a balance between transparency and privacy.

## Roadmap

- Multi-signature verification for large transactions
- Category-specific reputation metrics
- Integration with external verification services
- Mobile application for easy review submission
- Analytics dashboard for businesses

## License

MIT License

## Contributing

Contributions are welcome. Please submit pull requests with clear descriptions of changes and ensure all tests pass.

## Support

For questions or issues, please open an issue on the repository or contact the development team.
