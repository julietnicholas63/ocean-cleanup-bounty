
## Overview

The Ocean Cleanup Bounty Platform connects fishermen with organizations funding ocean cleanup initiatives. Fishermen collect plastic waste during their regular operations, submit verification proofs, and receive token-based compensation once their cleanup efforts are validated by authorized verifiers.

## Core Features

### For Fishermen (Collectors)
- Register as verified collectors with profile information
- Submit plastic recovery claims with weight and location data
- Track claim status (pending, approved, rejected)
- Receive token rewards for approved recoveries
- View personal statistics and earnings history

### For Sponsors
- Fund the bounty pool with STX tokens
- Set reward rates per kilogram of recovered plastic
- Monitor total plastic recovered through platform
- Track sponsorship impact and funding utilization

### For Verifiers
- Authorized validators review submitted claims
- Approve legitimate plastic recovery submissions
- Reject fraudulent or unverifiable claims
- Maintain platform integrity through verification process

### Platform Administration
- Register and manage authorized verifiers
- Adjust reward rates based on funding availability
- Monitor platform statistics and health
- Emergency pause functionality for security

## Technical Architecture

### Data Structures
- **Collectors**: Registered fishermen with reputation scores
- **Claims**: Individual plastic recovery submissions
- **Sponsors**: Funding organizations and individuals
- **Verifiers**: Authorized claim validators
- **Platform Stats**: Aggregate metrics and performance data

### Security Features
- Role-based access control (admin, verifier, collector)
- Verification requirement for all payouts
- Owner-only administrative functions
- Withdrawal limits and validation checks

### Reward Mechanism
- Dynamic pricing per kilogram of recovered plastic
- Automatic calculation of rewards based on weight
- Direct token distribution upon claim approval
- Transparent reward tracking and history

## Smart Contract Functions

### Setup & Configuration
- `initialize-platform`: Set initial reward rates and parameters
- `register-verifier`: Add authorized claim validators
- `update-reward-rate`: Adjust compensation per kilogram

### Collector Operations
- `register-collector`: Sign up as plastic recovery participant
- `submit-claim`: Report recovered plastic with verification data
- `withdraw-rewards`: Transfer earned tokens to wallet

### Sponsor Operations
- `sponsor-cleanup`: Contribute funds to bounty pool
- `get-sponsor-stats`: View sponsorship history and impact

### Verification Operations
- `verify-claim`: Approve or reject submitted claims
- `get-pending-claims`: List claims awaiting verification

### Query Operations
- `get-collector-profile`: Retrieve collector information
- `get-claim-details`: View specific claim data
- `get-platform-stats`: Access aggregate platform metrics

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for testing

### Installation

```bash
cd ocean-cleanup-bounty
clarinet check
```

### Testing

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy
```

## Reward Economics

The platform uses a straightforward reward model:
- Base rate set by administrator (e.g., 1000 tokens per kg)
- Rewards calculated: `weight_kg * reward_rate`
- Funds distributed from sponsor pool upon verification
- Collectors can withdraw accumulated rewards anytime

## Verification Process

1. Collector submits claim with weight and location
2. Claim enters pending status with timestamp
3. Authorized verifier reviews evidence (off-chain photos/documentation)
4. Verifier approves or rejects claim on-chain
5. If approved, rewards automatically calculated and allocated
6. Collector withdraws rewards to their wallet

## Platform Sustainability

The system maintains long-term viability through:
- Continuous sponsor funding mechanism
- Adjustable reward rates based on pool balance
- Verification layer preventing fraud
- Reputation scoring for collectors
- Transparent statistics for all participants

## Use Cases

- Commercial fishing vessels collecting bycatch plastic
- Coastal communities organizing beach cleanups
- Marine conservation organizations funding initiatives
- Government agencies incentivizing ocean health
- Corporate sustainability programs sponsoring cleanup

## Impact Tracking

All participants can monitor:
- Total plastic removed from oceans (kilograms)
- Number of active collectors
- Total rewards distributed
- Sponsor contributions
- Geographic coverage of cleanup efforts

## Future Enhancements

- Integration with IoT weighing devices
- GPS verification for claim locations
- NFT certificates for milestone achievements
- Multi-tier reward structures for plastic types
- Partnership with recycling facilities

## License

This project is open source and available for ocean conservation efforts worldwide.

## Contact & Contribution

Built with Clarity on Stacks blockchain. Contributions welcome from developers passionate about ocean health and environmental sustainability.
