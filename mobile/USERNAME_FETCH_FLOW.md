# Username Fetch Flow Diagram

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         GAME HISTORY SCREEN                                 │
│                                                                             │
│  User opens Game History Screen                                            │
│         │                                                                   │
│         ▼                                                                   │
│  ┌──────────────────────────────────────────────────────────────┐          │
│  │  _loadGameHistory()                                          │          │
│  │  1. Fetch user profile (for rating)                         │          │
│  │  2. Fetch game history (getUserGameHistory API)             │          │
│  │  3. Parse games into GameHistory objects                    │          │
│  │  4. Call _fetchUsernamesForGames()                          │          │
│  └──────────────────────────────────────────────────────────────┘          │
│         │                                                                   │
│         ▼                                                                   │
│  ┌──────────────────────────────────────────────────────────────┐          │
│  │  _fetchUsernamesForGames()                                   │          │
│  │  1. Collect all unique user IDs from games                  │          │
│  │  2. For each unique userId:                                 │          │
│  │     - Call getUsernameById() from UserProfileService        │          │
│  │  3. Build username map (userId -> username)                 │          │
│  │  4. Update GameHistory objects with usernames               │          │
│  └──────────────────────────────────────────────────────────────┘          │
│         │                                                                   │
│         ▼                                                                   │
│  ┌──────────────────────────────────────────────────────────────┐          │
│  │  Display games with usernames                                │          │
│  │  - Show "john_doe" instead of "abc123..."                   │          │
│  │  - Fallback to truncated userId if fetch fails             │          │
│  └──────────────────────────────────────────────────────────────┘          │
└─────────────────────────────────────────────────────────────────────────────┘
```

## Detailed Flow with Caching

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                      USER PROFILE SERVICE                                   │
│                                                                             │
│  getUsernameById(userId)                                                    │
│         │                                                                   │
│         ▼                                                                   │
│  ┌──────────────────────────────────────────────────────────────┐          │
│  │  Check _usernameCache                                        │          │
│  │  Is userId in cache?                                         │          │
│  └──────────────────────────────────────────────────────────────┘          │
│         │                                                                   │
│    ┌────┴────┐                                                             │
│    │         │                                                             │
│   YES       NO                                                             │
│    │         │                                                             │
│    │         ▼                                                             │
│    │    ┌──────────────────────────────────────────────────────┐          │
│    │    │  Call getUserProfileById(userId)                     │          │
│    │    │  - Makes API call to Cloud Function                 │          │
│    │    │  - Fetches user profile from Firestore             │          │
│    │    └──────────────────────────────────────────────────────┘          │
│    │         │                                                             │
│    │         ▼                                                             │
│    │    ┌──────────────────────────────────────────────────────┐          │
│    │    │  Success?                                            │          │
│    │    └──────────────────────────────────────────────────────┘          │
│    │         │                                                             │
│    │    ┌────┴────┐                                                        │
│    │    │         │                                                        │
│    │   YES       NO                                                        │
│    │    │         │                                                        │
│    │    ▼         ▼                                                        │
│    │  ┌─────┐  ┌──────────────────────┐                                   │
│    │  │Cache│  │Return truncated userId│                                   │
│    │  │user │  │(fallback)            │                                   │
│    │  │name │  └──────────────────────┘                                   │
│    │  └─────┘                                                              │
│    │    │                                                                  │
│    └────┴──────────────────────────────────────────────────────────────┐  │
│         │                                                                │  │
│         ▼                                                                │  │
│  ┌──────────────────────────────────────────────────────────────┐      │  │
│  │  Return username                                             │      │  │
│  └──────────────────────────────────────────────────────────────┘      │  │
└─────────────────────────────────────────────────────────────────────────────┘
```

## API Call Flow

```
┌─────────────┐         ┌─────────────────┐         ┌──────────────────┐
│   Flutter   │         │  Cloud Function │         │    Firestore     │
│     App     │         │ getUserProfileById│        │   users/{id}     │
└──────┬──────┘         └────────┬────────┘         └────────┬─────────┘
       │                         │                           │
       │  Call getUserProfileById│                           │
       │  { userId: "abc123" }   │                           │
       ├────────────────────────>│                           │
       │                         │                           │
       │                         │  Query user document      │
       │                         ├──────────────────────────>│
       │                         │                           │
       │                         │  Return user data         │
       │                         │<──────────────────────────┤
       │                         │                           │
       │                         │  Filter public fields     │
       │                         │  (username, rating, etc.) │
       │                         │                           │
       │  Return response        │                           │
       │  { success: true,       │                           │
       │    user: {...} }        │                           │
       │<────────────────────────┤                           │
       │                         │                           │
       │  Cache username locally │                           │
       │                         │                           │
       ▼                         ▼                           ▼
```

## Data Flow Example

