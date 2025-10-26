# Username Display Fix for Game History

## Problem
The game history screen was displaying user IDs instead of usernames because the backend was missing the `getUserProfileById` Cloud Function that allows fetching public user information by userId.

## Solution

### 1. Backend Changes

**File**: `/backend/functions/src/controllers/authController.ts`

Added a new Cloud Function `getUserProfileById` that:
- Requires authentication
- Accepts a `userId` parameter
- Returns public user information (id, username, rating, wins, losses, draws)
- Does not expose sensitive information like email

```typescript
export const getUserProfileById = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Check authentication
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    try {
      const { userId } = request.data;

      if (!userId || typeof userId !== "string") {
        throw new HttpsError("invalid-argument", "Valid userId is required");
      }

      // Call service to get user profile
      const authService = new AuthService();
      const user = await authService.getUserProfile(userId);

      // Return only public information
      return {
        success: true,
        user: {
          id: user.id,
          username: user.username,
          rating: user.rating,
          wins: user.wins,
          losses: user.losses,
          draws: user.draws,
        },
      };
    } catch (error: any) {
      console.error("Error getting user profile by ID:", error);

      if (error.message.includes("not found")) {
        throw new HttpsError("not-found", "User profile not found");
      }

      throw new HttpsError(
        "internal",
        `Failed to get user profile: ${error.message}`
      );
    }
  }
);
```

### 2. Documentation Updates

**File**: `/mobile/API_DOCUMENTATION.md`

Added comprehensive documentation for the new `getUserProfileById` endpoint including:
- Purpose and use case
- Input/output specifications
- Flutter usage examples
- Error handling examples
- Error codes reference

### 3. Frontend Implementation (Already Correct)

The Flutter app was already correctly implemented to fetch and display usernames:

**File**: `/mobile/lib/screens/game_history_screen.dart`
- Lines 84-116: `_fetchUsernamesForGames()` method fetches usernames for all players
- Lines 473-489: Uses `game.playerXDisplayName` and `game.playerODisplayName` to display names

**File**: `/mobile/lib/models/game_history_model.dart`
- Lines 106-128: `copyWithUsernames()` method to update games with fetched usernames
- Lines 131-134: `playerXDisplayName` and `playerODisplayName` getters return username if available, otherwise truncated userId

**File**: `/mobile/lib/services/user_profile_service.dart`
- Lines 255-336: `getUserProfileById()` and `getUsernameById()` methods with caching
- Caching mechanism to avoid repeated API calls for the same user

## How It Works

1. **Game History Load**: When the game history screen loads, it fetches the list of games
2. **Username Fetching**: For each game, it extracts unique player IDs (playerX and playerO)
3. **Batch Fetch**: It fetches usernames for all unique user IDs using the new `getUserProfileById` function
4. **Caching**: Usernames are cached in memory to avoid redundant API calls
5. **Display**: Games are updated with fetched usernames and displayed using `playerXDisplayName` and `playerODisplayName`
6. **Fallback**: If username fetch fails, it displays a truncated user ID as fallback

## Deployment Steps

To deploy this fix:

1. **Deploy Backend Functions**:
   ```bash
   cd backend/functions
   npm run deploy
   # or
   firebase deploy --only functions:getUserProfileById
   ```

2. **Test the App**:
   - Open the game history screen
   - Verify that player names are displayed instead of user IDs
   - Check that the caching works (subsequent loads should be faster)

## Error Handling

The implementation includes comprehensive error handling:
- **Network errors**: Gracefully falls back to displaying truncated user IDs
- **Not found errors**: Handles cases where user profiles don't exist
- **Authentication errors**: Ensures user is logged in before fetching profiles
- **Caching**: Prevents repeated failed requests for the same user

## Benefits

1. **Better UX**: Users see meaningful usernames instead of cryptic user IDs
2. **Performance**: Caching reduces API calls and improves load times
3. **Privacy**: Only public information is exposed (no email or sensitive data)
4. **Reliability**: Fallback mechanism ensures the UI always displays something
5. **Scalability**: Batch fetching and caching make it efficient even with many games

## Testing Checklist

- [x] Backend function added and compiles without errors
- [x] API documentation updated
- [ ] Backend deployed to Firebase
- [ ] Game history screen displays usernames
- [ ] Fallback works when username fetch fails
- [ ] Caching reduces redundant API calls
- [ ] No sensitive information is exposed

