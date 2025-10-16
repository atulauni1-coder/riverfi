
A community-driven blockchain incentive system that rewards participants for river and water body cleanup activities, fostering environmental stewardship through decentralized token rewards.

## Overview

RiverFi is a revolutionary blockchain-based platform that combines environmental conservation with community incentives. The system rewards individuals and organizations who participate in river cleanup activities with RiverFi tokens, creating a sustainable ecosystem where environmental impact directly translates to tangible rewards.

## Features

### Cleanup Rewards Contract
- **Activity Tracking**: Record and verify cleanup activities with location data
- **Token Rewards System**: Automatic token distribution based on cleanup metrics
- **Impact Measurement**: Track waste collected, area cleaned, and environmental impact
- **Leaderboard System**: Community rankings based on contribution and consistency
- **Milestone Rewards**: Bonus rewards for reaching cleanup milestones
- **Seasonal Campaigns**: Special events and campaigns with multiplied rewards

### Community Governance Contract
- **Peer Verification**: Community-driven verification of cleanup activities
- **Proposal System**: Submit proposals for new cleanup locations and initiatives
- **Voting Mechanism**: Token-weighted voting on community decisions
- **Reputation System**: Build trust through consistent verified contributions
- **Validator Network**: Authorized validators for high-value cleanup verification
- **Dispute Resolution**: Democratic resolution of disputed cleanup claims

## System Architecture

The RiverFi ecosystem consists of two interconnected smart contracts:

1. **cleanup-rewards.clar**: Core rewards and tracking system
2. **community-governance.clar**: Community verification and governance

## Data Models

### Cleanup Activity Record
```clarity
{
  id: uint,
  participant: principal,
  location: {
    river-name: string,
    coordinates: {lat: int, lng: int},
    region: string
  },
  activity-data: {
    waste-collected-kg: uint,
    area-cleaned-sqm: uint,
    activity-type: string,
    duration-minutes: uint,
    photo-hash: string
  },
  rewards: {
    base-tokens: uint,
    bonus-tokens: uint,
    total-tokens: uint
  },
  verification: {
    status: string,
    verifier: principal,
    community-votes: uint,
    timestamp: uint
  },
  created-at: uint
}
```

### Participant Profile
```clarity
{
  participant: principal,
  profile: {
    username: string,
    total-cleanups: uint,
    total-tokens-earned: uint,
    total-waste-collected: uint,
    total-area-cleaned: uint,
    streak-days: uint,
    reputation-score: uint,
    badges: list,
    join-date: uint
  },
  rankings: {
    current-rank: uint,
    monthly-rank: uint,
    all-time-rank: uint
  }
}
```

### Governance Proposal
```clarity
{
  proposal-id: uint,
  proposer: principal,
  title: string,
  description: string,
  proposal-type: string,
  target-location: optional,
  funding-request: optional,
  voting-period: uint,
  votes-for: uint,
  votes-against: uint,
  status: string,
  created-at: uint,
  expires-at: uint
}
```

## Key Features

### Environmental Impact Tracking
- **Real-time Metrics**: Track collective environmental impact in real-time
- **Location Mapping**: GPS-based tracking of cleanup locations
- **Impact Visualization**: Interactive maps showing cleanup progress
- **Historical Data**: Long-term tracking of river health improvements
- **Scientific Integration**: Partnership with environmental research organizations

### Token Economics
- **Base Rewards**: Tokens earned per kilogram of waste collected
- **Area Multipliers**: Bonus rewards based on area cleaned
- **Consistency Bonuses**: Additional rewards for regular participation
- **Milestone Achievements**: Special rewards for reaching cleanup goals
- **Community Challenges**: Group challenges with shared reward pools

### Verification System
- **Photo Evidence**: Cryptographic hashing of before/after photos
- **GPS Verification**: Location-based proof of cleanup activities
- **Peer Review**: Community validation of cleanup claims
- **Validator Network**: Expert validators for high-value activities
- **Reputation Weighting**: Verification power based on community reputation

