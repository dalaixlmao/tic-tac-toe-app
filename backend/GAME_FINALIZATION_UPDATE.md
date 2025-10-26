# Game Finalization with Transaction Support

## Overview
This document describes the implementation of atomic game finalization with rating change tracking using Firestore transactions.

## Changes Made

### 1. Updated Game Model
**File**: `functions/src/models/game.ts`

Added two new fields to track rating changes for both players:
```typescript
playerXRatingChange: z.number().optional()
playerORatingChange: z.number().optional()
```

### 2. Updated GameRepository
**File**: `functions/src/repository/gameRepository.ts`

#### Added `finalizeGameTransaction` Method
A new method that uses Firestore transactions to atomically:
- Save game to history with rating changes
- Update player X statistics (wins, losses, draws, rating)
- Update player O statistics (wins, losses, draws, rating)
- Clear both players' `currentGameId`

**Key Features**:
- All operations happen in a single transaction
- Prevents race conditions
- Ensures data consistency
- Automatic rollback on failure

#### Updated `saveToHistory` Method
Now includes rating change fields when saving games to Firestore history.

### 3. Updated GameService
**File**: `functions/src/services/gameService.ts`

#### Modified `finalizeGame` Method
- Calculates rating changes for both players
- Stores rating changes in the game object
- Calls `finalizeGameTransaction` instead of separate update calls
- All updates now happen atomically

#### Updated `getUserGameHistory` Method
Returns additional fields in game history:
- `playerXRatingChange`: Rating change for player X
- `playerORatingChange`: Rating change for player O
- `ratingChange`: Rating change for the requesting user

### 4. Updated API Documentation
**File**: `API_DOCUMENTATION.md`

- Added transaction information in Game Functions section
- Updated `getUserGameHistory` response to include rating change fields
- Documented rating change values (+25 win, +5 draw, -15 loss)

## Rating Change Rules

| Outcome | Rating Change |
|---------|--------------|
| Win     | +25 points   |
| Draw    | +5 points    |
| Loss    | -15 points   |

## Transaction Flow

When a game finishes (win, draw, or forfeit):

```
1. Calculate rating changes
   ├─ Player X rating change
   └─ Player O rating change

2. Start Firestore Transaction
   ├─ Read player X document
   ├─ Read player O document
   ├─ Calculate new stats for both players
   ├─ Write game to history (with rating changes)
   ├─ Update player X stats
   └─ Update player O stats

3. Commit Transaction (atomic)
   ├─ All writes succeed together
   └─ Or all fail together (rollback)

4. Schedule cleanup (10 seconds later)
   └─ Remove game from Realtime Database
```

## Benefits

### 1. **Data Consistency**
- All related updates happen together
- No partial updates possible
- Database always in valid state

### 2. **Race Condition Prevention**
- Multiple simultaneous game endings handled correctly
- Player stats always accurate
- No lost updates

### 3. **Rating Transparency**
- Players can see exactly how their rating changed
- Game history shows rating impact
- Easier to debug rating issues

### 4. **Audit Trail**
- Every game stores rating changes
- Historical data preserved
- Can reconstruct rating history

## Example Game Finalization Log

```
🏁 Finalizing game game_1234567890_abc123
📊 Rating changes: PlayerX: +25, PlayerO: -15
🔄 Transaction completed for game game_1234567890_abc123
  PlayerX: user_abc - Rating: 1200 → 1225 (+25)
  PlayerO: user_xyz - Rating: 1180 → 1165 (-15)
✅ Game game_1234567890_abc123 finalized with transaction
🧹 Cleaned up game game_1234567890_abc123 from active games
```

## Database Schema

### Firestore `games` Collection
```typescript
{
  id: string;
  playerX: string;
  playerO: string;
  boardState: string[];
  currentTurn: "X" | "O";
  status: "FINISHED";
  winner?: string;
  playerXRatingChange: number;  // NEW FIELD
  playerORatingChange: number;  // NEW FIELD
  createdAt: Timestamp;
  updatedAt: Timestamp;
}
```

### Firestore `users` Collection (Updated Fields)
```typescript
{
  id: string;
  email: string;
  username: string;
  rating: number;        // Updated atomically
  wins: number;          // Updated atomically
  losses: number;        // Updated atomically
  draws: number;         // Updated atomically
  currentGameId?: string; // Cleared atomically
  createdAt: Timestamp;
  updatedAt: Timestamp;
}
```

## Testing Recommendations

### 1. Test Concurrent Game Endings
- Start multiple games simultaneously
- End them at the same time
- Verify all stats are correct

### 2. Test Transaction Rollback
- Simulate database errors
- Verify no partial updates occur
- Ensure game state remains consistent

### 3. Test Rating Calculations
- Verify win: +25 points
- Verify draw: +5 points
- Verify loss: -15 points

### 4. Test Game History
- Verify rating changes are stored
- Verify history query returns rating changes
- Verify user-specific rating change is correct

## Migration Notes

**Existing Games**: Games already in the database won't have `playerXRatingChange` and `playerORatingChange` fields. The code handles this gracefully by defaulting to 0.

**No Breaking Changes**: All changes are backward compatible. Existing game history entries will work correctly.

## Future Enhancements

1. **ELO Rating System**: Replace fixed rating changes with ELO-based calculations
2. **Rating History**: Track rating changes over time in a separate collection
3. **Leaderboard**: Add real-time leaderboard based on ratings
4. **Rating Decay**: Implement rating decay for inactive players
5. **Provisional Ratings**: Special rating calculation for new players

## Conclusion

The implementation ensures that game finalization is atomic, consistent, and transparent. Players can now see exactly how each game affected their rating, and the system prevents any data inconsistencies through the use of Firestore transactions.