### Input: Game History API Response
```json
{
  "success": true,
  "games": [
    {
      "id": "game_001",
      "playerX": "user_abc123",
      "playerO": "user_xyz789",
      "boardState": ["X", "O", "X", "", "", "", "", "", ""],
      "status": "FINISHED",
      "winner": "user_abc123",
      "isWinner": true,
      "isDraw": false
    }
  ]
}
```

### Processing: Fetch Usernames
```
1. Extract unique user IDs: ["user_abc123", "user_xyz789"]

2. For each user ID:
   - Check cache
   - If not cached, call getUserProfileById API
   - Store username in cache

3. Build username map:
   {
     "user_abc123": "john_doe",
     "user_xyz789": "jane_smith"
   }
```

### Output: Enhanced GameHistory Objects
```dart
GameHistory(
  id: "game_001",
  playerX: "user_abc123",
  playerO: "user_xyz789",
  playerXUsername: "john_doe",      // ✅ Added
  playerOUsername: "jane_smith",    // ✅ Added
  boardState: ["X", "O", "X", "", "", "", "", "", ""],
  status: "FINISHED",
  winner: "user_abc123",
  isWinner: true,
  isDraw: false,
)
```

### Display: UI Rendering
```
┌─────────────────────────────────────────┐
│  🏆 Victory                             │
│  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  │
│  Player X: john_doe        ✅           │
│       vs                                │
│  Player O: jane_smith      ✅           │
│  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  │
│  Rating: +20                            │
│  Game ID: game_001                      │
└─────────────────────────────────────────┘
```

## Performance Optimization

### Without Caching (Inefficient)
```
Game 1: user_abc123 vs user_xyz789
  → Fetch user_abc123 (API call 1)
  → Fetch user_xyz789 (API call 2)

Game 2: user_abc123 vs user_def456
  → Fetch user_abc123 (API call 3) ❌ Duplicate!
  → Fetch user_def456 (API call 4)

Game 3: user_xyz789 vs user_def456
  → Fetch user_xyz789 (API call 5) ❌ Duplicate!
  → Fetch user_def456 (API call 6) ❌ Duplicate!

Total API calls: 6 (3 duplicates!)
```

### With Caching (Efficient) ✅
```
Game 1: user_abc123 vs user_xyz789
  → Fetch user_abc123 (API call 1) → Cache
  → Fetch user_xyz789 (API call 2) → Cache

Game 2: user_abc123 vs user_def456
  → user_abc123 (from cache) ✅
  → Fetch user_def456 (API call 3) → Cache

Game 3: user_xyz789 vs user_def456
  → user_xyz789 (from cache) ✅
  → user_def456 (from cache) ✅

Total API calls: 3 (0 duplicates!)
Efficiency: 50% reduction in API calls
```

## Error Handling Flow

```
getUsernameById(userId)
       │
       ▼
┌──────────────────┐
│  Try to fetch    │
│  from API        │
└────────┬─────────┘
         │
    ┌────┴────┐
    │         │
  Success   Error
    │         │
    ▼         ▼
┌─────────┐ ┌──────────────────────┐
│ Return  │ │ Return truncated     │
│username │ │ userId as fallback   │
└─────────┘ │ (e.g., "abc123...")  │
            └──────────────────────┘
                     │
                     ▼
            ┌──────────────────────┐
            │ User sees partial ID │
            │ instead of username  │
            │ (graceful degradation)│
            └──────────────────────┘
```

## State Management

```
┌─────────────────────────────────────────────────────────────┐
│  GameHistoryScreen State                                    │
│                                                             │
│  _games: List<GameHistory>                                  │
│  _isLoading: bool                                           │
│  _errorMessage: String?                                     │
│  _currentRating: int                                        │
│                                                             │
│  State Updates:                                             │
│  1. initState() → _loadGameHistory()                        │
│  2. Loading → _isLoading = true                            │
│  3. Fetch games → Parse to GameHistory objects             │
│  4. Fetch usernames → Update GameHistory with usernames    │
│  5. Success → _isLoading = false, _games = updatedGames    │
│  6. Error → _isLoading = false, _errorMessage = error      │
│                                                             │
│  UI rebuilds automatically when setState() is called       │
└─────────────────────────────────────────────────────────────┘
```

## Summary

### Key Benefits
1. **Better UX**: Users see meaningful names instead of IDs
2. **Performance**: Caching reduces redundant API calls
3. **Resilience**: Graceful fallback if username fetch fails
4. **Efficiency**: Batch processing of unique user IDs
5. **Maintainability**: Clean separation of concerns

### Implementation Status
- ✅ Frontend: Complete
- ⏳ Backend: Requires `getUserProfileById` Cloud Function
- ✅ Error Handling: Complete
- ✅ Caching: Complete
- ✅ Documentation: Complete

### Next Steps
1. Implement backend API endpoint
2. Deploy to asia-south2 region
3. Test end-to-end flow
4. Monitor performance and caching effectiveness

