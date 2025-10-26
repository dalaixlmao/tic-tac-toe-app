# Backend API Requirement: getUserProfileById

## Quick Reference for Backend Developer

### Function Specification

**Function Name:** `getUserProfileById`

**Region:** `asia-south2`

**Purpose:** Fetch public user profile information by userId to display usernames in game history

---

## Implementation Example (TypeScript)

```typescript
import { onCall, HttpsError } from 'firebase-functions/v2/https';
import * as admin from 'firebase-admin';

export const getUserProfileById = onCall(
  { region: 'asia-south2' },
  async (request) => {
    try {
      // Extract userId from request data
      const { userId } = request.data;

      // Validate input
      if (!userId || typeof userId !== 'string') {
        throw new HttpsError(
          'invalid-argument',
          'Invalid userId provided. userId must be a non-empty string.'
        );
      }

      // Validate userId format (Firebase UID is typically 28 characters)
      if (userId.length < 10 || userId.length > 128) {
        throw new HttpsError(
          'invalid-argument',
          'Invalid userId format.'
        );
      }

      // Fetch user document from Firestore
      const userDoc = await admin
        .firestore()
        .collection('users')
        .doc(userId)
        .get();

      // Check if user exists
      if (!userDoc.exists) {
        throw new HttpsError(
          'not-found',
          `User with ID ${userId} not found.`
        );
      }

      const userData = userDoc.data();

      // Return only PUBLIC information
      // DO NOT include sensitive data like email, password, tokens, etc.
      return {
        success: true,
        user: {
          id: userDoc.id,
          username: userData?.username || 'Unknown',
          rating: userData?.rating || 1000,
          wins: userData?.wins || 0,
          losses: userData?.losses || 0,
          draws: userData?.draws || 0,
          // Add other public fields as needed
        },
      };
    } catch (error) {
      // Re-throw HttpsError as-is
      if (error instanceof HttpsError) {
        throw error;
      }

      // Log unexpected errors for debugging
      console.error('Error in getUserProfileById:', error);

      // Return generic error to client
      throw new HttpsError(
        'internal',
        'Failed to fetch user profile. Please try again later.'
      );
    }
  }
);
```

---

## Alternative: Firestore Security Rules Approach

If you prefer not to create a Cloud Function, you can allow direct Firestore reads with security rules:

```javascript
// firestore.rules
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      // Allow any authenticated user to read public profile fields
      allow get: if request.auth != null;
      
      // Or make it completely public (not recommended)
      // allow get: if true;
      
      // Only owner can write
      allow update, delete: if request.auth.uid == userId;
    }
  }
}
```

Then update the Flutter code to read directly from Firestore:

```dart
// In user_profile_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';

Future<Map<String, dynamic>> getUserProfileById(String userId) async {
  try {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .get();

    if (!doc.exists) {
      return {'success': false, 'message': 'User not found'};
    }

    final userData = doc.data()!;
    final user = UserModel.fromJson({
      ...userData,
      'id': doc.id,
    });

    return {'success': true, 'user': user};
  } catch (e) {
    return {'success': false, 'message': 'Failed to fetch user: $e'};
  }
}
```

---

## Input/Output Specification

### Input
```json
{
  "userId": "abc123xyz456"
}
```

### Success Output
```json
{
  "success": true,
  "user": {
    "id": "abc123xyz456",
    "username": "john_doe",
    "rating": 1250,
    "wins": 15,
    "losses": 8,
    "draws": 2
  }
}
```

### Error Output
```json
{
  "success": false,
  "message": "User not found"
}
```

---

## Error Codes

| Error Code | Description | When to Use |
|------------|-------------|-------------|
| `invalid-argument` | Invalid or missing userId | Input validation fails |
| `not-found` | User doesn't exist | User document not found in Firestore |
| `internal` | Server error | Unexpected errors, database issues |

---

## Security Considerations

### ✅ DO:
- Validate userId format and type
- Return only PUBLIC user information
- Rate limit the endpoint (optional but recommended)
- Log errors for debugging
- Handle all error cases gracefully

### ❌ DON'T:
- Return email addresses
- Return authentication tokens
- Return password hashes
- Return private user data
- Return sensitive metadata

---

## Testing

### Test Cases

1. **Valid User ID**
   ```bash
   # Should return user profile
   curl -X POST https://asia-south2-project.cloudfunctions.net/getUserProfileById \
     -H "Authorization: Bearer YOUR_TOKEN" \
     -H "Content-Type: application/json" \
     -d '{"userId": "valid_user_id"}'
   ```

2. **Invalid User ID**
   ```bash
   # Should return invalid-argument error
   curl -X POST https://asia-south2-project.cloudfunctions.net/getUserProfileById \
     -H "Authorization: Bearer YOUR_TOKEN" \
     -H "Content-Type: application/json" \
     -d '{"userId": ""}'
   ```

3. **Non-existent User**
   ```bash
   # Should return not-found error
   curl -X POST https://asia-south2-project.cloudfunctions.net/getUserProfileById \
     -H "Authorization: Bearer YOUR_TOKEN" \
     -H "Content-Type: application/json" \
     -d '{"userId": "nonexistent_user_id"}'
   ```

---

## Deployment

```bash
# Deploy to asia-south2 region
firebase deploy --only functions:getUserProfileById
```

---

## Performance Optimization (Optional)

### Add Caching with Firebase Realtime Database

```typescript
export const getUserProfileById = onCall(
  { region: 'asia-south2' },
  async (request) => {
    const { userId } = request.data;

    // Check cache first
    const cacheRef = admin.database().ref(`user_cache/${userId}`);
    const cacheSnapshot = await cacheRef.once('value');
    
    if (cacheSnapshot.exists()) {
      const cachedData = cacheSnapshot.val();
      const cacheAge = Date.now() - cachedData.timestamp;
      
      // Return cached data if less than 5 minutes old
      if (cacheAge < 5 * 60 * 1000) {
        return {
          success: true,
          user: cachedData.user,
        };
      }
    }

    // Fetch from Firestore
    const userDoc = await admin.firestore()
      .collection('users')
      .doc(userId)
      .get();

    if (!userDoc.exists) {
      throw new HttpsError('not-found', 'User not found');
    }

    const userData = userDoc.data();
    const publicData = {
      id: userDoc.id,
      username: userData?.username,
      rating: userData?.rating,
      // ... other fields
    };

    // Update cache
    await cacheRef.set({
      user: publicData,
      timestamp: Date.now(),
    });

    return {
      success: true,
      user: publicData,
    };
  }
);
```

---

## Integration with Existing Code

The Flutter app is already configured to call this function. Once deployed, it will automatically work with the existing implementation in:

- `lib/services/user_profile_service.dart`
- `lib/screens/game_history_screen.dart`
- `lib/models/game_history_model.dart`

No additional frontend changes required! 🎉

---

## Questions?

If you have any questions about this implementation, please refer to:
- `USERNAME_DISPLAY_IMPLEMENTATION.md` - Detailed implementation guide
- `API_DOCUMENTATION.md` - Existing API documentation
- `IMPLEMENTATION_SUMMARY.txt` - Quick summary

---

**Priority:** High  
**Estimated Time:** 30-60 minutes  
**Complexity:** Low  
**Status:** ⏳ Pending Implementation

