# Username Display Implementation in Game History

## Overview
This document describes the implementation of displaying usernames instead of user IDs in the game history screen, providing a better user experience.

## Changes Made

### 1. GameHistory Model (`lib/models/game_history_model.dart`)

**Added Fields:**
- `playerXUsername`: Optional string to store Player X's username
- `playerOUsername`: Optional string to store Player O's username

**New Methods:**
- `copyWithUsernames()`: Creates a copy of GameHistory with updated username fields
- `playerXDisplayName`: Getter that returns username if available, otherwise truncated userId
- `playerODisplayName`: Getter that returns username if available, otherwise truncated userId
- `_truncateUserId()`: Static helper method to truncate user IDs for display

**Updated Methods:**
- `fromMap()`: Now parses optional username fields from API response
- `toMap()`: Now includes username fields in serialization

### 2. UserProfileService (`lib/services/user_profile_service.dart`)

**New Methods:**
- `getUserProfileById(String userId)`: Fetches user profile by userId using Cloud Function
- `getUsernameById(String userId)`: Fetches username with caching to avoid repeated API calls
- `clearUsernameCache()`: Clears the username cache

**Caching Mechanism:**
- Added `_usernameCache` Map to store fetched usernames
- Reduces API calls for repeated user lookups
- Provides fallback to truncated userId if fetch fails

### 3. GameHistoryScreen (`lib/screens/game_history_screen.dart`)

**New Method:**
- `_fetchUsernamesForGames()`: Fetches usernames for all unique players in game history
  - Collects all unique user IDs from games
  - Fetches usernames in batch
  - Updates games with fetched usernames
  - Handles errors gracefully with fallback to truncated userId

**Updated Methods:**
- `_loadGameHistory()`: Now calls `_fetchUsernamesForGames()` after loading game data
- `_buildPlayerInfo()`: Updated to accept `playerDisplayName` instead of `playerId`
- Game card rendering: Now uses `game.playerXDisplayName` and `game.playerODisplayName`

## Backend Requirements

### ⚠️ IMPORTANT: New API Endpoint Required

The implementation requires a new Cloud Function endpoint:

**Function Name:** `getUserProfileById`

**Purpose:** Fetch public user profile information by userId

**Region:** asia-south2

**Authentication:** Required (or optional, depending on security requirements)

**Input Parameters:**
```typescript
{
  userId: string  // Firebase Auth UID of the user to fetch
}
```

**Output Response:**
```typescript
{
  success: boolean;
  user?: {
    id: string;
    username: string;
    rating: number;
    // Other public profile fields
  };
  message?: string;
}
```

**Implementation Notes:**
- Should only return public user information (username, rating, stats)
- Should NOT return sensitive information (email, private data)
- Should validate that the userId exists
- Should handle errors gracefully

**Example Backend Implementation (TypeScript):**
```typescript
export const getUserProfileById = onCall(
  { region: 'asia-south2' },
  async (request) => {
    try {
      const { userId } = request.data;

      // Validate input
      if (!userId || typeof userId !== 'string') {
        throw new HttpsError('invalid-argument', 'Invalid userId provided');
      }

      // Fetch user from Firestore
      const userDoc = await admin.firestore()
        .collection('users')
        .doc(userId)
        .get();

      if (!userDoc.exists) {
        throw new HttpsError('not-found', 'User not found');
      }

      const userData = userDoc.data();

      // Return only public information
      return {
        success: true,
        user: {
          id: userDoc.id,
          username: userData.username,
          rating: userData.rating,
          wins: userData.wins,
          losses: userData.losses,
          draws: userData.draws,
        },
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }
      throw new HttpsError('internal', 'Failed to fetch user profile');
    }
  }
);
```

## Benefits

1. **Better UX**: Users see meaningful usernames instead of cryptic user IDs
2. **Performance**: Caching mechanism reduces redundant API calls
3. **Graceful Fallback**: If username fetch fails, displays truncated userId
4. **Batch Processing**: Fetches all unique usernames in one pass
5. **Maintainability**: Clean separation of concerns with dedicated methods

## Testing Checklist

- [ ] Backend: Implement `getUserProfileById` Cloud Function
- [ ] Backend: Deploy the new function to asia-south2 region
- [ ] Backend: Test the function with valid and invalid user IDs
- [ ] Frontend: Test game history screen with multiple games
- [ ] Frontend: Test caching mechanism (check that repeated loads don't make duplicate API calls)
- [ ] Frontend: Test error handling (what happens if API fails?)
- [ ] Frontend: Test with empty game history
- [ ] Frontend: Test with games against the same opponent (verify caching works)

## Future Enhancements

1. **Persistent Cache**: Store username cache in local storage for faster subsequent loads
2. **Batch API**: Create a batch endpoint to fetch multiple usernames in one call
3. **Real-time Updates**: Listen to username changes in Firestore
4. **Avatar Display**: Add user avatars alongside usernames
5. **Profile Navigation**: Make usernames clickable to view opponent profiles

## Migration Notes

- Existing game history data will continue to work
- Usernames will be fetched dynamically on first load
- No database migration required
- Backward compatible with existing API responses

## Error Handling

The implementation handles errors gracefully:
- If `getUserProfileById` API doesn't exist: Falls back to truncated userId
- If API call fails: Falls back to truncated userId
- If username is null: Falls back to truncated userId
- Network errors: Displays error message with retry option

## Performance Considerations

- **Caching**: Reduces API calls for repeated user lookups
- **Batch Processing**: Fetches all unique usernames in one pass
- **Lazy Loading**: Only fetches usernames when game history is loaded
- **Fallback**: Immediate display with userId, then updates with username when available

## Security Considerations

- Backend should only return public user information
- Validate userId format and existence
- Rate limit the `getUserProfileById` endpoint to prevent abuse
- Consider adding authentication requirement if needed

---

**Status:** ✅ Frontend Implementation Complete | ⏳ Backend API Pending

**Next Steps:**
1. Implement `getUserProfileById` Cloud Function in backend
2. Deploy and test the new endpoint
3. Test the complete flow end-to-end
4. Update API documentation with the new endpoint

