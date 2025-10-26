# Rating Change Display Update

## Overview
Updated the game history feature to fetch and display actual rating changes from the backend API instead of showing estimated ranges.

## Changes Made

### 1. Updated `GameHistory` Model (`lib/models/game_history_model.dart`)

#### Added Fields
- `playerXRatingChange` (int): Rating change for Player X
- `playerORatingChange` (int): Rating change for Player O  
- `ratingChange` (int): Rating change for the requesting user

#### Updated Methods
- **`fromMap()`**: Now parses the three new rating change fields from API response
- **`toMap()`**: Includes the rating change fields in serialization
- **`copyWithUsernames()`**: Preserves rating change fields when creating copies

### 2. Updated `GameHistoryScreen` (`lib/screens/game_history_screen.dart`)

#### Replaced Method
- **Before**: `_getEstimatedRatingChange()` - Returned estimated ranges like "+15 to +30"
- **After**: `_getRatingChangeText()` - Returns actual rating change like "+25" or "-15"

#### Updated UI
- Rating change display now shows exact values from the backend
- Icon direction (trending up/down/flat) is now based on actual rating change value
- Removed "estimated" language from comments

## API Integration

According to `API_DOCUMENTATION.md`, the `getUserGameHistory` endpoint returns:

```typescript
{
  success: boolean;
  games: Array<{
    // ... other fields
    playerXRatingChange: number;  // Rating change for player X
    playerORatingChange: number;  // Rating change for player O
    ratingChange: number;         // Rating change for requesting user
    // ... other fields
  }>;
}
```

The `ratingChange` field contains the actual rating change for the authenticated user who is viewing their game history.

## Benefits

1. **Accuracy**: Displays exact rating changes instead of estimated ranges
2. **Transparency**: Users can see precisely how each game affected their rating
3. **Consistency**: Rating changes match the backend's ELO calculation algorithm
4. **Better UX**: More informative and trustworthy rating history

## Testing

To verify the changes:

1. Play several games (wins, losses, draws)
2. Navigate to Game History screen
3. Verify that rating changes show exact values (e.g., "+25", "-15", "±0")
4. Confirm that the trending icons match the rating change direction

## Example Output

**Before:**
- Victory: "Rating: +15 to +30"
- Defeat: "Rating: -15 to -30"
- Draw: "Rating: ±0"

**After:**
- Victory: "Rating: +25" (actual value from backend)
- Defeat: "Rating: -15" (actual value from backend)
- Draw: "Rating: ±0" (actual value from backend)

