import {
  onCall,
  HttpsError,
  CallableRequest,
} from "firebase-functions/v2/https";
import { AuthService } from "../services/authService";
import {
  registerRequestSchema,
  loginRequestSchema,
} from "../models/authRequest";

/**
 * Cloud Function for user registration
 * Creates user in Firebase Auth and stores profile in Firestore
 */
export const registerUser = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    try {
      // Validate request data
      const validationResult = registerRequestSchema.safeParse(request.data);

      if (!validationResult.success) {
        throw new HttpsError(
          "invalid-argument",
          `Invalid request data: ${validationResult.error.issues
            .map((e: any) => e.message)
            .join(", ")}`
        );
      }

      const registerData = validationResult.data;

      // Call service to register user
      const authService = new AuthService();
      const result = await authService.registerUser(registerData);

      return result;
    } catch (error: any) {
      console.error("Error registering user:", error);

      // Handle specific error cases
      if (error.message.includes("Email already")) {
        throw new HttpsError("already-exists", error.message);
      }

      if (error.message.includes("Username already")) {
        throw new HttpsError("already-exists", error.message);
      }

      if (error.message.includes("Invalid")) {
        throw new HttpsError("invalid-argument", error.message);
      }

      throw new HttpsError("internal", `Registration failed: ${error.message}`);
    }
  }
);

/**
 * Cloud Function for user login
 * Verifies user exists and generates custom token
 * Note: Actual password verification happens on client side with Firebase Auth SDK
 */
export const loginUser = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    try {
      // Validate request data
      const validationResult = loginRequestSchema.safeParse(request.data);

      if (!validationResult.success) {
        throw new HttpsError(
          "invalid-argument",
          `Invalid request data: ${validationResult.error.issues
            .map((e: any) => e.message)
            .join(", ")}`
        );
      }

      const loginData = validationResult.data;

      // Call service to login user
      const authService = new AuthService();
      const result = await authService.loginUser(loginData);

      return result;
    } catch (error: any) {
      console.error("Error logging in user:", error);

      if (error.message.includes("not found")) {
        throw new HttpsError("not-found", "User not found");
      }

      if (error.message.includes("Invalid")) {
        throw new HttpsError("invalid-argument", error.message);
      }

      throw new HttpsError("internal", `Login failed: ${error.message}`);
    }
  }
);

/**
 * Cloud Function to get user profile
 * Requires authentication
 */
export const getUserProfile = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Check authentication
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    try {
      const userId = request.auth.uid;

      // Call service to get user profile
      const authService = new AuthService();
      const user = await authService.getUserProfile(userId);

      return {
        success: true,
        user,
      };
    } catch (error: any) {
      console.error("Error getting user profile:", error);

      throw new HttpsError(
        "internal",
        `Failed to get user profile: ${error.message}`
      );
    }
  }
);

/**
 * Cloud Function to delete user account
 * Requires authentication
 */
export const deleteUserAccount = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Check authentication
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    try {
      const userId = request.auth.uid;

      // Call service to delete user account
      const authService = new AuthService();
      await authService.deleteUserAccount(userId);

      return {
        success: true,
        message: "User account deleted successfully",
      };
    } catch (error: any) {
      console.error("Error deleting user account:", error);

      throw new HttpsError(
        "internal",
        `Failed to delete user account: ${error.message}`
      );
    }
  }
);
