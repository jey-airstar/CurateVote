# CurateVote

Decentralized music curation contract for community-driven playlist governance and shared listening experience voting with on-chain royalty aggregation.

## Overview

CurateVote is a Clarity smart contract built on the Stacks blockchain that enables decentralized music curation and playlist governance. The contract allows communities to collaboratively create playlists, vote on songs, track listening experiences, and manage transparent on-chain royalty distribution to artists.

## Features

### Core Functionality

- **Playlist Management**: Users can create and manage community-driven playlists with customizable names and descriptions
- **Song Registry**: Artists can add songs to the platform with metadata including title and URI
- **Community Voting**: Democratic voting system where users can vote for songs in playlists with weighted votes
- **Automatic Approval**: Songs receiving 10 or more votes are automatically approved for playlists
- **Listening Session Tracking**: Records user listening sessions and play counts for each song
- **On-Chain Royalty Aggregation**: Transparent royalty tracking and distribution system for artists
- **Curator Reputation System**: Tracks curator contributions including playlists created, songs added, and votes received
- **Playlist Status Control**: Playlist creators can activate or deactivate their playlists

### Data Tracking

- Total votes per playlist and song
- Play counts and listening history per user
- Royalty balances and total earnings for artists
- Curator statistics and reputation metrics
- Temporal data with block height timestamps

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0

### Data Structures

#### Playlists
- Unique playlist ID
- Creator principal address
- Name (up to 100 ASCII characters)
- Description (up to 500 UTF-8 characters)
- Creation block height
- Active status flag
- Total votes and songs count

#### Songs
- Unique song ID
- Artist principal address
- Title (up to 200 UTF-8 characters)
- URI (up to 256 ASCII characters)
- Addition block height
- Total votes and plays
- Accumulated royalties

#### Voting System
- Weighted voting mechanism
- One vote per user per song per playlist
- Vote tracking with timestamps
- Automatic song approval at 10+ votes

#### Royalty System
- Per-artist balance tracking
- Total earnings history
- Withdrawal mechanism
- Aggregate royalty statistics

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js (v16 or higher)
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CurateVote
```

2. Navigate to the contract directory:
```bash
cd CurateVote_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Run tests with coverage and cost analysis:
```bash
npm run test:report
```

6. Run tests in watch mode:
```bash
npm run test:watch
```

## Usage Examples

### Creating a Playlist

```clarity
(contract-call? .CurateVote create-playlist "Indie Favorites" u"A collection of the best indie tracks")
```

Returns: `(ok u1)` where `u1` is the playlist ID

### Adding a Song

```clarity
(contract-call? .CurateVote add-song u"Amazing Track" "ipfs://QmXxXxXxXxXxXxXxXxXxXxXxXxXxXxXxXxXxXxXxX")
```

Returns: `(ok u1)` where `u1` is the song ID

### Adding a Song to a Playlist

```clarity
(contract-call? .CurateVote add-song-to-playlist u1 u1)
```

Returns: `(ok true)` if successful

### Voting for a Song

```clarity
(contract-call? .CurateVote vote-for-song u1 u1 u5)
```

Parameters: playlist-id, song-id, vote-weight
Returns: `(ok true)` if successful

### Recording a Listening Session

```clarity
(contract-call? .CurateVote record-play u1 u100)
```

Parameters: song-id, royalty-amount
Returns: `(ok true)` and credits royalties to the artist

### Withdrawing Royalties

```clarity
(contract-call? .CurateVote withdraw-royalties)
```

Returns: `(ok balance)` with the withdrawn amount

### Toggling Playlist Status

```clarity
(contract-call? .CurateVote toggle-playlist-status u1)
```

Returns: `(ok true)` if successful (creator only)

## Contract Functions Documentation

### Public Functions

#### `create-playlist`
Creates a new playlist and increments curator reputation.

**Parameters:**
- `name` (string-ascii 100): Playlist name
- `description` (string-utf8 500): Playlist description

**Returns:** `(ok playlist-id)` or error

**Errors:**
- `err-invalid-amount (u105)`: Empty playlist name

---

#### `add-song`
Adds a new song to the contract registry.

**Parameters:**
- `title` (string-utf8 200): Song title
- `uri` (string-ascii 256): Song resource URI

**Returns:** `(ok song-id)` or error

**Errors:**
- `err-invalid-amount (u105)`: Empty title or URI

---

#### `add-song-to-playlist`
Adds an existing song to a playlist.

**Parameters:**
- `playlist-id` (uint): Target playlist ID
- `song-id` (uint): Song to add

**Returns:** `(ok true)` or error

**Errors:**
- `err-not-found (u101)`: Playlist or song doesn't exist
- `err-playlist-closed (u106)`: Playlist is inactive
- `err-already-exists (u102)`: Song already in playlist

---

#### `vote-for-song`
Vote for a song in a playlist with a weighted vote.

**Parameters:**
- `playlist-id` (uint): Playlist containing the song
- `song-id` (uint): Song to vote for
- `vote-weight` (uint): Vote weight (must be > 0)

**Returns:** `(ok true)` or error

**Errors:**
- `err-not-found (u101)`: Playlist or song doesn't exist
- `err-playlist-closed (u106)`: Playlist is inactive
- `err-invalid-amount (u105)`: Vote weight is zero
- `err-already-voted (u104)`: User already voted for this song in this playlist

---

