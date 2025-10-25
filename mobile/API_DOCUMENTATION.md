# Firebase Cloud Functions API Documentation

This document provides comprehensive documentation for all Firebase Cloud Functions in this project, including input/output specifications and Flutter integration examples.

**Important Note**: Firebase Authentication (sign up, sign in, password management) is handled entirely on the client side using Firebase Auth SDK. The backend Cloud Functions only manage user profile data in Firestore.

---

## Authentication Flow

### Client-Side (Flutter):
1. User signs up using `FirebaseAuth.instance.createUserWithEmailAndPassword()`
2. After successful authentication, call `createUserProfile` Cloud Function to create Firestore profile
3. For login, use `FirebaseAuth.instance.signInWithEmailAndPassword()` directly
4. User profile data is fetched using `getUserProfile` Cloud Function

### Backend (Cloud Functions):
- Only manages user profile data in Firestore
- Does NOT handle Firebase Authentication operations
- All functions require authenticated Firebase Auth token (except `createUserProfile`)

---

## createUserProfile

**Purpose**: Creates a user profile in Firestore after successful Firebase Authentication on the client side.

**Region**: asia-south2

**Authentication**: Not Required (but userId must be from authenticated user)

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| userId | string | Yes | Firebase Auth UID of the authenticated user |
| email | string | Yes | User's email address (must be valid email format) |
| username | string | Yes | Unique username (minimum 3 characters, alphanumeric and underscores only) |

**Output Response**:
```typescript
{
  success: boolean;
  message: string;
  user?: {
    id: string;
    email: string;
    username: string;
    rating: number;
    wins: number;
    losses: number;
    draws: number;
    createdAt: Date;
    updatedAt: Date;
  };
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> registerNewUser({
  required String email,
  required String password,
  required String username,
}) async {
  try {
    // Step 1: Create user with Firebase Authentication
    final userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    final userId = userCredential.user!.uid;
    
    // Step 2: Create user profile in Firestore
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('createUserProfile');
    
    final result = await callable.call({
      'userId': userId,
      'email': email,
      'username': username,
    });
    
    if (result.data['success']) {
      final user = result.data['user'];
      print('Profile created successfully: ${user['username']}');
      print('User ID: ${user['id']}');
      print('Initial Rating: ${user['rating']}');
    }
  } on FirebaseAuthException catch (e) {
    // Handle Firebase Auth errors
    if (e.code == 'weak-password') {
      print('The password provided is too weak.');
    } else if (e.code == 'email-already-in-use') {
      print('The account already exists for that email.');
    } else if (e.code == 'invalid-email') {
      print('The email address is not valid.');
    }
  } on FirebaseFunctionsException catch (e) {
    print('Error creating profile: ${e.code} - ${e.message}');
    
    // Handle specific error codes
    if (e.code == 'already-exists') {
      // Username or email already in Firestore
      print('Profile already exists: ${e.message}');
    } else if (e.code == 'invalid-argument') {
      // Invalid input data
      print('Invalid data: ${e.message}');
    } else if (e.code == 'internal') {
      // Server error
      print('Server error: ${e.message}');
    }
  } catch (e) {
    print('Unknown error: $e');
  }
}
```

**Error Codes**:
- `already-exists`: Email or username already registered in Firestore, or user profile already exists
- `invalid-argument`: Invalid or missing required fields
- `internal`: Internal server error

---

## ~~loginUser~~ (DEPRECATED - REMOVED)

**This function has been removed. Use Firebase Auth SDK directly on the client side:**

```dart
import 'package:firebase_auth/firebase_auth.dart';

Future<void> loginUser({
  required String email,
  required String password,
}) async {
  try {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    print('Login successful');
  } on FirebaseAuthException catch (e) {
    if (e.code == 'user-not-found') {
      print('No user found for that email.');
    } else if (e.code == 'wrong-password') {
      print('Wrong password provided.');
    } else if (e.code == 'invalid-email') {
      print('Invalid email address.');
    } else if (e.code == 'user-disabled') {
      print('This user account has been disabled.');
    }
  }
}
```

---

## getUserProfile

**Purpose**: Retrieves the authenticated user's profile information from Firestore.

**Region**: asia-south2

**Authentication**: Required

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| (none) | - | - | Uses authenticated user's UID from Firebase Auth context |

