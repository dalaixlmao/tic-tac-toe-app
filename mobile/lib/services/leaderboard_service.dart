import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/leaderboard_model.dart';
import '../config/app_config.dart';

class LeaderboardService {
  // Singleton pattern
  static final LeaderboardService _instance = LeaderboardService._internal();
  factory LeaderboardService() => _instance;
  LeaderboardService._internal();

  // Firebase Functions instance configured for the region from environment variables
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(
    region: AppConfig.firebaseFunctionsRegion,
  );

  /// Retrieves the leaderboard with users sorted by rating in descending order
  ///
  /// [page] - Page number (1-based, default: 1)
  /// [limit] - Number of entries per page (1-100, default: 20)
  ///
  /// Returns a Map with success status, entries, and pagination info
  Future<Map<String, dynamic>> getLeaderboard({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final callable = _functions.httpsCallable('getLeaderboard');

      final result = await callable.call({'page': page, 'limit': limit});

      final data = Map<String, dynamic>.from(
        result.data as Map<dynamic, dynamic>,
      );

      if (data['success'] == true) {
        final entries = (data['entries'] as List<dynamic>)
            .map(
              (entry) => LeaderboardEntry.fromJson(
                Map<String, dynamic>.from(entry as Map<dynamic, dynamic>),
              ),
            )
            .toList();
        final pagination = LeaderboardPagination.fromJson(
          Map<String, dynamic>.from(
            data['pagination'] as Map<dynamic, dynamic>,
          ),
        );

        return {'success': true, 'entries': entries, 'pagination': pagination};
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load leaderboard',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to view leaderboard';
          break;
        case 'invalid-argument':
          message = 'Invalid pagination parameters';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to load leaderboard: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  /// Retrieves the current rank of a specific user in the leaderboard
  ///
  /// [userId] - User ID to get rank for
  ///
  /// Returns a Map with success status and rank
  Future<Map<String, dynamic>> getUserRank(String userId) async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final callable = _functions.httpsCallable('getUserRank');

      final result = await callable.call({'userId': userId});

      final data = Map<String, dynamic>.from(
        result.data as Map<dynamic, dynamic>,
      );

      if (data['success'] == true) {
        return {
          'success': true,
          'userId': data['userId'],
          'rank': data['rank'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to get user rank',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to view rank';
          break;
        case 'invalid-argument':
          message = 'Invalid user ID';
          break;
        case 'not-found':
          message = 'User not found in leaderboard';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to get user rank: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  /// Retrieves users around a specific user's rank for context
  ///
  /// [userId] - User ID to get context for
  /// [contextSize] - Number of users before and after (0-10, default: 2)
  ///
  /// Returns a Map with success status and entries
  Future<Map<String, dynamic>> getUsersAroundRank(
    String userId, {
    int contextSize = 2,
  }) async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final callable = _functions.httpsCallable('getUsersAroundRank');

      final result = await callable.call({
        'userId': userId,
        'contextSize': contextSize,
      });

      final data = Map<String, dynamic>.from(
        result.data as Map<dynamic, dynamic>,
      );

      if (data['success'] == true) {
        final entries = (data['entries'] as List<dynamic>)
            .map(
              (entry) => LeaderboardEntry.fromJson(
                Map<String, dynamic>.from(entry as Map<dynamic, dynamic>),
              ),
            )
            .toList();

        return {
          'success': true,
          'userId': data['userId'],
          'contextSize': data['contextSize'],
          'entries': entries,
          'count': data['count'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to get users around rank',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to view rank context';
          break;
        case 'invalid-argument':
          message = 'Invalid parameters';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to get users around rank: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  /// Retrieves the top N users from the leaderboard
  ///
  /// [topN] - Number of top users to return (1-100, default: 10)
  ///
  /// Returns a Map with success status and entries
  Future<Map<String, dynamic>> getTopUsers({int topN = 10}) async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final callable = _functions.httpsCallable('getTopUsers');

      final result = await callable.call({'topN': topN});

      final data = Map<String, dynamic>.from(
        result.data as Map<dynamic, dynamic>,
      );

      if (data['success'] == true) {
        final entries = (data['entries'] as List<dynamic>)
            .map(
              (entry) => LeaderboardEntry.fromJson(
                Map<String, dynamic>.from(entry as Map<dynamic, dynamic>),
              ),
            )
            .toList();

        return {
          'success': true,
          'topN': data['topN'],
          'entries': entries,
          'count': data['count'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to get top users',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to view top users';
          break;
        case 'invalid-argument':
          message = 'Invalid topN parameter';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to get top users: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  /// Retrieves overall statistics about the leaderboard
  ///
  /// Returns a Map with success status and stats
  Future<Map<String, dynamic>> getLeaderboardStats() async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final callable = _functions.httpsCallable('getLeaderboardStats');

      final result = await callable.call();

      final data = Map<String, dynamic>.from(
        result.data as Map<dynamic, dynamic>,
      );

      if (data['success'] == true) {
        final stats = LeaderboardStats.fromJson(
          Map<String, dynamic>.from(data['stats'] as Map<dynamic, dynamic>),
        );

        return {'success': true, 'stats': stats};
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to get leaderboard stats',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to view leaderboard stats';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to get leaderboard stats: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }
}