### Gamification Elements
- **Achievement Badges**: Special badges for various accomplishments
- **Leaderboards**: Multiple ranking categories and timeframes
- **Seasonal Events**: Limited-time campaigns with special rewards
- **Team Challenges**: Group activities and competitions
- **Progress Tracking**: Personal and community progress visualization

## Usage Examples

### Recording a Cleanup Activity
```clarity
(contract-call? .cleanup-rewards record-cleanup-activity
  "Thames River"
  51507000    ;; latitude (scaled)
  -141000     ;; longitude (scaled)
  "Central London"
  u15         ;; waste collected (kg)
  u100        ;; area cleaned (sqm)
  "General"   ;; activity type
  u120        ;; duration (minutes)
  "photo-hash-xyz123")
```

### Verifying Community Activity
```clarity
(contract-call? .community-governance verify-cleanup
  u1          ;; activity ID
  true        ;; approved
  "Excellent cleanup work, well documented")
```

### Submitting Governance Proposal
```clarity
(contract-call? .community-governance submit-proposal
  "New Thames Cleanup Initiative"
  "Monthly organized cleanup for Thames riverbank"
  "location-proposal"
  (some "Thames River, London")
  none
  u10080)     ;; voting period (1 week in minutes)
```

### Claiming Milestone Rewards
```clarity
(contract-call? .cleanup-rewards claim-milestone-reward
  "waste-warrior"    ;; milestone type
  u100)              ;; achievement level
```

## Development Setup

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) - Clarity development toolkit
- Node.js (for testing framework)
- Stacks CLI (optional)

### Installation
```bash
# Clone the repository
cd riverfi

# Install dependencies
npm install

# Check contracts
clarinet check

# Run tests
clarinet test
```

### Testing
```bash
# Validate contract syntax
clarinet check

# Run unit tests
clarinet test

# Interactive console for testing
clarinet console
```

## Contract Deployment

### Local Development
```bash
clarinet integrate
```

### Testnet Deployment
```bash
clarinet publish --testnet
```

### Mainnet Deployment
```bash
clarinet publish --mainnet
```

## API Reference

### Cleanup Rewards Functions

#### Public Functions
- `record-cleanup-activity`: Record a new cleanup activity
- `claim-tokens`: Claim accumulated token rewards
- `claim-milestone-reward`: Claim special milestone bonuses
- `update-participant-profile`: Update user profile information
- `join-seasonal-campaign`: Participate in special events

#### Read-Only Functions
- `get-cleanup-activity`: Retrieve activity details by ID
- `get-participant-profile`: Get complete participant profile
- `get-leaderboard`: Retrieve rankings for specified category
- `get-total-impact`: Get community-wide environmental impact
- `calculate-rewards`: Preview rewards for given cleanup metrics
- `get-active-campaigns`: List current seasonal campaigns

### Community Governance Functions

#### Public Functions
- `verify-cleanup`: Verify a cleanup activity as community member
- `submit-proposal`: Create new governance proposals
- `vote-on-proposal`: Cast votes on active proposals
- `become-validator`: Apply to become authorized validator
- `dispute-activity`: Challenge suspicious cleanup claims

#### Read-Only Functions
- `get-proposal`: Retrieve proposal details and voting status
- `get-verification-status`: Check activity verification progress
- `get-validator-list`: List authorized validators
- `get-community-stats`: Community participation statistics
- `get-reputation-score`: Get user reputation metrics
- `get-pending-verifications`: List activities pending verification

## Environmental Impact

### Measurable Outcomes
- **Waste Removed**: Total kilograms of waste collected from waterways
- **Area Restored**: Square meters of riverbank and water areas cleaned
- **Water Quality**: Improvements in water quality metrics over time
- **Biodiversity**: Recovery of local ecosystems and wildlife
- **Community Engagement**: Number of active participants and events

### Partnerships
- **Environmental NGOs**: Collaboration with established conservation organizations
- **Research Institutions**: Data sharing for environmental research
- **Local Governments**: Integration with municipal cleanup programs
- **Corporate Sponsors**: Business partnerships for additional funding
- **Educational Institutions**: Student participation and research projects