**Output Response**:
```typescript
{
  success: boolean;
  user: {
    id: string;
    email: string;
    username: string;
    rating: number;
    wins: number;
    losses: number;
    draws: number;
    currentGameId?: string;
    createdAt: Date;
    updatedAt: Date;
  };
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<Map<String, dynamic>?> fetchUserProfile() async {
  try {
    // Ensure user is authenticated
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      print('User not authenticated');
      return null;
    }
    
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('getUserProfile');
    
    // No parameters needed - uses authenticated user's context
    final result = await callable.call();
    
    if (result.data['success']) {
      final user = result.data['user'];
      
      print('Profile loaded: ${user['username']}');
      print('Email: ${user['email']}');
      print('Rating: ${user['rating']}');
      print('Wins: ${user['wins']}');
      print('Losses: ${user['losses']}');
      print('Draws: ${user['draws']}');
      
      return user as Map<String, dynamic>;
    }
    
    return null;
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
    
    // Handle specific error codes
    if (e.code == 'unauthenticated') {
      // User not logged in
      print('Please log in to view profile');
      // Navigate to login screen
    } else if (e.code == 'not-found') {
      // Profile doesn't exist in Firestore
      print('Profile not found. Please create a profile first.');
    } else if (e.code == 'internal') {
      // Server error
      print('Failed to load profile: ${e.message}');
    }
    
    return null;
  } catch (e) {
    print('Unknown error: $e');
    return null;
  }
}

// Example usage in a StatefulWidget
class ProfileScreen extends StatefulWidget {
  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? userProfile;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    setState(() => isLoading = true);
    
    final profile = await fetchUserProfile();
    
    setState(() {
      userProfile = profile;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Center(child: CircularProgressIndicator());
    }

    if (userProfile == null) {
      return Center(child: Text('Failed to load profile'));
    }

    return Column(
      children: [
        Text('Username: ${userProfile!['username']}'),
        Text('Email: ${userProfile!['email']}'),
        Text('Rating: ${userProfile!['rating']}'),
        Text('Record: ${userProfile!['wins']}W - ${userProfile!['losses']}L - ${userProfile!['draws']}D'),
      ],
    );
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated to access profile
- `not-found`: User profile not found in Firestore
- `internal`: Internal server error

---

## updateUserProfile

**Purpose**: Updates the authenticated user's profile information in Firestore.

**Region**: asia-south2

**Authentication**: Required

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| username | string | No | New username (minimum 3 characters, alphanumeric and underscores only) |
| email | string | No | New email address (must be valid email format) |

**Output Response**:
```typescript
{
  success: boolean;
  message: string;
  user: {
    id: string;
    email: string;
    username: string;
    rating: number;
    wins: number;
    losses: number;
    draws: number;
    currentGameId?: string;
    createdAt: Date;
    updatedAt: Date;
  };
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<bool> updateProfile({
  String? newUsername,
  String? newEmail,
}) async {
  try {
    // Ensure user is authenticated
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      print('User not authenticated');
      return false;
    }
    
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('updateUserProfile');
    
    // Build update data (only include fields that are being updated)
    final Map<String, dynamic> updateData = {};
    if (newUsername != null) updateData['username'] = newUsername;
    if (newEmail != null) updateData['email'] = newEmail;
    
    if (updateData.isEmpty) {
      print('No updates provided');
      return false;
    }
    
    final result = await callable.call(updateData);
    
    if (result.data['success']) {
      final user = result.data['user'];
      print('Profile updated successfully');
      print('New username: ${user['username']}');
      print('New email: ${user['email']}');
      return true;
    }
    
    return false;
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
    
    // Handle specific error codes
    if (e.code == 'unauthenticated') {
      print('Please log in to update profile');
    } else if (e.code == 'not-found') {
      print('Profile not found');
    } else if (e.code == 'already-exists') {
      print('Username or email already taken: ${e.message}');
    } else if (e.code == 'invalid-argument') {
      print('Invalid data: ${e.message}');
    } else if (e.code == 'internal') {
      print('Failed to update profile: ${e.message}');
    }
    
    return false;
  } catch (e) {
    print('Unknown error: $e');
    return false;
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated to update profile
- `not-found`: User profile not found in Firestore
- `already-exists`: Username or email already taken by another user
- `invalid-argument`: Invalid or missing required fields
- `internal`: Internal server error

---

## deleteUserProfile

**Purpose**: Permanently deletes the authenticated user's profile from Firestore only. Firebase Authentication deletion must be handled on the client side.

**Region**: asia-south2

**Authentication**: Required

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| (none) | - | - | Uses authenticated user's UID from Firebase Auth context |

**Output Response**:
```typescript
{
  success: boolean;
  message: string;
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<bool> deleteCurrentUserAccount(BuildContext context) async {
  try {
    // Ensure user is authenticated
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      print('User not authenticated');
      return false;
    }
    
    // Show confirmation dialog first
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Account'),
        content: Text('Are you sure you want to permanently delete your account? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    
    if (confirmed != true) {
      return false;
    }
    
    // Step 1: Delete profile from Firestore
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('deleteUserProfile');
    
    final result = await callable.call();
    
    if (result.data['success']) {
      print('Profile deleted: ${result.data['message']}');
      
      // Step 2: Delete from Firebase Authentication
      await currentUser.delete();
      
      // Step 3: Navigate to welcome/login screen
      // Navigator.of(context).pushReplacementNamed('/welcome');
      
      return true;
    }
    
    return false;
  } on FirebaseAuthException catch (e) {
    print('Auth Error: ${e.code} - ${e.message}');
    
    // Handle Firebase Auth errors
    if (e.code == 'requires-recent-login') {
      // User needs to re-authenticate before deleting account
      print('Please log in again before deleting your account');
      // Prompt user to re-authenticate
    }
    
    return false;
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
    
    // Handle specific error codes
    if (e.code == 'unauthenticated') {
      print('Please log in to delete account');
    } else if (e.code == 'internal') {
      print('Failed to delete profile: ${e.message}');
    }
    
    return false;
  } catch (e) {
    print('Unknown error: $e');
    return false;
  }
}

// Example usage with confirmation button
class DeleteAccountButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red,
      ),
      onPressed: () async {
        final deleted = await deleteCurrentUserAccount();
        
        if (deleted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Account deleted successfully')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete account')),
          );
        }
      },
      child: Text('Delete Account'),
    );
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated to delete account
- `internal`: Internal server error

---

## Common Setup

### Firebase Functions Configuration

Add this to your Flutter app's `pubspec.yaml`:

```yaml
dependencies:
  firebase_core: ^2.24.0
  firebase_auth: ^4.15.0
  cloud_functions: ^4.5.0
```

### Initialize Firebase Functions

```dart
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_functions/cloud_functions.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp();
  
  // Configure Functions to use asia-south2 region
  FirebaseFunctions.instanceFor(region: 'asia-south2');
  
  runApp(MyApp());
}
```

### Error Handling Best Practices

```dart
Future<T?> callCloudFunction<T>({
  required String functionName,
  Map<String, dynamic>? data,
}) async {
  try {
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable(functionName);
    
    final result = await callable.call(data);
    return result.data as T;
  } on FirebaseFunctionsException catch (e) {
    // Log error for debugging
    print('Cloud Function Error: ${e.code} - ${e.message}');
    
    // Handle common error codes
    switch (e.code) {
      case 'unauthenticated':
        // Redirect to login
        break;
      case 'permission-denied':
        // Show permission error
        break;
      case 'not-found':
        // Show not found error
        break;
      case 'already-exists':
        // Show already exists error
        break;
      case 'invalid-argument':
        // Show validation error
        break;
      case 'internal':
      case 'unknown':
      default:
        // Show generic error
        break;
    }
    
    return null;
  } catch (e) {
    print('Unknown error: $e');
    return null;
  }
}
```

---

## Testing

### Using Firebase Emulator Suite

For local development and testing:

```bash
# Start Firebase emulators
firebase emulators:start

# Configure Flutter app to use emulators
```

```dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';

void setupEmulators() {
  // Use local emulator for development
  FirebaseAuth.instance.useAuthEmulator('localhost', 9099);
  FirebaseFunctions.instanceFor(region: 'asia-south2')
    .useFunctionsEmulator('localhost', 5001);
}
```

---

## Notes

1. All functions are deployed to the `asia-south2` region
2. Authentication is handled via Firebase Authentication with custom tokens
3. User profiles are stored in Firestore under the `users` collection
4. Always handle `FirebaseFunctionsException` for proper error management
5. Use `FirebaseAuth.instance.currentUser` to check authentication state before calling protected endpoints

