# Firebase Cloud Functions API Documentation

This document provides comprehensive documentation for all Firebase Cloud Functions in this project, including input/output specifications and Flutter integration examples.

---

## registerUser

**Purpose**: Creates a new user account in Firebase Authentication and stores the user profile in Firestore.

**Region**: asia-south2

**Authentication**: Not Required (public endpoint)

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| email | string | Yes | User's email address (must be valid email format) |
| password | string | Yes | User's password (minimum 6 characters) |
| username | string | Yes | Unique username (3-20 characters, alphanumeric and underscores only) |
| displayName | string | Yes | User's display name (2-50 characters) |

**Output Response**:
```typescript
{
  success: boolean;
  user: {
    uid: string;
    email: string;
    username: string;
    displayName: string;
    createdAt: Timestamp;
  };
  customToken: string;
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
  required String displayName,
}) async {
  try {
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('registerUser');
    
    final result = await callable.call({
      'email': email,
      'password': password,
      'username': username,
      'displayName': displayName,
    });
    
    if (result.data['success']) {
      final customToken = result.data['customToken'];
      final user = result.data['user'];
      
      // Sign in with custom token
      await FirebaseAuth.instance.signInWithCustomToken(customToken);
      
      print('Registration successful: ${user['username']}');
      print('User ID: ${user['uid']}');
    }
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
    
    // Handle specific error codes
    if (e.code == 'already-exists') {
      // Email or username already in use
      print('Account already exists: ${e.message}');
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
- `already-exists`: Email or username already registered
- `invalid-argument`: Invalid or missing required fields
- `internal`: Internal server error

---

## loginUser

**Purpose**: Authenticates a user and generates a custom token for Firebase Authentication. Note: Password verification happens on the client side with Firebase Auth SDK.

**Region**: asia-south2

**Authentication**: Not Required (public endpoint)

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| email | string | Yes | User's registered email address |
| password | string | Yes | User's password |

**Output Response**:
```typescript
{
  success: boolean;
  user: {
    uid: string;
    email: string;
    username: string;
    displayName: string;
    createdAt: Timestamp;
    gamesPlayed?: number;
    gamesWon?: number;
  };
  customToken: string;
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> loginExistingUser({
  required String email,
  required String password,
}) async {
  try {
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('loginUser');
    
    final result = await callable.call({
      'email': email,
      'password': password,
    });
    
    if (result.data['success']) {
      final customToken = result.data['customToken'];
      final user = result.data['user'];
      
      // Sign in with custom token
      await FirebaseAuth.instance.signInWithCustomToken(customToken);
      
      print('Login successful: ${user['username']}');
      print('Games played: ${user['gamesPlayed'] ?? 0}');
      print('Games won: ${user['gamesWon'] ?? 0}');
    }
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
    
    // Handle specific error codes
    if (e.code == 'not-found') {
      // User doesn't exist
      print('User not found. Please register first.');
    } else if (e.code == 'invalid-argument') {
      // Invalid credentials
      print('Invalid email or password');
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
- `not-found`: User account not found
- `invalid-argument`: Invalid email or password format
- `internal`: Internal server error

---

## getUserProfile

**Purpose**: Retrieves the authenticated user's profile information from Firestore.

**Region**: asia-south2

**Authentication**: Required

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| (none) | - | - | Uses authenticated user's UID from context |

**Output Response**:
```typescript
{
  success: boolean;
  user: {
    uid: string;
    email: string;
    username: string;
    displayName: string;
    createdAt: Timestamp;
    gamesPlayed?: number;
    gamesWon?: number;
    lastLoginAt?: Timestamp;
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
      
      print('Profile loaded: ${user['displayName']}');
      print('Username: ${user['username']}');
      print('Email: ${user['email']}');
      print('Games played: ${user['gamesPlayed'] ?? 0}');
      print('Games won: ${user['gamesWon'] ?? 0}');
      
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
        Text('Display Name: ${userProfile!['displayName']}'),
        Text('Games Played: ${userProfile!['gamesPlayed'] ?? 0}'),
        Text('Games Won: ${userProfile!['gamesWon'] ?? 0}'),
      ],
    );
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated to access profile
- `internal`: Internal server error

---

## deleteUserAccount

**Purpose**: Permanently deletes the authenticated user's account from both Firebase Authentication and Firestore.

**Region**: asia-south2

**Authentication**: Required

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| (none) | - | - | Uses authenticated user's UID from context |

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

Future<bool> deleteCurrentUserAccount() async {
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
    
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('deleteUserAccount');
    
    // No parameters needed - uses authenticated user's context
    final result = await callable.call();
    
    if (result.data['success']) {
      print('Account deleted: ${result.data['message']}');
      
      // Sign out the user
      await FirebaseAuth.instance.signOut();
      
      // Navigate to welcome/login screen
      // Navigator.of(context).pushReplacementNamed('/welcome');
      
      return true;
    }
    
    return false;
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
    
    // Handle specific error codes
    if (e.code == 'unauthenticated') {
      // User not logged in
      print('Please log in to delete account');
    } else if (e.code == 'internal') {
      // Server error
      print('Failed to delete account: ${e.message}');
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

