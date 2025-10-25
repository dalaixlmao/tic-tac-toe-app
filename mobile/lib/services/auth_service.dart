import 'package:firebase_auth/firebase_auth.dart';
import 'user_profile_service.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final UserProfileService _userProfileService = UserProfileService();

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Register with email and password
  Future<Map<String, dynamic>> registerUser({
    required String email,
    required String password,
    required String username,
  }) async {
    try {
      // Step 1: Create user with Firebase Authentication
      final UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      final userId = userCredential.user!.uid;

      // Update display name with username
      await userCredential.user?.updateDisplayName(username);

      // Step 2: Create user profile in Firestore via Cloud Function
      final profileResult = await _userProfileService.createUserProfile(
        userId: userId,
        email: email,
        username: username,
      );

      if (profileResult['success']) {
        return {
          'success': true,
          'message': 'Registration successful!',
          'user': userCredential.user,
          'userProfile': profileResult['user'] as UserModel,
        };
      } else {
        // Profile creation failed - delete Firebase Auth user to maintain consistency
        await userCredential.user?.delete();
        return {
          'success': false,
          'message': 'Failed to create profile: ${profileResult['message']}',
        };
      }
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'weak-password':
          message = 'The password provided is too weak.';
          break;
        case 'email-already-in-use':
          message = 'An account already exists for that email.';
          break;
        case 'invalid-email':
          message = 'The email address is not valid.';
          break;
        default:
          message = 'Registration failed: ${e.message}';
      }
      return {'success': false, 'message': message};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  // Login with email and password
  Future<Map<String, dynamic>> loginUser({
    required String email,
    required String password,
  }) async {
    try {
      // Step 1: Sign in with Firebase Authentication
      final UserCredential userCredential = await _auth
          .signInWithEmailAndPassword(email: email, password: password);

      // Step 2: Fetch user profile from Firestore via Cloud Function
      final profileResult = await _userProfileService.getUserProfile();

      if (profileResult['success']) {
        return {
          'success': true,
          'message': 'Login successful!',
          'user': userCredential.user,
          'userProfile': profileResult['user'] as UserModel,
        };
      } else {
        // Profile fetch failed but authentication succeeded
        // Still allow login but without profile data
        return {
          'success': true,
          'message': 'Login successful, but profile data unavailable',
          'user': userCredential.user,
          'userProfile': null,
          'profileError': profileResult['message'],
        };
      }
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = 'No user found for that email.';
          break;
        case 'wrong-password':
          message = 'Wrong password provided.';
          break;
        case 'invalid-email':
          message = 'The email address is not valid.';
          break;
        case 'user-disabled':
          message = 'This user account has been disabled.';
          break;
        case 'invalid-credential':
          message = 'Invalid email or password.';
          break;
        default:
          message = 'Login failed: ${e.message}';
      }
      return {'success': false, 'message': message};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Send password reset email
  Future<Map<String, dynamic>> resetPassword({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return {'success': true, 'message': 'Password reset email sent!'};
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = 'No user found for that email.';
          break;
        case 'invalid-email':
          message = 'The email address is not valid.';
          break;
        default:
          message = 'Failed to send reset email: ${e.message}';
      }
      return {'success': false, 'message': message};
    } catch (e) {
      return {'success': false, 'message': 'An unexpected error occurred: $e'};
    }
  }
}
