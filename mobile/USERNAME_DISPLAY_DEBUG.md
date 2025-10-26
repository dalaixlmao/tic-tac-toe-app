# Username Display Debug Update

## Issue
The game history screen was displaying user IDs (e.g., `KvU61Jgg...`, `E7r3jlwa...`) instead of actual usernames for players.

## Root Cause Analysis
The `_fetchUsernamesForGames` method in `game_history_screen.dart` was calling `getUsernameById()`, which internally calls the `getUserProfileById` Cloud Function. However, the implementation might have been failing silently or not properly handling the response.

## Changes Made

### 1. Enhanced Debug Logging in `user_profile_service.dart`

#### Updated `getUserProfileById` Method (Lines 261-313)
Added comprehensive debug logging to track:
- When the method is called and with which userId
- Cloud Function call status
- Response data structure
- User data parsing
- Success/failure states
- Exception details

```dart
Future<Map<String, dynamic>> getUserProfileById(String userId) async {
  print('🌐 getUserProfileById called with userId: $userId');
  
  try {
    final callable = _functions.httpsCallable('getUserProfileById');
    print('📞 Calling Cloud Function getUserProfileById...');
    
    final result = await callable.call({'userId': userId});
    print('📥 Cloud Function response received');
    
    final data = Map<String, dynamic>.from(result.data as Map);
    print('📦 Response data: $data');
    
    if (data['success'] == true) {
      final userData = Map<String, dynamic>.from(data['user'] as Map);
      print('👤 User data: $userData');
      
      final user = UserModel.fromJson(userData);
      print('✅ Successfully parsed user: ${user.username}');
      
      return {'success': true, 'user': user};
    }
    
    print('⚠️ Response success=false');
    return {
      'success': false,
      'message': data['message'] ?? 'Failed to load user profile',
    };
  } on FirebaseFunctionsException catch (e) {
    print('❌ FirebaseFunctionsException: ${e.code} - ${e.message}');
    // ... error handling
  } catch (e) {
    print('❌ Unexpected error in getUserProfileById: $e');
    // ... error handling
  }
}
```

#### Updated `getUsernameById` Method (Lines 313-348)
Added debug logging to track:
- Cache hits/misses
- API fetch attempts
- Successful username retrieval
- Fallback scenarios
- Exception handling

```dart
Future<String> getUsernameById(String userId) async {
  print('🔍 getUsernameById called for userId: $userId');
  
  // Check cache first
  if (_usernameCache.containsKey(userId)) {
    print('✅ Found in cache: ${_usernameCache[userId]}');
    return _usernameCache[userId]!;
  }

  print('📡 Fetching from API...');
  
  try {
    final result = await getUserProfileById(userId);
    print('📥 API Response: $result');

    if (result['success'] == true && result['user'] != null) {
      final user = result['user'] as UserModel;
      print('✅ Successfully got username: ${user.username}');
      _usernameCache[userId] = user.username;
      return user.username;
    }

    print('⚠️ API returned success=false or null user');
    final fallback = userId.length > 8 ? '${userId.substring(0, 8)}...' : userId;
    print('📝 Using fallback: $fallback');
    return fallback;
  } catch (e) {
    print('❌ Exception in getUsernameById: $e');
    final fallback = userId.length > 8 ? '${userId.substring(0, 8)}...' : userId;
    return fallback;
  }
}
```

### 2. Enhanced Debug Logging in `game_history_screen.dart`

#### Updated `_fetchUsernamesForGames` Method (Lines 84-125)
Added debug logging to track:
- Number of unique user IDs found
- Each username fetch attempt
- Successful username retrieval
- Fetch failures
- Username map contents
- Final display names for each game

```dart
Future<List<GameHistory>> _fetchUsernamesForGames(
  List<GameHistory> games,
) async {
  // Collect all unique user IDs
  final Set<String> userIds = {};
  for (final game in games) {
    userIds.add(game.playerX);
    userIds.add(game.playerO);
  }

  print('🔍 DEBUG: Found ${userIds.length} unique user IDs to fetch');

  // Fetch usernames for all unique user IDs
  final Map<String, String> usernameMap = {};
  for (final userId in userIds) {
    try {
      print('🔍 DEBUG: Fetching username for userId: $userId');
      final username = await _userProfileService.getUsernameById(userId);
      print('✅ DEBUG: Got username "$username" for userId: $userId');
      usernameMap[userId] = username;
    } catch (e) {
      print('❌ DEBUG: Failed to fetch username for $userId: $e');
      usernameMap[userId] = userId.length > 8
          ? '${userId.substring(0, 8)}...'
          : userId;
    }
  }

  print('🔍 DEBUG: Username map: $usernameMap');

  // Update games with fetched usernames
  return games.map((game) {
    final updatedGame = game.copyWithUsernames(
      playerXUsername: usernameMap[game.playerX],
      playerOUsername: usernameMap[game.playerO],
    );
    print('🔍 DEBUG: Game ${game.id} - PlayerX: ${updatedGame.playerXDisplayName}, PlayerO: ${updatedGame.playerODisplayName}');
    return updatedGame;
  }).toList();
}
```

