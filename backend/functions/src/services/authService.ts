import { auth } from "../config/firebase";
import { UserRepository } from "../repository/userRepository";
import { User } from "../models/user";
import { RegisterRequest, LoginRequest } from "../models/authRequest";
import { RegisterResponse, LoginResponse } from "../models/authResponse";
import {
  isValidEmail,
  isValidPassword,
  isValidUsername,
} from "../utils/validators";

/**
 * Service class for authentication operations
 * Handles business logic for user registration and login
 */
export class AuthService {
  private userRepository: UserRepository;

  constructor() {
    this.userRepository = new UserRepository();
  }

  /**
   * Register a new user
   * Creates user in Firebase Authentication and stores profile in Firestore
   * @param registerData - Registration data containing email, password, username
   * @returns RegisterResponse with user data and custom token
   */
  async registerUser(registerData: RegisterRequest): Promise<RegisterResponse> {
    // Validate input data
    if (!isValidEmail(registerData.email)) {
      throw new Error("Invalid email format");
    }

    if (!isValidPassword(registerData.password)) {
      throw new Error("Password must be at least 6 characters");
    }

    if (!isValidUsername(registerData.username)) {
      throw new Error(
        "Username must be 3-20 characters and contain only letters, numbers, and underscores"
      );
    }

    // Check if email already exists in Firestore
    const existingUserByEmail = await this.userRepository.getUserByEmail(
      registerData.email
    );
    if (existingUserByEmail) {
      throw new Error("Email already registered");
    }

    // Check if username already exists
    const existingUserByUsername = await this.userRepository.getUserByUsername(
      registerData.username
    );
    if (existingUserByUsername) {
      throw new Error("Username already taken");
    }

    try {
      // Create user in Firebase Authentication
      const userRecord = await auth.createUser({
        email: registerData.email,
        password: registerData.password,
        displayName: registerData.username,
      });

      // Create user profile in Firestore
      const userData: Partial<User> = {
        id: userRecord.uid,
        email: registerData.email,
        username: registerData.username,
        rating: 1000,
        wins: 0,
        losses: 0,
        draws: 0,
      };

      const user = await this.userRepository.createUser(userData);

      // Generate custom token for client-side authentication
      const customToken = await auth.createCustomToken(userRecord.uid);

      return {
        success: true,
        message: "User registered successfully",
        user,
        customToken,
      };
    } catch (error: any) {
      // Handle Firebase Auth errors
      if (error.code === "auth/email-already-exists") {
        throw new Error("Email already registered in authentication system");
      }
      throw new Error(`Registration failed: ${error.message}`);
    }
  }

  /**
   * Login user
   * Verifies user exists and generates custom token
   * Note: Password verification happens on client side with Firebase Auth
   * @param loginData - Login data containing email
   * @returns LoginResponse with user data and custom token
   */
  async loginUser(loginData: LoginRequest): Promise<LoginResponse> {
    // Validate email format
    if (!isValidEmail(loginData.email)) {
      throw new Error("Invalid email format");
    }

    try {
      // Get user by email from Firebase Auth
      const userRecord = await auth.getUserByEmail(loginData.email);

      // Get user profile from Firestore
      const user = await this.userRepository.getUserById(userRecord.uid);

      if (!user) {
        throw new Error("User profile not found");
      }

      // Generate custom token for client-side authentication
      const customToken = await auth.createCustomToken(userRecord.uid);

      return {
        success: true,
        message: "Login successful",
        user,
        customToken,
      };
    } catch (error: any) {
      if (error.code === "auth/user-not-found") {
        throw new Error("User not found");
      }
      throw new Error(`Login failed: ${error.message}`);
    }
  }

  /**
   * Get user profile by ID
   * @param userId - User ID to fetch
   * @returns User profile
   */
  async getUserProfile(userId: string): Promise<User> {
    const user = await this.userRepository.getUserById(userId);

    if (!user) {
      throw new Error("User not found");
    }

    return user;
  }

  /**
   * Verify user exists in Firebase Auth
   * @param userId - User ID to verify
   * @returns True if user exists
   */
  async verifyUserExists(userId: string): Promise<boolean> {
    try {
      await auth.getUser(userId);
      return true;
    } catch (error) {
      return false;
    }
  }

  /**
   * Delete user account
   * Removes user from both Firebase Auth and Firestore
   * @param userId - User ID to delete
   */
  async deleteUserAccount(userId: string): Promise<void> {
    try {
      // Delete from Firebase Auth
      await auth.deleteUser(userId);

      // Delete from Firestore
      await this.userRepository.deleteUser(userId);
    } catch (error: any) {
      throw new Error(`Failed to delete user: ${error.message}`);
    }
  }
}
