import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../config/app_config.dart';

/// Service for handling game operations
///
/// Provides methods to make moves, get game state, forfeit, and view history
class GameService {
  // Singleton pattern
  static final GameService _instance = GameService._internal();
  factory GameService() => _instance;
  GameService._internal();

  // Firebase Functions instance configured for the region from environment variables
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(
    region: AppConfig.firebaseFunctionsRegion,
  );

  // Firebase Realtime Database instance
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  /// Makes a move in an active game
  ///
  /// [gameId] - ID of the game to make a move in
  /// [position] - Board position (0-8) where to place the symbol
  ///
  /// Returns a Map with success status and updated game state
  Future<Map<String, dynamic>> makeMove({
    required String gameId,
    required int position,
  }) async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final callable = _functions.httpsCallable('makeMove');

      final result = await callable.call({
        'gameId': gameId,
        'position': position,
      });

      final data = Map<String, dynamic>.from(result.data as Map);

      if (data['success'] == true) {
        final game = Map<String, dynamic>.from(data['game'] as Map);
        return {'success': true, 'game': game};
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to make move',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to make a move';
          break;
        case 'invalid-argument':
          message = 'Invalid move parameters';
          break;
        case 'failed-precondition':
          message = e.message ?? 'Invalid move';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to make move: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  /// Retrieves the current state of an active game
  ///
  /// [gameId] - ID of the game to retrieve
  ///
  /// Returns a Map with success status and game data
  Future<Map<String, dynamic>> getGame(String gameId) async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final callable = _functions.httpsCallable('getGame');

      final result = await callable.call({'gameId': gameId});

      final data = Map<String, dynamic>.from(result.data as Map);

      if (data['success'] == true) {
        final game = Map<String, dynamic>.from(data['game'] as Map);
        return {'success': true, 'game': game};
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to get game',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to view game';
          break;
        case 'invalid-argument':
          message = 'Invalid game ID';
          break;
        case 'not-found':
          message = 'Game not found or you are not a player in this game';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to get game: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  /// Forfeits an active game
  ///
  /// [gameId] - ID of the game to forfeit
  ///
  /// Returns a Map with success status and updated game state
  Future<Map<String, dynamic>> forfeitGame(String gameId) async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final callable = _functions.httpsCallable('forfeitGame');

      final result = await callable.call({'gameId': gameId});

      final data = Map<String, dynamic>.from(result.data as Map);

      if (data['success'] == true) {
        final game = Map<String, dynamic>.from(data['game'] as Map);
        return {
          'success': true,
          'game': game,
          'message': data['message'] ?? 'Game forfeited',
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to forfeit game',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to forfeit game';
          break;
        case 'invalid-argument':
          message = 'Invalid game ID';
          break;
        case 'failed-precondition':
          message = e.message ?? 'Cannot forfeit this game';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to forfeit game: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  /// Retrieves the authenticated user's game history
  ///
  /// [limit] - Maximum number of games to retrieve (default: 10, max: 50)
  ///
  /// Returns a Map with success status and list of games
  Future<Map<String, dynamic>> getUserGameHistory({int limit = 10}) async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final callable = _functions.httpsCallable('getUserGameHistory');

      final result = await callable.call({'limit': limit});

      final data = Map<String, dynamic>.from(result.data as Map);

      if (data['success'] == true) {
        final games = List<Map<String, dynamic>>.from(
          (data['games'] as List).map(
            (game) => Map<String, dynamic>.from(game as Map),
          ),
        );
        return {'success': true, 'games': games, 'count': data['count']};
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to get game history',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to view game history';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to get game history: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  /// Retrieves game statistics for the authenticated user
  ///
  /// Returns a Map with success status and user stats
  Future<Map<String, dynamic>> getUserGameStats() async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final callable = _functions.httpsCallable('getUserGameStats');

      final result = await callable.call();

      final data = Map<String, dynamic>.from(result.data as Map);

      if (data['success'] == true) {
        final stats = Map<String, dynamic>.from(data['stats'] as Map);
        return {'success': true, 'stats': stats};
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to get game stats',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to view game stats';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to get game stats: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  /// Listens to game state changes in real-time
  ///
  /// [gameId] - The game ID to listen to
  ///
  /// Returns a Stream of game state updates
  Stream<Map<String, dynamic>?> listenToGame(String gameId) {
    final ref = _database.ref('active_games/$gameId');

    return ref.onValue.map((event) {
      final data = event.snapshot.value;

      if (data == null) return null;

      // Convert to Map
      final gameData = Map<String, dynamic>.from(data as Map);

      return gameData;
    });
  }

  /// Stops listening to a game
  ///
  /// [gameId] - The game ID to stop listening to
  Future<void> stopListeningToGame(String gameId) async {
    try {
      final ref = _database.ref('active_games/$gameId');
      await ref.keepSynced(false);
    } catch (e) {
      // Silently fail - not critical
    }
  }
}
