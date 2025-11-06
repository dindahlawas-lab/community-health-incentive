
A blockchain-based reward platform designed to recognize and compensate community health workers for their critical contributions to rural healthcare delivery. This system tracks home visits, vaccination campaigns, health screenings, and patient outcomes while distributing token incentives based on verified activities.

## Overview

This smart contract enables healthcare organizations to establish transparent, tamper-proof incentive mechanisms for frontline health workers operating in underserved regions. The system maintains comprehensive records of health worker performance, calculates rewards based on configurable metrics, and ensures fair distribution of tokens.

## Core Functionality

### Health Worker Management
- Register verified health workers with unique identifiers
- Track worker status, activity levels, and service areas
- Maintain performance metrics and cumulative rewards
- Support for worker verification and credential validation

### Activity Tracking
- Record home visits with patient counts and timestamps
- Log vaccination administration events
- Document health screening sessions
- Track health education campaigns
- Monitor follow-up care visits

### Incentive Distribution
- Automated token allocation based on activity type
- Configurable reward rates for different service categories
- Bonus multipliers for rural and remote area operations
- Performance-based tier system with increasing rewards
- Monthly aggregation and distribution cycles

### Administrative Controls
- Contract owner privileges for system configuration
- Adjustable reward rates per activity type
- Worker registration approval workflow
- Emergency pause functionality
- Transparent audit trail for all transactions

## Technical Specifications

**Language:** Clarity  
**Platform:** Stacks Blockchain  
**Contract Type:** Single-file implementation  
**Testing:** Clarinet framework  

## Project Structure

```
community-health-incentive/
├── contracts/
│   └── health-worker-incentive.clar
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── tests/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Node.js and npm (for testing dependencies)

### Installation

```bash
cd community-health-incentive
npm install
```

### Validation

```bash
clarinet check
```

### Testing

```bash
clarinet test
```

## Usage Examples

### Register a Health Worker
```clarity
(contract-call? .health-worker-incentive register-worker 
  'SP... 
  "Worker Name" 
  "Rural District A")
```

### Log a Home Visit
```clarity
(contract-call? .health-worker-incentive record-home-visit 
  u5 
  "Patient wellness checks")
```

### Record Vaccination Event
```clarity
(contract-call? .health-worker-incentive record-vaccination 
  u10 
  "COVID-19 booster campaign")
```

### Claim Earned Rewards
```clarity
(contract-call? .health-worker-incentive claim-rewards)
```

## Reward Structure

| Activity Type | Base Tokens | Rural Bonus |
|--------------|-------------|-------------|
| Home Visit | 10 tokens | +5 tokens |
| Vaccination | 15 tokens | +8 tokens |
| Health Screening | 12 tokens | +6 tokens |
| Education Session | 8 tokens | +4 tokens |
| Follow-up Visit | 7 tokens | +3 tokens |

## Security Considerations

- Only registered workers can log activities
- Contract owner has exclusive administrative access
- Activity records are immutable once recorded
- Reward claims are rate-limited to prevent abuse
- All state changes emit verifiable events

## Development Roadmap

- ✅ Core contract implementation
- ✅ Basic activity tracking
- ✅ Reward calculation engine
- ✅ Worker registration system
- ⏳ Integration with healthcare databases
- ⏳ Mobile app for field workers
- ⏳ Analytics dashboard for administrators

## Contributing

This project follows standard Clarity development practices. All contributions must pass syntax validation via `clarinet check` before submission.

## License

MIT License - See LICENSE file for details

## Contact

For questions about deployment or customization, please refer to the Clarinet documentation at https://docs.hiro.so/clarinet
