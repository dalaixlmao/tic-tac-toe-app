import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';

class UserProfileService {
  // Singleton pattern
  static final UserProfileService _instance = UserProfileService._internal();
  factory UserProfileService() => _instance;
  UserProfileService._internal();

  // Firebase Functions instance configured for asia-south2 region
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(
    region: 'asia-south2',
  );

  /// Creates a user profile in Firestore after successful Firebase Authentication
  ///
  /// [userId] - Firebase Auth UID of the authenticated user
  /// [email] - User's email address
  /// [username] - Unique username
  ///
  /// Returns a Map with success status, message, and user data if successful
  Future<Map<String, dynamic>> createUserProfile({
    required String userId,
    required String email,
    required String username,
  }) async {
    try {
      final callable = _functions.httpsCallable('createUserProfile');

      final result = await callable.call({
        'userId': userId,
        'email': email,
        'username': username,
      });

      final data = Map<String, dynamic>.from(result.data as Map);

      if (data['success'] == true) {
        final userData = Map<String, dynamic>.from(data['user'] as Map);
        final user = UserModel.fromJson(userData);

        return {
          'success': true,
          'message': data['message'] ?? 'Profile created successfully',
          'user': user,
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to create profile',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'already-exists':
          message = 'Username or email already registered';
          break;
        case 'invalid-argument':
          message = 'Invalid data provided: ${e.message}';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to create profile: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  /// Retrieves the authenticated user's profile information from Firestore
  ///
  /// Returns a Map with success status and user data if successful
  Future<Map<String, dynamic>> getUserProfile() async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final callable = _functions.httpsCallable('getUserProfile');

      // No parameters needed - uses authenticated user's context
      final result = await callable.call();

      final data = Map<String, dynamic>.from(result.data as Map);

      if (data['success'] == true) {
        final userData = Map<String, dynamic>.from(data['user'] as Map);
        final user = UserModel.fromJson(userData);

        return {'success': true, 'user': user};
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to load profile',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to view profile';
          break;
        case 'not-found':
          message = 'Profile not found. Please create a profile first';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to load profile: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  /// Updates the authenticated user's profile information in Firestore
  ///
  /// [username] - New username (optional)
  /// [email] - New email address (optional)
  ///
  /// Returns a Map with success status, message, and updated user data if successful
  Future<Map<String, dynamic>> updateUserProfile({
    String? username,
    String? email,
  }) async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      // Build update data (only include fields that are being updated)
      final Map<String, dynamic> updateData = {};
      if (username != null) updateData['username'] = username;
      if (email != null) updateData['email'] = email;

      if (updateData.isEmpty) {
        return {'success': false, 'message': 'No updates provided'};
      }

      final callable = _functions.httpsCallable('updateUserProfile');

      final result = await callable.call(updateData);

      final data = Map<String, dynamic>.from(result.data as Map);

      if (data['success'] == true) {
        final userData = Map<String, dynamic>.from(data['user'] as Map);
        final user = UserModel.fromJson(userData);

        return {
          'success': true,
          'message': data['message'] ?? 'Profile updated successfully',
          'user': user,
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to update profile',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to update profile';
          break;
        case 'not-found':
          message = 'Profile not found';
          break;
        case 'already-exists':
          message = 'Username or email already taken';
          break;
        case 'invalid-argument':
          message = 'Invalid data: ${e.message}';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to update profile: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  /// Permanently deletes the authenticated user's profile from Firestore
  ///
  /// Note: Firebase Authentication deletion must be handled separately on the client side
  ///
  /// Returns a Map with success status and message
  Future<Map<String, dynamic>> deleteUserProfile() async {
    try {
      // Ensure user is authenticated
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not authenticated'};
      }

      final callable = _functions.httpsCallable('deleteUserProfile');

      final result = await callable.call();

      final data = Map<String, dynamic>.from(result.data as Map);

      if (data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Profile deleted successfully',
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Failed to delete profile',
      };
    } on FirebaseFunctionsException catch (e) {
      String message;

      switch (e.code) {
        case 'unauthenticated':
          message = 'Please log in to delete account';
          break;
        case 'internal':
          message = 'Server error. Please try again later';
          break;
        default:
          message = 'Failed to delete profile: ${e.message}';
      }

      return {'success': false, 'message': message, 'errorCode': e.code};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }
}
