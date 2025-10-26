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

## Matchmaking Functions

### joinMatchmakingQueue

**Purpose**: Adds the authenticated user to the matchmaking queue to find an opponent.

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
  status: "searching" | "already_in_queue" | "already_in_game";
  queuePosition?: number;
  queueSize?: number;
  estimatedWaitSeconds?: number;
  listenPath?: string;  // Path to listen for match results
  gameId?: string;      // If already in game
  message?: string;
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_database/firebase_database.dart';

class MatchmakingService {
  final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
  final database = FirebaseDatabase.instance;

  Future<void> joinQueue() async {
    try {
      final callable = functions.httpsCallable('joinMatchmakingQueue');
      final result = await callable.call();

      if (result.data['success']) {
        final status = result.data['status'];

        if (status == 'searching') {
          print('Searching for match...');
          print('Queue position: ${result.data['queuePosition']}/${result.data['queueSize']}');
          print('Estimated wait: ${result.data['estimatedWaitSeconds']} seconds');

          // Listen for match results
          final listenPath = result.data['listenPath'];
          listenForMatch(listenPath);
        } else if (status == 'already_in_game') {
          print('Already in game: ${result.data['gameId']}');
          // Navigate to game screen
        } else if (status == 'already_in_queue') {
          print('Already in queue');
          // Continue listening for match
        }
      }
    } on FirebaseFunctionsException catch (e) {
      print('Error: ${e.code} - ${e.message}');
    }
  }

