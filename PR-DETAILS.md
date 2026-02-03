## Overview

This PR introduces two smart contracts that track and analyze streaming behavior patterns, helping users understand their decision paralysis and content consumption habits.

## Changes

### New Contracts

#### 1. **add-to-watchlist-abandonment-rate.clar** (366 lines)

A comprehensive smart contract that monitors watchlist additions and tracks whether items are actually watched.

**Key Features:**
- Track individual watchlist items with metadata (title, platform, genre, priority)
- Calculate user-specific abandonment rates
- Monitor platform-specific statistics
- Track genre preferences and abandonment patterns
- Global statistics aggregation

**Public Functions:**
- `add-to-watchlist` - Add content to user's watchlist
- `mark-as-watched` - Mark a watchlist item as completed
- `remove-from-watchlist` - Remove unwatched items

**Read-Only Functions:**
- `get-watchlist-item` - Retrieve item details
- `get-user-stats` - View user statistics
- `get-user-abandonment-rate` - Calculate abandonment percentage
- `get-platform-stats` - Platform-specific metrics
- `get-genre-stats` - Genre preference analysis
- `get-global-stats` - System-wide statistics

#### 2. **same-comfort-show-rewatch-loop-detector.clar** (485 lines)

Monitors viewing sessions to identify patterns of rewatching the same content instead of exploring new shows.

**Key Features:**
- Record viewing sessions with duration tracking
- Detect rewatch loops (3+ rewatches)
- Calculate diversity scores for content exploration
- Track comfort show patterns (5+ watches)
- Monthly viewing pattern analysis
- Global content popularity metrics

**Public Functions:**
- `record-viewing-session` - Log a viewing session
- `acknowledge-comfort-show` - Mark content as intentional comfort viewing
- `reset-loop-detection` - Reset loop tracking for specific content

**Read-Only Functions:**
- `get-viewing-session` - Retrieve session details
- `get-content-history` - View watch history for content
- `get-user-viewing-stats` - User's viewing statistics
- `get-diversity-score` - Content diversity metric
- `get-loop-status` - Check if content is in a loop
- `get-comfort-shows-count` - Count of comfort shows
- `get-content-global-stats` - Popular content metrics
- `get-monthly-pattern` - Monthly viewing trends
- `get-global-viewing-stats` - System-wide statistics
- `is-in-loop-phase` - Check if user is in rewatch loop phase

## Technical Implementation

### Data Structures

Both contracts use sophisticated data mapping structures:
- User-specific tracking with principal-based keys
- Content-indexed statistics
- Time-based metrics using block heights
- Aggregated global statistics

### Calculations

- **Abandonment Rate**: `100 - (watched / total * 100)`
- **Diversity Score**: `(unique_content / total_sessions * 100)`
- **New Content Ratio**: `(unique_count / total * 100)`

### Error Handling

Comprehensive error constants for:
- Input validation
- Authorization checks
- Data consistency
- State management

## Testing

Run `clarinet check` to verify contract syntax - all checks pass with standard warnings for untrusted input (expected for user data).

## Benefits

- **Self-awareness**: Users gain insights into viewing habits
- **Behavioral tracking**: Quantifiable metrics for decision paralysis
- **Data ownership**: All data stored on-chain under user control
- **Privacy-focused**: No centralized data collection
- **Cross-platform**: Works across all streaming services

## Future Enhancements

- Integration with streaming platform APIs
- Automated recommendations based on patterns
- Social features for comparing viewing habits
- Gamification to encourage content diversity
- Predictive analytics for watchlist completion

## Configuration Updates

- Updated `Clarinet.toml` with both contract configurations
- Test files scaffolded for both contracts
- Package.json and project structure maintained