## Token Utility

### Reward Categories
- **Base Rewards**: Standard tokens per cleanup activity
- **Efficiency Bonuses**: Rewards for high impact per time spent
- **Consistency Rewards**: Bonuses for regular participation
- **Leadership Rewards**: Extra tokens for organizing community events
- **Innovation Rewards**: Bonuses for creative cleanup solutions

### Token Uses
- **Governance Voting**: Participate in community decision-making
- **Marketplace Access**: Exchange tokens for eco-friendly products
- **Event Access**: Premium access to exclusive cleanup events
- **Equipment Rental**: Subsidized access to cleanup equipment
- **Educational Programs**: Access to environmental education resources

## Verification System

### Multi-layer Verification
1. **Automated Checks**: Basic validation of submitted data
2. **Peer Review**: Community member verification votes
3. **Validator Approval**: Expert validator final verification
4. **Challenge Period**: Time window for disputes and corrections
5. **Final Settlement**: Permanent record of verified activities

### Evidence Requirements
- **Photo Documentation**: Before and after cleanup photos
- **GPS Coordinates**: Location verification with timestamp
- **Waste Documentation**: Photos of collected waste with measurements
- **Time Tracking**: Duration and effort documentation
- **Impact Assessment**: Estimated environmental impact metrics

## Community Features

### Social Elements
- **User Profiles**: Customizable profiles with achievement showcases
- **Activity Feed**: Social timeline of community cleanup activities
- **Groups and Teams**: Form cleanup groups and team challenges
- **Messaging System**: Coordinate cleanup activities and events
- **Event Organization**: Community-organized cleanup events

### Recognition System
- **Achievement Badges**: Various categories of accomplishment recognition
- **Hall of Fame**: Recognition for top contributors
- **Monthly Spotlights**: Featured community member highlights
- **Annual Awards**: Special recognition for outstanding contributions
- **Legacy Projects**: Long-term recognition for transformative efforts

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement environmental impact tracking
4. Write comprehensive tests
5. Ensure all contracts pass `clarinet check`
6. Submit a pull request with impact analysis

## License

MIT License - see LICENSE file for details

## Support

For questions or support:
- Create an issue in the GitHub repository
- Join our Discord community
- Contact the development team
- Check the documentation wiki

## Roadmap

- [ ] Mobile app for field data collection
- [ ] IoT sensor integration for water quality monitoring
- [ ] Machine learning for impact prediction and optimization
- [ ] Carbon credit integration for additional rewards
- [ ] International expansion to multiple river systems
- [ ] Corporate partnership marketplace
- [ ] Educational curriculum development
- [ ] AR/VR cleanup training modules

## Partnerships

### Environmental Organizations
- Partnership with local and international environmental NGOs
- Collaboration with river conservation groups
- Integration with existing cleanup programs
- Scientific advisory board participation

### Technology Partners
- IoT sensor networks for real-time monitoring
- Satellite imagery for impact verification
- Mobile app development partnerships
- Blockchain infrastructure providers

### Academic Collaborations
- Environmental research partnerships
- Student volunteer programs
- Data sharing for academic research
- Educational curriculum development

## Impact Measurement

### Environmental Metrics
- Water quality improvement indices
- Waste reduction measurements
- Ecosystem health indicators
- Biodiversity recovery tracking
- Carbon footprint reduction

### Social Metrics
- Community participation rates
- Volunteer retention statistics
- Educational program reach
- Public awareness improvements
- Behavioral change indicators

### Economic Metrics
- Cost-effectiveness of cleanup efforts
- Economic value of environmental restoration
- Job creation through cleanup activities
- Tourism and recreation improvements
- Property value impacts in cleaned areas

## Disclaimer

RiverFi is designed to complement, not replace, existing environmental conservation efforts. Participants should always follow local environmental regulations and safety guidelines. The token rewards are incentives for positive environmental action and do not guarantee specific environmental outcomes. Always consult local authorities for proper waste disposal and environmental protection procedures.