#### `record-play`
Records a listening session and distributes royalties to the artist.

**Parameters:**
- `song-id` (uint): Song being played
- `royalty-amount` (uint): Royalty amount to credit

**Returns:** `(ok true)` or error

**Errors:**
- `err-not-found (u101)`: Song doesn't exist
- `err-invalid-amount (u105)`: Royalty amount is zero

---

#### `withdraw-royalties`
Allows artists to withdraw accumulated royalties.

**Parameters:** None

**Returns:** `(ok balance)` with withdrawn amount or error

**Errors:**
- `err-not-found (u101)`: No royalty record found
- `err-insufficient-balance (u107)`: Balance is zero

---

#### `toggle-playlist-status`
Toggles the active status of a playlist (creator only).

**Parameters:**
- `playlist-id` (uint): Playlist to toggle

**Returns:** `(ok true)` or error

**Errors:**
- `err-not-found (u101)`: Playlist doesn't exist
- `err-unauthorized (u103)`: Caller is not the playlist creator

---

### Read-Only Functions

#### `get-playlist`
Retrieves playlist details by ID.

**Parameters:**
- `playlist-id` (uint): Playlist ID

**Returns:** `(ok (some playlist-data))` or `(ok none)`

---

#### `get-song`
Retrieves song details by ID.

**Parameters:**
- `song-id` (uint): Song ID

**Returns:** `(ok (some song-data))` or `(ok none)`

---

#### `get-playlist-song`
Retrieves song details within a specific playlist.

**Parameters:**
- `playlist-id` (uint): Playlist ID
- `song-id` (uint): Song ID

**Returns:** `(ok (some playlist-song-data))` or `(ok none)`

---

#### `has-user-voted`
Checks if a user has voted for a song in a playlist.

**Parameters:**
- `voter` (principal): User address
- `playlist-id` (uint): Playlist ID
- `song-id` (uint): Song ID

**Returns:** `(ok true)` or `(ok false)`

---

#### `get-listening-session`
Retrieves listening session data for a user and song.

**Parameters:**
- `user` (principal): User address
- `song-id` (uint): Song ID

**Returns:** `(ok (some session-data))` or `(ok none)`

---

#### `get-royalty-balance`
Retrieves royalty balance for an artist.

**Parameters:**
- `artist` (principal): Artist address

**Returns:** `(ok (some royalty-data))` or `(ok none)`

---

#### `get-curator-reputation`
Retrieves curator reputation statistics.

**Parameters:**
- `curator` (principal): Curator address

**Returns:** `(ok (some reputation-data))` or `(ok none)`

---

#### `get-playlist-counter`
Returns the total number of playlists created.

**Returns:** `(ok count)`

---

#### `get-song-counter`
Returns the total number of songs added.

**Returns:** `(ok count)`

---

#### `get-total-royalties`
Returns the total royalties distributed across all songs.

**Returns:** `(ok total)`

---

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract in the console:
```clarity
(contract-call? .CurateVote get-playlist-counter)
```

### Testnet Deployment

1. Configure your `Clarinet.toml` with testnet settings

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet contracts check
```

### Mainnet Deployment

1. Update `Clarinet.toml` for mainnet configuration

2. Ensure thorough testing on testnet first

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify the contract on a Stacks explorer

## Security Notes

### Access Control

- **Playlist Status**: Only the playlist creator can toggle playlist active status
- **Voting Restrictions**: Users can only vote once per song per playlist
- **Royalty Withdrawals**: Only artists can withdraw their own royalties

### Input Validation

- All string inputs have length constraints to prevent spam
- Vote weights must be greater than zero
- Royalty amounts must be greater than zero
- Playlist and song existence is validated before operations

### Known Limitations

1. **Royalty Distribution**: The current implementation tracks royalty balances but does not implement actual STX or token transfers. Integration with STX transfers or SIP-010 tokens would be required for production use.

2. **Vote Weight Verification**: The contract accepts any positive vote weight. A production implementation should validate vote weights against user stakes or implement a reputation-based weighting system.

3. **Duplicate Prevention**: Songs can be added to multiple playlists, but the same song cannot be added twice to the same playlist.

4. **Playlist Closure**: Inactive playlists prevent new votes and song additions but retain all historical data.

### Best Practices

- Always verify playlist and song IDs before operations
- Check playlist active status before voting or adding songs
- Artists should regularly monitor and withdraw royalties
- Curators should build reputation through consistent, quality contributions
- Use appropriate vote weights based on community guidelines

### Potential Attack Vectors

- **Vote Flooding**: Multiple accounts could be created to vote for specific songs. Consider implementing reputation-based voting or stake requirements.
- **Royalty Gaming**: The royalty amount is user-provided. Production implementations should calculate royalties based on predefined rates.
- **Playlist Spam**: No restrictions on playlist creation. Consider implementing rate limiting or reputation requirements.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Requested resource not found |
| u102 | err-already-exists | Resource already exists |
| u103 | err-unauthorized | User not authorized for operation |
| u104 | err-already-voted | User already voted for this song |
| u105 | err-invalid-amount | Invalid amount or empty value |
| u106 | err-playlist-closed | Playlist is inactive |
| u107 | err-insufficient-balance | Insufficient balance for withdrawal |

## Contributing

Contributions are welcome. Please ensure all tests pass before submitting pull requests.

## License

ISC

## Contact

For questions, issues, or contributions, please open an issue in the repository.