## Debug Log Indicators

When running the app, look for these log patterns:

### Successful Username Fetch
```
🔍 DEBUG: Found 2 unique user IDs to fetch
🔍 DEBUG: Fetching username for userId: abc123...
🔍 getUsernameById called for userId: abc123...
📡 Fetching from API...
🌐 getUserProfileById called with userId: abc123...
📞 Calling Cloud Function getUserProfileById...
📥 Cloud Function response received
📦 Response data: {success: true, user: {...}}
👤 User data: {id: abc123..., username: JohnDoe, ...}
✅ Successfully parsed user: JohnDoe
📥 API Response: {success: true, user: Instance of 'UserModel'}
✅ Successfully got username: JohnDoe
✅ DEBUG: Got username "JohnDoe" for userId: abc123...
🔍 DEBUG: Username map: {abc123...: JohnDoe, ...}
🔍 DEBUG: Game game_123 - PlayerX: JohnDoe, PlayerO: JaneSmith
```

### Failed Username Fetch (Fallback to User ID)
```
🔍 DEBUG: Fetching username for userId: xyz789...
🔍 getUsernameById called for userId: xyz789...
📡 Fetching from API...
🌐 getUserProfileById called with userId: xyz789...
📞 Calling Cloud Function getUserProfileById...
❌ FirebaseFunctionsException: not-found - User profile not found
❌ Exception in getUsernameById: {success: false, message: User profile not found}
📝 Using fallback: xyz789...
❌ DEBUG: Failed to fetch username for xyz789...: ...
```

## Testing Steps

1. **Run the app** with debug console visible
2. **Navigate to Game History screen**
3. **Check debug logs** for the patterns above
4. **Verify the output**:
   - If usernames appear: The API is working correctly
   - If user IDs appear: Check the error logs for the failure reason

## Possible Issues and Solutions

### Issue 1: Cloud Function Not Deployed
**Symptom**: `FirebaseFunctionsException: not-found`
**Solution**: Deploy the `getUserProfileById` Cloud Function
```bash
cd backend/functions
firebase deploy --only functions:getUserProfileById
```

### Issue 2: Authentication Error
**Symptom**: `FirebaseFunctionsException: unauthenticated`
**Solution**: Ensure user is logged in before accessing game history

### Issue 3: User Profile Not Found
**Symptom**: `not-found` error for specific user IDs
**Solution**: The user profile might not exist in Firestore. Check if the user completed registration properly.

### Issue 4: Network Error
**Symptom**: Connection timeout or network errors
**Solution**: Check internet connectivity and Firebase configuration

### Issue 5: Region Mismatch
**Symptom**: Function not found or timeout
**Solution**: Verify both frontend and backend are using `asia-south2` region

## Backend Verification

Ensure the backend has the `getUserProfileById` Cloud Function:

**File**: `backend/functions/src/controllers/authController.ts`
```typescript
export const getUserProfileById = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    try {
      const { userId } = request.data;

      if (!userId || typeof userId !== "string") {
        throw new HttpsError("invalid-argument", "Valid userId is required");
      }

      const authService = new AuthService();
      const user = await authService.getUserProfile(userId);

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

## Next Steps

1. Run the app and check the debug logs
2. Share the debug logs to identify the exact failure point
3. Based on the logs, we can:
   - Fix backend issues (if Cloud Function is failing)
   - Fix frontend issues (if data parsing is failing)
   - Fix data issues (if user profiles are missing)

## Files Modified

1. `lib/services/user_profile_service.dart`
   - Enhanced `getUserProfileById` with debug logging (Lines 261-313)
   - Enhanced `getUsernameById` with debug logging (Lines 313-348)

2. `lib/screens/game_history_screen.dart`
   - Enhanced `_fetchUsernamesForGames` with debug logging (Lines 84-125)

## Expected Behavior

After these changes:
1. The game history screen should display actual usernames instead of user IDs
2. Comprehensive debug logs will help identify any issues
3. Fallback to truncated user IDs if username fetch fails
4. Username caching prevents repeated API calls for the same user

## Performance Considerations

- **Caching**: Usernames are cached in memory to avoid repeated API calls
- **Batch Fetching**: All unique user IDs are collected first, then fetched
- **Error Handling**: Failures fall back to truncated user IDs gracefully
- **Async Operations**: Username fetching doesn't block the UI

