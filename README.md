# GleamReap Smart Contract

## Description

GleamReap is a comprehensive Clarity smart contract that implements a decentralized performance rights management platform on the Stacks blockchain. The contract revolutionizes how creators monetize their intellectual property through automated micro-licensing and real-time royalty distribution.

The platform uses an innovative "Performance Fingerprinting" system that combines content hashing with geolocation and temporal data to create unique identifiers for every performance. This enables automatic detection and compensation whenever content is used across the ecosystem. The contract implements a "Fractional Rights Tree" architecture where each piece of content supports multiple ownership layers that can be independently traded and monetized, with automated royalty calculations and distribution to all stakeholders including creators, performers, producers, and venue owners.

## Features

- **Content Registry**: Register and manage intellectual property with cryptographic content hashing
- **Fractional Rights Management**: Support multiple rights holders per content with customizable percentage allocations
- **Performance Fingerprinting**: Track each content usage with unique fingerprints combining location, timestamp, and duration data
- **Automated Royalty Distribution**: Platform fee calculation and distribution to rights holders based on ownership percentages
- **Creator DAO Governance**: Voting power accumulation based on content success and revenue generation
- **Real-time Analytics**: Track total streams, venues, duration, and average revenue per content
- **Royalty Balance Management**: Accumulated earnings with secure withdrawal functionality
- **Active Status Control**: Content creators can toggle availability of their content
- **Platform Treasury Management**: Configurable platform fee collection (2% default)

## Contract Functions

### Read-Only Functions

**get-content** `(content-id uint) -> (optional content-data)`
- Retrieves content information including creator, hash, title, performance stats, and active status

**get-rights-holder** `(content-id uint) (holder principal) -> (optional rights-data)`
- Returns rights holder information including percentage ownership, role, and registration timestamp

**get-performance** `(performance-id uint) -> (optional performance-data)`
- Fetches performance record with all associated metadata and verification status

**get-royalty-balance** `(holder principal) -> {balance: uint}`
- Returns accumulated royalty balance available for withdrawal

**get-governance-power** `(creator principal) -> {voting-power: uint}`
- Retrieves DAO voting power based on content success metrics

**get-content-analytics** `(content-id uint) -> (optional analytics-data)`
- Returns comprehensive analytics including total streams, venues, duration, and average revenue

**get-platform-treasury** `() -> principal`
- Returns the current platform treasury address

**calculate-platform-fee** `(amount uint) -> uint`
- Calculates platform fee (2%) for a given revenue amount

**calculate-net-revenue** `(gross-revenue uint) -> uint`
- Calculates net revenue after platform fee deduction

### Public Functions

**register-content** `(content-hash (string-ascii 64)) (title (string-utf8 256)) -> (response uint uint)`
- Registers new intellectual property content
- Assigns 100% initial rights to creator
- Initializes analytics tracking
- Returns new content ID on success

**add-rights-holder** `(content-id uint) (holder principal) (percentage uint) (role (string-ascii 32)) -> (response bool uint)`
- Adds or updates rights holder for content
- Only callable by content creator
- Percentage in basis points (10000 = 100%)
- Roles: "creator", "performer", "producer", "venue"

**record-performance** `(content-id uint) (venue (optional principal)) (location-hash (string-ascii 64)) (duration uint) (fingerprint (string-ascii 128)) (revenue uint) -> (response uint uint)`
- Records a new performance with unique fingerprint
- Updates content statistics and analytics
- Tracks venue, location, timestamp, and revenue
- Returns new performance ID

**verify-and-distribute** `(performance-id uint) -> (response bool uint)`
- Verifies performance and distributes royalties
- Deducts 2% platform fee
- Distributes remaining revenue to rights holders
- Increases governance power for creators
- Can only be called once per performance

**withdraw-royalties** `() -> (response uint uint)`
- Withdraws accumulated royalty balance to caller
- Resets balance to zero after withdrawal
- Returns withdrawn amount

**toggle-content-status** `(content-id uint) -> (response bool uint)`
- Toggles content active/inactive status
- Only callable by content creator
- Inactive content cannot have new performances recorded

**set-platform-treasury** `(new-treasury principal) -> (response bool uint)`
- Updates platform treasury address
- Only callable by contract owner
- Used for platform fee collection

## Usage Examples

### Registering New Content

```clarity
;; Register a new song with content hash
(contract-call? .gleam-reap register-content
    "a1b2c3d4e5f6..."
    u"My Original Song")
;; Returns: (ok u1) - Content ID 1
```

### Adding Rights Holders

```clarity
;; Add a producer with 20% rights (2000 basis points)
(contract-call? .gleam-reap add-rights-holder
    u1
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u2000
    "producer")
;; Returns: (ok true)
```

### Recording a Performance

```clarity
;; Record a venue performance with fingerprint
(contract-call? .gleam-reap record-performance
    u1                                    ;; content-id
    (some 'SP1J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7) ;; venue
    "geohash_12345"                      ;; location-hash
    u180                                  ;; duration (seconds)
    "audio_fingerprint_abcd123"          ;; unique fingerprint
    u1000000)                            ;; revenue (microSTX)
;; Returns: (ok u1) - Performance ID 1
```

### Verifying and Distributing Royalties

```clarity
;; Verify performance and distribute royalties to all rights holders
(contract-call? .gleam-reap verify-and-distribute u1)
;; Platform receives 2% fee, remaining distributed to rights holders
;; Returns: (ok true)
```

### Checking Analytics

```clarity
;; View content performance analytics
(contract-call? .gleam-reap get-content-analytics u1)
;; Returns: (some {total-streams: u15, total-venues: u8,
;;                total-duration: u2700, average-revenue: u950000})
```

### Withdrawing Royalties

```clarity
;; Withdraw accumulated royalties
(contract-call? .gleam-reap withdraw-royalties)
;; Returns: (ok u5000000) - Amount withdrawn in microSTX
```

## Testing

To test the GleamReap smart contract:

1. Install dependencies:
```bash
cd gleam-reap
npm install
```

2. Run the test suite:
```bash
npm test
```

3. Run clarinet check to verify contract syntax:
```bash
clarinet check
```

4. Test individual functions in the Clarinet console:
```bash
clarinet console
```

5. Deploy to testnet for integration testing:
```bash
clarinet deploy --testnet
```

### Test Scenarios

- Content registration with various hash and title formats
- Multi-holder rights distribution with different percentage splits
- Performance recording with and without venue information
- Royalty distribution calculations with platform fees
- Governance power accumulation based on content revenue
- Analytics accuracy across multiple performances
- Edge cases: zero values, maximum values, duplicate operations
- Authorization checks for creator-only functions
- Balance management and withdrawal flows
