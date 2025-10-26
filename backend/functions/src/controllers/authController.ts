import {
  onCall,
  HttpsError,
  CallableRequest,
} from "firebase-functions/v2/https";
import { AuthService } from "../services/authService";
import {
  registerRequestSchema,
  updateProfileRequestSchema,
} from "../models/authRequest";

/**
 * Cloud Function to create user profile in Firestore
 * This should be called after successful Firebase Authentication on client side
 * Note: Firebase Authentication is handled on the client side
 */
export const createUserProfile = onCall(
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

      // Call service to create user profile
      const authService = new AuthService();
      const result = await authService.registerUser(registerData);

      return result;
    } catch (error: any) {
      console.error("Error creating user profile:", error);

      // Handle specific error cases
      if (error.message.includes("Email already")) {
        throw new HttpsError("already-exists", error.message);
      }

      if (error.message.includes("Username already")) {
        throw new HttpsError("already-exists", error.message);
      }

      if (error.message.includes("already exists")) {
        throw new HttpsError("already-exists", error.message);
      }

      if (error.message.includes("Invalid")) {
        throw new HttpsError("invalid-argument", error.message);
      }

      throw new HttpsError(
        "internal",
        `Profile creation failed: ${error.message}`
      );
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

      if (error.message.includes("not found")) {
        throw new HttpsError("not-found", "User profile not found");
      }

      throw new HttpsError(
        "internal",
        `Failed to get user profile: ${error.message}`
      );
    }
  }
);

/**
 * Cloud Function to update user profile
 * Requires authentication
 */
export const updateUserProfile = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Check authentication
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    try {
      // Validate request data
      const validationResult = updateProfileRequestSchema.safeParse(
        request.data
      );

      if (!validationResult.success) {
        throw new HttpsError(
          "invalid-argument",
          `Invalid request data: ${validationResult.error.issues
            .map((e: any) => e.message)
            .join(", ")}`
        );
      }

      const userId = request.auth.uid;
      const updates = validationResult.data;

      // Call service to update user profile
      const authService = new AuthService();
      const user = await authService.updateUserProfile(userId, updates);

      return {
        success: true,
        message: "Profile updated successfully",
        user,
      };
    } catch (error: any) {
      console.error("Error updating user profile:", error);

      if (error.message.includes("not found")) {
        throw new HttpsError("not-found", "User profile not found");
      }

      if (
        error.message.includes("already taken") ||
        error.message.includes("already registered")
      ) {
        throw new HttpsError("already-exists", error.message);
      }

      if (error.message.includes("Invalid")) {
        throw new HttpsError("invalid-argument", error.message);
      }

      throw new HttpsError(
        "internal",
        `Failed to update user profile: ${error.message}`
      );
    }
  }
);

/**
 * Cloud Function to get user profile by userId
 * Requires authentication
 * Returns public user information (id, username, rating, wins, losses, draws)
 */
export const getUserProfileById = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Check authentication
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    try {
      const { userId } = request.data;

      if (!userId || typeof userId !== "string") {
        throw new HttpsError("invalid-argument", "Valid userId is required");
      }

      // Call service to get user profile
      const authService = new AuthService();
      const user = await authService.getUserProfile(userId);

      // Return only public information
      return {
        success: true,
        user: {
          id: user.id,
          username: user.username,
          rating: user.rating,
          wins: user.wins,
          losses: user.losses,
          draws: user.draws,
        },
      };
    } catch (error: any) {
      console.error("Error getting user profile by ID:", error);

      if (error.message.includes("not found")) {
        throw new HttpsError("not-found", "User profile not found");
      }

      throw new HttpsError(
        "internal",
        `Failed to get user profile: ${error.message}`
      );
    }
  }
);

/**
 * Cloud Function to delete user profile from Firestore
 * Requires authentication
 * Note: Firebase Authentication deletion should be handled on client side
 */
export const deleteUserProfile = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Check authentication
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    try {
      const userId = request.auth.uid;

      // Call service to delete user profile
      const authService = new AuthService();
      await authService.deleteUserAccount(userId);

      return {
        success: true,
        message: "User profile deleted successfully",
      };
    } catch (error: any) {
      console.error("Error deleting user profile:", error);

      throw new HttpsError(
        "internal",
        `Failed to delete user profile: ${error.message}`
      );
    }
  }
);