  void listenForMatch(String listenPath) {
    final ref = database.ref(listenPath);

    ref.onValue.listen((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;

      if (data != null && data['status'] == 'matched') {
        print('Match found!');
        print('Game ID: ${data['gameId']}');
        print('Opponent: ${data['opponentUsername']}');
        print('Your symbol: ${data['symbol']}');

        // Navigate to game screen
        // Navigator.push(context, MaterialPageRoute(
        //   builder: (context) => GameScreen(gameId: data['gameId'])
        // ));
      }
    });
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated
- `internal`: Internal server error

---

### leaveMatchmakingQueue

**Purpose**: Removes the authenticated user from the matchmaking queue.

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
  status: "left";
  message: string;
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';

Future<void> leaveQueue() async {
  try {
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('leaveMatchmakingQueue');

    final result = await callable.call();

    if (result.data['success']) {
      print('Left queue: ${result.data['message']}');
    }
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated
- `internal`: Internal server error

---

### getQueueStats

**Purpose**: Retrieves current matchmaking queue statistics (for debugging/monitoring).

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
  stats: {
    queueSize: number;
    averageRating: number;
    averageWaitTimeMs: number;
    averageWaitTimeSeconds: number;
  };
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';

Future<void> getQueueStatistics() async {
  try {
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('getQueueStats');

    final result = await callable.call();

    if (result.data['success']) {
      final stats = result.data['stats'];
      print('Queue size: ${stats['queueSize']}');
      print('Average rating: ${stats['averageRating']}');
      print('Average wait time: ${stats['averageWaitTimeSeconds']} seconds');
    }
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated
- `internal`: Internal server error

---

## Game Functions

**Important**: When a game is finalized (player wins, draw, or forfeit), all updates happen atomically within a Firestore transaction:
- Player statistics (wins, losses, draws, rating) are updated
- Rating changes are calculated and stored in the game document (`playerXRatingChange`, `playerORatingChange`)
- Game is saved to Firestore history
- Both players' `currentGameId` is cleared

This ensures data consistency and prevents race conditions.

### makeMove

**Purpose**: Makes a move in an active game. When the game finishes, rating changes are automatically calculated and saved.

**Region**: asia-south2

**Authentication**: Required

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| gameId | string | Yes | ID of the game to make a move in |
| position | number | Yes | Board position (0-8) where to place the symbol |

**Output Response**:
```typescript
{
  success: boolean;
  game: {
    id: string;
    playerX: string;
    playerO: string;
    boardState: string[];  // Array of 9 cells: ["", "X", "O", ...]
    currentTurn: "X" | "O";
    status: "IN_PROGRESS" | "FINISHED";
    winner?: string;       // userId of winner (if game finished)
    createdAt: number;     // timestamp
    updatedAt: number;     // timestamp
  };
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_database/firebase_database.dart';

class GameService {
  final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
  final database = FirebaseDatabase.instance;

  // Listen to game state in real-time
  void listenToGame(String gameId, Function(Map<dynamic, dynamic>) onUpdate) {
    final ref = database.ref('active_games/$gameId');

    ref.onValue.listen((event) {
      final game = event.snapshot.value as Map<dynamic, dynamic>?;
      if (game != null) {
        onUpdate(game);
      }
    });
  }

  // Make a move
  Future<bool> makeMove(String gameId, int position) async {
    try {
      final callable = functions.httpsCallable('makeMove');

      final result = await callable.call({
        'gameId': gameId,
        'position': position,
      });

      if (result.data['success']) {
        final game = result.data['game'];
        print('Move made successfully');
        print('Status: ${game['status']}');

        if (game['status'] == 'FINISHED') {
          if (game['winner'] != null) {
            print('Winner: ${game['winner']}');
          } else {
            print('Game ended in a draw');
          }
        }

        return true;
      }

      return false;
    } on FirebaseFunctionsException catch (e) {
      print('Error: ${e.code} - ${e.message}');

      if (e.code == 'failed-precondition') {
        // Not your turn, position occupied, etc.
        print('Invalid move: ${e.message}');
      }

      return false;
    }
  }
}

// Example UI Widget
class TicTacToeBoard extends StatelessWidget {
  final String gameId;
  final Map<dynamic, dynamic> gameState;
  final String currentUserId;

  TicTacToeBoard({
    required this.gameId,
    required this.gameState,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    final boardState = List<String>.from(gameState['boardState']);
    final isMyTurn = (gameState['currentTurn'] == 'X' && gameState['playerX'] == currentUserId) ||
                     (gameState['currentTurn'] == 'O' && gameState['playerO'] == currentUserId);

    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
      ),
      itemCount: 9,
      itemBuilder: (context, index) {
        return GestureDetector(
          onTap: isMyTurn && boardState[index] == ''
              ? () async {
                  final gameService = GameService();
                  await gameService.makeMove(gameId, index);
                }
              : null,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black),
            ),
            child: Center(
              child: Text(
                boardState[index],
                style: TextStyle(fontSize: 48),
              ),
            ),
          ),
        );
      },
    );
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated
- `invalid-argument`: Invalid gameId or position
- `failed-precondition`: Invalid move (not your turn, position occupied, game finished, etc.)
- `internal`: Internal server error

---

### getGame

**Purpose**: Retrieves the current state of an active game.

**Region**: asia-south2

**Authentication**: Required

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| gameId | string | Yes | ID of the game to retrieve |

**Output Response**:
```typescript
{
  success: boolean;
  game: {
    id: string;
    playerX: string;
    playerO: string;
    boardState: string[];
    currentTurn: "X" | "O";
    status: "IN_PROGRESS" | "FINISHED";
    winner?: string;
    createdAt: number;
    updatedAt: number;
  };
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';

Future<Map<dynamic, dynamic>?> getGameState(String gameId) async {
  try {
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('getGame');

    final result = await callable.call({'gameId': gameId});

    if (result.data['success']) {
      return result.data['game'];
    }

    return null;
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
    return null;
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated
- `invalid-argument`: Invalid or missing gameId
- `not-found`: Game not found or user not a player in this game
- `internal`: Internal server error

---

### forfeitGame

**Purpose**: Allows a player to forfeit/resign from an active game. Opponent automatically wins.

**Region**: asia-south2

**Authentication**: Required

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| gameId | string | Yes | ID of the game to forfeit |

**Output Response**:
```typescript
{
  success: boolean;
  game: {
    id: string;
    playerX: string;
    playerO: string;
    boardState: string[];
    currentTurn: "X" | "O";
    status: "FINISHED";
    winner: string;
    createdAt: number;
    updatedAt: number;
  };
  message: string;
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';

Future<bool> forfeitGame(String gameId) async {
  try {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Forfeit Game'),
        content: Text('Are you sure you want to forfeit? Your opponent will win.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Forfeit', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return false;

    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('forfeitGame');

    final result = await callable.call({'gameId': gameId});

    if (result.data['success']) {
      print('Game forfeited: ${result.data['message']}');
      return true;
    }

    return false;
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
    return false;
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated
- `invalid-argument`: Invalid or missing gameId
- `failed-precondition`: Game not found, already finished, or user not a player
- `internal`: Internal server error

---

### getUserGameHistory

**Purpose**: Retrieves the authenticated user's game history.

**Region**: asia-south2

**Authentication**: Required

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| limit | number | No | Maximum number of games to retrieve (default: 10, max: 50) |

**Output Response**:
```typescript
{
  success: boolean;
  games: Array<{
    id: string;
    playerX: string;
    playerO: string;
    boardState: string[];
    status: "FINISHED";
    winner?: string;
    playerXRatingChange: number;  // Rating change for player X (+25 win, +5 draw, -15 loss)
    playerORatingChange: number;  // Rating change for player O (+25 win, +5 draw, -15 loss)
    ratingChange: number;         // Rating change for the requesting user
    createdAt: Date;
    updatedAt: Date;
    isWinner: boolean;
    isDraw: boolean;
  }>;
  count: number;
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';

Future<List<Map<String, dynamic>>> getGameHistory({int limit = 10}) async {
  try {
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('getUserGameHistory');

    final result = await callable.call({'limit': limit});

    if (result.data['success']) {
      final games = List<Map<String, dynamic>>.from(result.data['games']);
      print('Loaded ${result.data['count']} games');
      return games;
    }

    return [];
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
    return [];
  }
}

// Example UI Widget
class GameHistoryScreen extends StatefulWidget {
  @override
  _GameHistoryScreenState createState() => _GameHistoryScreenState();
}

class _GameHistoryScreenState extends State<GameHistoryScreen> {
  List<Map<String, dynamic>> games = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    setState(() => isLoading = true);
    final history = await getGameHistory(limit: 20);
    setState(() {
      games = history;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Center(child: CircularProgressIndicator());
    }

    return ListView.builder(
      itemCount: games.length,
      itemBuilder: (context, index) {
        final game = games[index];
        return ListTile(
          title: Text(game['isWinner'] ? 'Victory' : game['isDraw'] ? 'Draw' : 'Defeat'),
          subtitle: Text('Game ID: ${game['id']}'),
          trailing: Icon(
            game['isWinner'] ? Icons.emoji_events : game['isDraw'] ? Icons.handshake : Icons.close,
            color: game['isWinner'] ? Colors.green : game['isDraw'] ? Colors.grey : Colors.red,
          ),
        );
      },
    );
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated
- `internal`: Internal server error

---

### getUserGameStats

**Purpose**: Retrieves game statistics for the authenticated user.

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
  stats: {
    userId: string;
    username: string;
    rating: number;
    wins: number;
    losses: number;
    draws: number;
    totalGames: number;
    winRate: number;  // Percentage (0-100)
    currentGameId?: string;
  };
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';

Future<Map<String, dynamic>?> getGameStats() async {
  try {
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('getUserGameStats');

    final result = await callable.call();

    if (result.data['success']) {
      final stats = result.data['stats'];
      print('Rating: ${stats['rating']}');
      print('Record: ${stats['wins']}W - ${stats['losses']}L - ${stats['draws']}D');
      print('Win Rate: ${stats['winRate']}%');
      return stats;
    }

    return null;
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
    return null;
  }
}

// Example UI Widget
class StatsCard extends StatelessWidget {
  final Map<String, dynamic> stats;

  StatsCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Text('Rating: ${stats['rating']}', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Text('${stats['wins']}', style: TextStyle(fontSize: 20, color: Colors.green)),
                    Text('Wins'),
                  ],
                ),
                Column(
                  children: [
                    Text('${stats['losses']}', style: TextStyle(fontSize: 20, color: Colors.red)),
                    Text('Losses'),
                  ],
                ),
                Column(
                  children: [
                    Text('${stats['draws']}', style: TextStyle(fontSize: 20, color: Colors.grey)),
                    Text('Draws'),
                  ],
                ),
              ],
            ),
            SizedBox(height: 16),
            Text('Win Rate: ${stats['winRate'].toStringAsFixed(1)}%'),
            Text('Total Games: ${stats['totalGames']}'),
          ],
        ),
      ),
    );
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated
- `internal`: Internal server error

---

## Realtime Database Listeners

### Listening to Matchmaking Results

```dart
import 'package:firebase_database/firebase_database.dart';

void listenForMatchResult(String userId) {
  final ref = FirebaseDatabase.instance.ref('matchmaking_results/$userId');

  ref.onValue.listen((event) {
    final data = event.snapshot.value as Map<dynamic, dynamic>?;

    if (data != null) {
      if (data['status'] == 'matched') {
        print('Match found!');
        print('Game ID: ${data['gameId']}');
        print('Opponent: ${data['opponentUsername']}');
        print('Your symbol: ${data['symbol']}');
        // Navigate to game screen
      } else if (data['status'] == 'searching') {
        print('Still searching for opponent...');
      }
    }
  });
}
```

### Listening to Active Game State

```dart
import 'package:firebase_database/firebase_database.dart';

void listenToGameState(String gameId) {
  final ref = FirebaseDatabase.instance.ref('active_games/$gameId');

  ref.onValue.listen((event) {
    final game = event.snapshot.value as Map<dynamic, dynamic>?;

    if (game != null) {
      print('Game updated');
      print('Current turn: ${game['currentTurn']}');
      print('Status: ${game['status']}');
      print('Board: ${game['boardState']}');

      if (game['status'] == 'FINISHED') {
        if (game['winner'] != null) {
          print('Winner: ${game['winner']}');
        } else {
          print('Draw!');
        }
      }

      // Update UI with new game state
    }
  });
}
```

---

## Leaderboard Functions

### getLeaderboard

**Purpose**: Retrieves the leaderboard with users sorted by rating in descending order. Supports pagination for efficient data retrieval.

**Region**: asia-south2

**Authentication**: Required

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| page | number | No | Page number (1-based, default: 1) |
| limit | number | No | Number of entries per page (1-100, default: 20) |

**Output Response**:
```typescript
{
  success: boolean;
  entries: Array<{
    id: string;
    username: string;
    rating: number;
    wins: number;
    losses: number;
    draws: number;
    totalGames: number;
    winPercentage: number;
    rank: number;
    lastUpdated: Date;
  }>;
  pagination: {
    limit: number;
    offset: number;
    total: number;
    currentPage: number;
    totalPages: number;
    hasNextPage: boolean;
    hasPreviousPage: boolean;
  };
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';

Future<void> getLeaderboard({int page = 1, int limit = 20}) async {
  try {
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('getLeaderboard');
    
    final result = await callable.call({
      'page': page,
      'limit': limit,
    });
    
    if (result.data['success']) {
      final entries = result.data['entries'] as List<dynamic>;
      final pagination = result.data['pagination'] as Map<String, dynamic>;
      
      print('Leaderboard entries: ${entries.length}');
      print('Current page: ${pagination['currentPage']}');
      print('Total pages: ${pagination['totalPages']}');
      
      for (var entry in entries) {
        print('${entry['rank']}. ${entry['username']} - Rating: ${entry['rating']}');
      }
    }
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
    if (e.code == 'unauthenticated') {
      // Handle authentication error
    } else if (e.code == 'invalid-argument') {
      // Handle invalid pagination parameters
    }
  } catch (e) {
    print('Unknown error: $e');
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated
- `invalid-argument`: Invalid pagination parameters
- `internal`: Internal server error

---

### getUserRank

**Purpose**: Retrieves the current rank of a specific user in the leaderboard.

**Region**: asia-south2

**Authentication**: Required

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| userId | string | Yes | User ID to get rank for |

**Output Response**:
```typescript
{
  success: boolean;
  userId: string;
  rank: number;
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';

Future<void> getUserRank(String userId) async {
  try {
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('getUserRank');
    
    final result = await callable.call({
      'userId': userId,
    });
    
    if (result.data['success']) {
      final rank = result.data['rank'] as int;
      print('User rank: $rank');
    }
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
    if (e.code == 'not-found') {
      // Handle user not found in leaderboard
    }
  } catch (e) {
    print('Unknown error: $e');
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated
- `invalid-argument`: Missing or invalid userId
- `not-found`: User not found in leaderboard
- `internal`: Internal server error

---

### getUsersAroundRank

**Purpose**: Retrieves users around a specific user's rank for context. Useful for showing nearby players in the leaderboard.

**Region**: asia-south2

**Authentication**: Required

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| userId | string | Yes | User ID to get context for |
| contextSize | number | No | Number of users before and after (0-10, default: 2) |

**Output Response**:
```typescript
{
  success: boolean;
  userId: string;
  contextSize: number;
  entries: Array<{
    id: string;
    username: string;
    rating: number;
    wins: number;
    losses: number;
    draws: number;
    totalGames: number;
    winPercentage: number;
    rank: number;
    lastUpdated: Date;
  }>;
  count: number;
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';

Future<void> getUsersAroundRank(String userId, {int contextSize = 2}) async {
  try {
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('getUsersAroundRank');
    
    final result = await callable.call({
      'userId': userId,
      'contextSize': contextSize,
    });
    
    if (result.data['success']) {
      final entries = result.data['entries'] as List<dynamic>;
      print('Found ${entries.length} users around rank');
      
      for (var entry in entries) {
        print('${entry['rank']}. ${entry['username']} - Rating: ${entry['rating']}');
      }
    }
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
  } catch (e) {
    print('Unknown error: $e');
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated
- `invalid-argument`: Missing or invalid parameters
- `internal`: Internal server error

---

### getTopUsers

**Purpose**: Retrieves the top N users from the leaderboard. Useful for displaying top performers.

**Region**: asia-south2

**Authentication**: Required

**Input Parameters**:
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| topN | number | No | Number of top users to return (1-100, default: 10) |

**Output Response**:
```typescript
{
  success: boolean;
  topN: number;
  entries: Array<{
    id: string;
    username: string;
    rating: number;
    wins: number;
    losses: number;
    draws: number;
    totalGames: number;
    winPercentage: number;
    rank: number;
    lastUpdated: Date;
  }>;
  count: number;
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';

Future<void> getTopUsers({int topN = 10}) async {
  try {
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('getTopUsers');
    
    final result = await callable.call({
      'topN': topN,
    });
    
    if (result.data['success']) {
      final entries = result.data['entries'] as List<dynamic>;
      print('Top ${entries.length} users:');
      
      for (var entry in entries) {
        print('${entry['rank']}. ${entry['username']} - Rating: ${entry['rating']}');
      }
    }
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
  } catch (e) {
    print('Unknown error: $e');
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated
- `invalid-argument`: Invalid topN parameter
- `internal`: Internal server error

---

### getLeaderboardStats

**Purpose**: Retrieves overall statistics about the leaderboard. Includes total users, average rating, highest/lowest ratings.

**Region**: asia-south2

**Authentication**: Required

**Input Parameters**: None

**Output Response**:
```typescript
{
  success: boolean;
  stats: {
    totalUsers: number;
    averageRating: number;
    highestRating: number;
    lowestRating: number;
  };
}
```

**Flutter Usage Example**:
```dart
import 'package:cloud_functions/cloud_functions.dart';

Future<void> getLeaderboardStats() async {
  try {
    final functions = FirebaseFunctions.instanceFor(region: 'asia-south2');
    final callable = functions.httpsCallable('getLeaderboardStats');
    
    final result = await callable.call();
    
    if (result.data['success']) {
      final stats = result.data['stats'] as Map<String, dynamic>;
      print('Total users: ${stats['totalUsers']}');
      print('Average rating: ${stats['averageRating']}');
      print('Highest rating: ${stats['highestRating']}');
      print('Lowest rating: ${stats['lowestRating']}');
    }
  } on FirebaseFunctionsException catch (e) {
    print('Error: ${e.code} - ${e.message}');
  } catch (e) {
    print('Unknown error: $e');
  }
}
```

**Error Codes**:
- `unauthenticated`: User must be authenticated
- `internal`: Internal server error

---

## Notes

1. All callable/HTTP functions are deployed to the `asia-south2` region
2. Scheduled functions (`cleanupStaleQueue`, `cleanupAbandonedGames`) are deployed to the `asia-south1` region (Cloud Scheduler not available in asia-south2)
3. Database trigger functions (`autoMatchPlayers`) are deployed to the `asia-southeast1` region (Realtime Database triggers not available in asia-south2)
4. Authentication is handled via Firebase Authentication with custom tokens
5. User profiles are stored in Firestore under the `users` collection
6. Active games are stored in Realtime Database under `active_games/`
7. Matchmaking queue is stored in Realtime Database under `matchmaking_queue/`
8. Completed games are stored in Firestore under the `games` collection
9. Always handle `FirebaseFunctionsException` for proper error management
10. Use `FirebaseAuth.instance.currentUser` to check authentication state before calling protected endpoints
11. Use Realtime Database listeners for real-time game updates and matchmaking results
12. Matchmaking automatically finds opponents based on rating (within 200 points) and wait time

