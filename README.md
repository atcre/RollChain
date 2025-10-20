# RollChain

A consecutive dice rolling casino game built on the Stacks blockchain where players build multipliers through successful rolls and can cash out at any time.

## Overview

RollChain is a decentralized casino game that combines luck and strategy. Players place a bet, roll virtual dice, and build up multipliers with each successful roll. The longer the winning streak, the higher the potential payout. Players can cash out at any moment to claim their winnings, or risk it all for even higher multipliers.

## Features

- **Consecutive Roll Mechanics**: Build winning streaks by rolling 4, 5, or 6 on a six-sided die
- **Dynamic Multipliers**: Each successful roll increases your multiplier by 10%
- **Cash Out Anytime**: Claim your winnings at any point during your streak
- **Player Statistics**: Track total wagered, total won, games played, and best streak
- **Game History**: Review your last game results including final streak, multiplier, and payout
- **Transparent Randomness**: Uses Stacks VRF (Verifiable Random Function) for provably fair dice rolls
- **Configurable Betting**: Min bet of 0.1 STX, max bet of 100 STX
- **House Management**: Contract owner can fund and withdraw from the house balance

## Technical Specifications

### Blockchain Details
- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5

### Game Parameters
- **Minimum Bet**: 0.1 STX (100,000 microSTX)
- **Maximum Bet**: 100 STX (100,000,000 microSTX)
- **House Edge**: 5%
- **Multiplier Increment**: 10% per successful roll
- **Base Multiplier**: 100% (1x)
- **Winning Roll**: 4, 5, or 6 (50% probability)

### Game Mechanics
- Roll a six-sided die using on-chain VRF randomness
- Win condition: Roll 4, 5, or 6
- Each successful roll adds 10% to your current multiplier
- Roll 1, 2, or 3 ends the game and you lose your bet
- Cash out anytime during a winning streak to claim winnings

### Payout Calculation
```
Payout = Bet Amount × (Current Multiplier / 100)
Current Multiplier = 100 + (Streak × 10)
```

Example:
- Bet: 1 STX
- Streak: 5 successful rolls
- Multiplier: 100 + (5 × 10) = 150%
- Payout: 1 STX × 1.5 = 1.5 STX

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/command-line-interface) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd RollChain
```

2. Navigate to the contract directory:
```bash
cd RollChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Starting a Game

Start a new game by placing a bet (amount in microSTX):

```clarity
(contract-call? .RollChain start-game u1000000) ;; Bet 1 STX
```

Response: `(ok true)`

### Rolling the Dice

Roll the dice to continue your streak:

```clarity
(contract-call? .RollChain roll)
```

Successful roll response:
```clarity
(ok {
  success: true,
  dice-result: u5,
  streak: u1,
  multiplier: u110
})
```

Failed roll response:
```clarity
(ok {
  success: false,
  dice-result: u2,
  streak: u0,
  multiplier: u0
})
```

### Cashing Out

Cash out your winnings at any time:

```clarity
(contract-call? .RollChain cash-out)
```

Response:
```clarity
(ok {
  payout: u1500000,
  streak: u5,
  multiplier: u150
})
```

### Querying Game State

Get your current active game:
```clarity
(contract-call? .RollChain get-game tx-sender)
```

Get your player statistics:
```clarity
(contract-call? .RollChain get-player-stats tx-sender)
```

Get your last game history:
```clarity
(contract-call? .RollChain get-game-history tx-sender)
```

Get contract information:
```clarity
(contract-call? .RollChain get-contract-info)
```

## Contract Functions Documentation

### Public Functions

#### `start-game`
```clarity
(define-public (start-game (bet-amount uint)))
```
Starts a new game with the specified bet amount.

**Parameters:**
- `bet-amount`: Amount to bet in microSTX (min: 100,000, max: 100,000,000)

**Returns:** `(ok true)` on success

**Errors:**
- `err-invalid-bet` (u104): Bet amount outside allowed range
- `err-game-already-exists` (u102): Player already has an active game

#### `roll`
```clarity
(define-public (roll))
```
Rolls the dice for the active game. Wins on 4, 5, or 6; loses on 1, 2, or 3.

**Returns:**
- Success: `{success: true, dice-result: uint, streak: uint, multiplier: uint}`
- Failure: `{success: false, dice-result: uint, streak: u0, multiplier: u0}`

**Errors:**
- `err-game-not-found` (u101): No active game found
- `err-game-over` (u105): Game is not active

#### `cash-out`
```clarity
(define-public (cash-out))
```
Cashes out the current game and transfers winnings to the player.

**Returns:** `{payout: uint, streak: uint, multiplier: uint}`

**Errors:**
- `err-game-not-found` (u101): No active game found
- `err-game-over` (u105): Game is not active
- `err-insufficient-balance` (u103): House doesn't have enough funds

#### `fund-house`
```clarity
(define-public (fund-house (amount uint)))
```
Owner-only function to deposit STX into the house balance.

**Parameters:**
- `amount`: Amount in microSTX to deposit

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only` (u100): Caller is not the contract owner

#### `withdraw-house`
```clarity
(define-public (withdraw-house (amount uint)))
```
Owner-only function to withdraw STX from the house balance.

**Parameters:**
- `amount`: Amount in microSTX to withdraw

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only` (u100): Caller is not the contract owner
- `err-insufficient-balance` (u103): House balance too low

