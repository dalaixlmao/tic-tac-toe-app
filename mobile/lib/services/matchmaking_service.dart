import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../config/app_config.dart';

/// Service for handling matchmaking operations
///
/// Provides methods to join/leave matchmaking queue and listen for match results
class MatchmakingService {
  // Singleton pattern
  static final MatchmakingService _instance = MatchmakingService._internal();
  factory MatchmakingService() => _instance;
  MatchmakingService._internal();

  // Firebase Functions instance configured for the region from environment variables
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(
    region: AppConfig.firebaseFunctionsRegion,
  );

  // Firebase Realtime Database instance
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  /// Adds the authenticated user to the matchmaking queue
  ///
  /// Returns a Map with success status, queue status, and match listener path
  Future<Map<String, dynamic>> joinMatchmakingQueue() async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final callable = _functions.httpsCallable('joinMatchmakingQueue');

      final result = await callable.call();

      final data = Map<String, dynamic>.from(result.data as Map);

      if (data['success'] == true) {
        return {
          'success': true,
          'status': data['status'],
          'queuePosition': data['queuePosition'],
          'queueSize': data['queueSize'],
          'estimatedWaitSeconds': data['estimatedWaitSeconds'],
          'listenPath': data['listenPath'],
          'gameId': data['gameId'],
          'message': data['message'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to join queue',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to join matchmaking';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to join queue: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  /// Removes the authenticated user from the matchmaking queue
  ///
  /// Returns a Map with success status and message
  Future<Map<String, dynamic>> leaveMatchmakingQueue() async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final callable = _functions.httpsCallable('leaveMatchmakingQueue');

      final result = await callable.call();

      final data = Map<String, dynamic>.from(result.data as Map);

      if (data['success'] == true) {
        return {
          'success': true,
          'status': data['status'],
          'message': data['message'] ?? 'Left queue successfully',
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to leave queue',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to leave matchmaking';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to leave queue: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  /// Retrieves current matchmaking queue statistics
  ///
  /// Returns a Map with success status and queue statistics
  Future<Map<String, dynamic>> getQueueStats() async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final callable = _functions.httpsCallable('getQueueStats');

      final result = await callable.call();

      final data = Map<String, dynamic>.from(result.data as Map);

      if (data['success'] == true) {
        final stats = Map<String, dynamic>.from(data['stats'] as Map);
        return {'success': true, 'stats': stats};
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to get queue stats',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to view queue stats';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to get queue stats: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  /// Listens for match results in real-time
  ///
  /// [userId] - The user ID to listen for match results
  /// [onMatchFound] - Callback when a match is found
  /// [onError] - Callback when an error occurs
  ///
  /// Returns a StreamSubscription that can be cancelled
  Stream<Map<String, dynamic>?> listenForMatchResult(String userId) {
    final ref = _database.ref('matchmaking_results/$userId');

    return ref.onValue.map((event) {
      final data = event.snapshot.value;

      if (data == null) return null;

      // Convert to Map
      final matchData = Map<String, dynamic>.from(data as Map);

      return matchData;
    });
  }

  /// Cancels listening for match results
  ///
  /// [userId] - The user ID to stop listening for
  Future<void> cancelMatchListener(String userId) async {
    try {
      final ref = _database.ref('matchmaking_results/$userId');
      await ref.remove();
    } catch (e) {
      // Silently fail - not critical
    }
  }
}
