# ContractorChoice

ContractorChoice is a transparent bidding system for service provider selection and vendor performance rating built on the Stacks blockchain. This smart contract enables clients to post projects, contractors to submit competitive bids, and provides a comprehensive rating system for tracking contractor performance over time.

## Features

- **Project Management**: Clients can create projects with detailed specifications, budgets, and deadlines
- **Competitive Bidding**: Contractors can submit proposals with custom pricing and project details
- **Transparent Selection**: Project owners can review and select winning bids from submitted proposals
- **Performance Rating**: Comprehensive rating system (1-5 stars) with feedback for completed projects
- **Contractor Profiles**: Aggregated performance metrics including average ratings and project history
- **Status Tracking**: Real-time project status updates (open, assigned, completed, cancelled)
- **Bid Management**: Prevents duplicate bids and tracks all submissions per project

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Testing Framework**: Vitest with Clarinet SDK
- **TypeScript Support**: Full type definitions included

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.x
- Node.js v16 or higher
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ContractorChoice
```

2. Install dependencies:
```bash
cd ContractorChoice_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Creating a Project

```clarity
(contract-call? .ContractorChoice create-project
    "Website Development"
    "Build a responsive e-commerce website with payment integration"
    u50000000 ;; 50 STX budget
    u1000) ;; Deadline in blocks
```

### Submitting a Bid

```clarity
(contract-call? .ContractorChoice submit-bid
    u1 ;; project-id
    u45000000 ;; 45 STX bid amount
    "I can deliver this project in 4 weeks with modern React/Node.js stack")
```

### Selecting a Winning Bid

```clarity
(contract-call? .ContractorChoice select-bid
    u1 ;; project-id
    u1) ;; bid-id
```

### Rating a Contractor

```clarity
(contract-call? .ContractorChoice rate-contractor
    u1 ;; project-id
    'SP1CONTRACTOR... ;; contractor principal
    u5 ;; 5-star rating
    "Excellent work, delivered on time and exceeded expectations")
```

## Contract Functions

### Public Functions

#### `create-project`
Creates a new project listing for contractors to bid on.

**Parameters:**
- `title` (string-ascii 128): Project title
- `description` (string-ascii 512): Detailed project description
- `budget` (uint): Maximum budget in microSTX
- `deadline` (uint): Project deadline in block height

**Returns:** `(response uint uint)` - Project ID on success

#### `submit-bid`
Allows contractors to submit bids for open projects.

**Parameters:**
- `project-id` (uint): Target project identifier
- `amount` (uint): Bid amount in microSTX
- `proposal` (string-ascii 512): Detailed proposal description

**Returns:** `(response uint uint)` - Bid ID on success

#### `select-bid`
Enables project owners to select winning bids (only callable by project client).

**Parameters:**
- `project-id` (uint): Project identifier
- `bid-id` (uint): Selected bid identifier

**Returns:** `(response bool uint)` - Success status

#### `complete-project`
Marks projects as completed (only callable by project client).

**Parameters:**
- `project-id` (uint): Project identifier

**Returns:** `(response bool uint)` - Success status

#### `rate-contractor`
Allows clients to rate contractors after project completion.

**Parameters:**
- `project-id` (uint): Completed project identifier
- `contractor` (principal): Contractor's Stacks address
- `rating` (uint): Rating from 1-5 stars
- `feedback` (string-ascii 256): Written feedback

**Returns:** `(response bool uint)` - Success status

### Read-Only Functions

#### `get-project`
Retrieves complete project information.

**Parameters:**
- `project-id` (uint): Project identifier

**Returns:** Project data or none

#### `get-bid`
Fetches detailed bid information.

**Parameters:**
- `bid-id` (uint): Bid identifier

**Returns:** Bid data or none

#### `get-contractor-profile`
Gets aggregated contractor performance metrics.

**Parameters:**
- `contractor` (principal): Contractor's address

**Returns:** Profile data including average rating and project count

#### `get-project-rating`
Retrieves rating and feedback for a specific project.

**Parameters:**
- `contractor` (principal): Contractor's address
- `project-id` (uint): Project identifier

**Returns:** Rating data or none

## Data Structures

### Project
```clarity
{
    client: principal,
    title: (string-ascii 128),
    description: (string-ascii 512),
    budget: uint,
    deadline: uint,
    status: (string-ascii 20), ;; "open", "assigned", "completed", "cancelled"
    selected-bid-id: (optional uint),
    created-at: uint
}
```

### Bid
```clarity
{
    project-id: uint,
    contractor: principal,
    amount: uint,
    proposal: (string-ascii 512),
    submitted-at: uint,
    status: (string-ascii 20) ;; "pending", "selected", "rejected"
}
```

### Contractor Profile
```clarity
{
    total-projects: uint,
    total-rating: uint,
    rating-count: uint,
    average-rating: uint
}
```

## Deployment

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contracts
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Security Considerations

### Access Controls
- Only project clients can select winning bids and mark projects as completed
- Only project clients can rate contractors for their projects
- Contractors cannot submit multiple bids for the same project
- Ratings can only be submitted once per project-contractor pair

### Data Validation
- Project titles limited to 128 characters
- Descriptions and proposals limited to 512 characters
- Ratings must be between 1-5 stars
- Projects must be in correct status for state transitions

### Error Handling
The contract implements comprehensive error handling with specific error codes:
- `ERR-UNAUTHORIZED (401)`: Access denied
- `ERR-NOT-FOUND (404)`: Resource not found
- `ERR-INVALID-BID (400)`: Invalid bid submission
- `ERR-PROJECT-CLOSED (403)`: Project not available for action
- `ERR-ALREADY-RATED (409)`: Duplicate rating attempt
- `ERR-INVALID-RATING (422)`: Rating outside valid range

### Best Practices
- Always verify project status before performing operations
- Check contractor profiles before selecting bids
- Implement off-chain validation for enhanced user experience
- Consider implementing escrow mechanisms for payment security
- Regular security audits recommended for production deployment

## Testing

The project includes comprehensive test coverage using Vitest and Clarinet SDK:

```bash
# Run all tests
npm test

# Run tests with coverage report
npm run test:report

# Watch mode for development
npm run test:watch
```

Test files are located in `tests/ContractorChoice.test.ts` and cover all major contract functionality including edge cases and error conditions.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add comprehensive tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

This project is licensed under the ISC License - see the package.json file for details.

## Contract Version

- **Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5

For questions, issues, or contributions, please refer to the project's issue tracker and documentation.