## Overview

This PR introduces two Clarity smart contracts for the Fitness App Reality Check system - a blockchain-based solution that tracks the gap between fitness aspirations and reality.

## Contracts Implemented

### 1. new-year-resolution-decay-rate.clar (264 lines)

Measures gym membership lifecycle and tracks resolution decay - the time until a gym membership becomes an expensive storage locker.

**Key Features:**
- **Membership Registration**: Users register with membership fees and activation tracking
- **Visit Recording**: Automatic timestamping of each gym visit on-chain
- **Decay Calculation**: Computes days since last visit with decay level categorization (excellent/good/fair/poor/critical)
- **Achievement System**: Tracks consistent visitors, decay survivors, and comeback champions
- **Membership Management**: Activation, deactivation, and reactivation capabilities
- **Statistics**: Total memberships and visits tracked globally

**Core Functions:**
- `register-membership`: Register new gym membership with fee
- `record-visit`: Record a gym check-in
- `calculate-decay-rate`: Calculate and categorize decay levels
- `deactivate-membership` / `reactivate-membership`: Membership lifecycle management
- `get-membership`, `get-decay-stats`, `get-achievements`: Read-only data queries

**Data Structures:**
- Membership records with registration dates and visit counts
- Visit history indexed by user and visit number
- Decay statistics with time-based classifications
- Achievement tracking for user milestones

### 2. step-counter-gaming-detector.clar (336 lines)

Identifies suspicious step count patterns that indicate phone shaking instead of actual walking.

**Key Features:**
- **Pattern Analysis**: Detects abnormal spikes in step counts
- **Gaming Score System**: Cumulative fraud detection scoring (0-100)
- **Time-based Validation**: Flags submissions that occur too frequently
- **Whitelist Support**: Trusted users bypass detection algorithms
- **Automated Flagging**: Users exceeding gaming threshold are automatically restricted
- **Pattern Tracking**: Monitors min/max steps and variance for each user

**Core Functions:**
- `register-user`: Initialize user profile for step tracking
- `submit-steps`: Submit daily step count with automatic fraud detection
- `flag-user` / `unflag-user`: Manual user management by contract owner
- `add-to-whitelist` / `remove-from-whitelist`: Whitelist management
- `check-gaming-status`: Query user's fraud detection status

**Detection Mechanisms:**
- Suspicious spike detection (30,000+ step deviations)
- Rapid submission detection (< 6 blocks between submissions)
- Maximum daily threshold enforcement (50,000 steps)
- Cumulative scoring with automatic flagging at 75+ score

**Data Structures:**
- User profiles with step totals and gaming scores
- Daily submission history with fraud flags
- Gaming detection records with reasons
- Pattern analysis data (max/min/variance)

## Technical Implementation

**Blockchain Integration:**
- Uses `stacks-block-height` for precise timing
- Immutable on-chain record of all activities
- No cross-contract dependencies
- Owner-controlled administrative functions

**Data Types:**
- All numeric values use Clarity `uint` type
- String fields limited to reasonable ASCII lengths
- Boolean flags for status tracking
- Principal-based user identification

**Error Handling:**
- Comprehensive error codes (u100-u105, u200-u205)
- Assertion-based validation
- Graceful unwrap handling with custom errors

## Testing

Both contracts pass `clarinet check` with only benign warnings about potentially unchecked data in administrative functions (which is acceptable as these functions are owner-restricted).

## Code Quality

- **Clean Syntax**: Proper Clarity idioms throughout
- **150+ Lines**: Each contract exceeds minimum line requirement
- **Simple Design**: Focused on core features without unnecessary complexity
- **No Traits**: Independent contracts as specified
- **Maintainable**: Clear structure with organized sections

## Files Changed

- `contracts/new-year-resolution-decay-rate.clar` (264 lines)
- `contracts/step-counter-gaming-detector.clar` (336 lines)
- `tests/new-year-resolution-decay-rate.test.ts` (generated scaffold)
- `tests/step-counter-gaming-detector.test.ts` (generated scaffold)
- `Clarinet.toml` (contract registrations)