### Read-Only Functions

#### `get-game`
```clarity
(define-read-only (get-game (player principal)))
```
Retrieves the current active game for a player.

**Returns:** Optional game state with bet-amount, current-streak, current-multiplier, is-active, total-rolled

#### `get-player-stats`
```clarity
(define-read-only (get-player-stats (player principal)))
```
Retrieves cumulative statistics for a player.

**Returns:** Optional stats with total-wagered, total-won, games-played, best-streak

#### `get-game-history`
```clarity
(define-read-only (get-game-history (player principal)))
```
Retrieves the last completed game for a player.

**Returns:** Optional history with bet-amount, final-streak, final-multiplier, payout, won

#### `get-house-balance`
```clarity
(define-read-only (get-house-balance))
```
Returns the current house balance in microSTX.

#### `get-total-games-played`
```clarity
(define-read-only (get-total-games-played))
```
Returns the total number of games played across all players.

#### `get-total-volume`
```clarity
(define-read-only (get-total-volume))
```
Returns the total volume wagered in microSTX.

#### `get-contract-info`
```clarity
(define-read-only (get-contract-info))
```
Returns comprehensive contract information including betting limits, game parameters, and current statistics.

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet in Clarinet:
```bash
clarinet integrate
```

2. Update the testnet configuration in `settings/Testnet.toml` if needed

3. Deploy to testnet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Review and update mainnet settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Fund the house balance after deployment:
```clarity
(contract-call? .RollChain fund-house u10000000000) ;; Fund with 10,000 STX
```

### Post-Deployment Steps

1. Verify the contract on the Stacks Explorer
2. Fund the house balance with sufficient STX to cover potential payouts
3. Test with small bets on testnet before mainnet usage
4. Monitor house balance and game statistics regularly

## Security Notes

### Randomness
- Uses Stacks VRF (Verifiable Random Function) via `get-block-info? vrf-seed`
- Combines VRF seed with player principal and roll nonce for additional entropy
- Randomness is deterministic per block but unpredictable in advance

### Known Considerations

1. **Block-Based Randomness**: The VRF seed is based on the previous block, which means the randomness is determined when the transaction is mined. Players cannot predict the outcome before submitting the transaction.

2. **House Balance**: The contract owner must maintain sufficient house balance to cover potential payouts. Monitor the balance regularly using `get-house-balance`.

3. **Single Active Game**: Players can only have one active game at a time. They must cash out or lose before starting a new game.

4. **No Automated Refunds**: If a game becomes stuck (unlikely), the player's funds remain in the contract until they can complete or abandon the game.

5. **Owner Privileges**: The contract owner can withdraw from the house balance, which is necessary for maintenance but requires trust in the operator.

### Best Practices

- **For Players**:
  - Start with minimum bets to understand the game mechanics
  - Be aware that each roll has a 50% chance of ending your game
  - Understand that higher streaks mean exponentially lower probability
  - Only bet what you can afford to lose

- **For Operators**:
  - Maintain house balance at least 10x the maximum bet to ensure liquidity
  - Monitor game statistics and house balance regularly
  - Consider implementing withdrawal limits or timelock mechanisms for added security
  - Audit the contract before mainnet deployment

### Audit Status

This contract has not been formally audited. Use at your own risk. Consider obtaining a professional security audit before deploying to mainnet with significant funds.

## Contract Architecture

### Data Structures

**games map**: Tracks active games per player
```clarity
{
  bet-amount: uint,
  current-streak: uint,
  current-multiplier: uint,
  is-active: bool,
  total-rolled: uint
}
```

**player-stats map**: Cumulative player statistics
```clarity
{
  total-wagered: uint,
  total-won: uint,
  games-played: uint,
  best-streak: uint
}
```

**game-history map**: Last completed game per player
```clarity
{
  bet-amount: uint,
  final-streak: uint,
  final-multiplier: uint,
  payout: uint,
  won: bool
}
```

### State Variables

- `house-balance`: Total STX held by the contract
- `total-games-played`: Count of all completed games
- `total-volume`: Cumulative amount wagered

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-game-not-found | No active game found for player |
| u102 | err-game-already-exists | Player already has an active game |
| u103 | err-insufficient-balance | Insufficient house or player balance |
| u104 | err-invalid-bet | Bet amount outside allowed range |
| u105 | err-game-over | Game is not active |
| u106 | err-min-bet-too-low | Bet below minimum threshold |

## License

This project is provided as-is for educational and entertainment purposes. Review the license file for specific terms and conditions.

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Test thoroughly with Clarinet
4. Submit a pull request with a clear description

## Support

For issues, questions, or suggestions:
- Open an issue on GitHub
- Review the Clarity documentation: https://docs.stacks.co/clarity
- Join the Stacks community: https://discord.gg/stacks

## Disclaimer

This is a gambling application. Gambling involves risk and may not be legal in all jurisdictions. Users are responsible for complying with local laws and regulations. The developers assume no liability for losses incurred while using this application.
