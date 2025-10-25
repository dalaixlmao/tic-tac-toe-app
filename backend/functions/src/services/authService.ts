import { UserRepository } from "../repository/userRepository";
import { User } from "../models/user";
import { RegisterRequest } from "../models/authRequest";
import { RegisterResponse } from "../models/authResponse";
import { isValidEmail, isValidUsername } from "../utils/validators";

/**
 * Service class for user profile operations
 * Handles business logic for user profile management in Firestore only
 * Note: Firebase Authentication is handled on the client side
 */
export class AuthService {
  private userRepository: UserRepository;

  constructor() {
    this.userRepository = new UserRepository();
  }

  /**
   * Create user profile in Firestore
   * This is called after successful Firebase Authentication on the client side
   * @param registerData - Registration data containing userId, email, username
   * @returns RegisterResponse with user data
   */
  async registerUser(registerData: RegisterRequest): Promise<RegisterResponse> {
    // Validate input data
    if (!isValidEmail(registerData.email)) {
      throw new Error("Invalid email format");
    }

    if (!isValidUsername(registerData.username)) {
      throw new Error(
        "Username must be 3-20 characters and contain only letters, numbers, and underscores"
      );
    }

    if (!registerData.userId) {
      throw new Error("User ID is required");
    }

    // Check if user profile already exists
    const existingUser = await this.userRepository.getUserById(
      registerData.userId
    );
    if (existingUser) {
      throw new Error("User profile already exists");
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
      // Create user profile in Firestore
      const userData: Partial<User> = {
        id: registerData.userId,
        email: registerData.email,
        username: registerData.username,
        rating: 1000,
        wins: 0,
        losses: 0,
        draws: 0,
      };

      const user = await this.userRepository.createUser(userData);

      return {
        success: true,
        message: "User profile created successfully",
        user,
      };
    } catch (error: any) {
      throw new Error(`Profile creation failed: ${error.message}`);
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
   * Update user profile
   * @param userId - User ID to update
   * @param updates - Partial user data to update
   * @returns Updated user profile
   */
  async updateUserProfile(
    userId: string,
    updates: Partial<User>
  ): Promise<User> {
    const user = await this.userRepository.getUserById(userId);

    if (!user) {
      throw new Error("User not found");
    }

    // Validate username if being updated
    if (updates.username && updates.username !== user.username) {
      if (!isValidUsername(updates.username)) {
        throw new Error(
          "Username must be 3-20 characters and contain only letters, numbers, and underscores"
        );
      }

      // Check if new username is already taken
      const existingUser = await this.userRepository.getUserByUsername(
        updates.username
      );
      if (existingUser && existingUser.id !== userId) {
        throw new Error("Username already taken");
      }
    }

    // Validate email if being updated
    if (updates.email && updates.email !== user.email) {
      if (!isValidEmail(updates.email)) {
        throw new Error("Invalid email format");
      }

      // Check if new email is already taken
      const existingUser = await this.userRepository.getUserByEmail(
        updates.email
      );
      if (existingUser && existingUser.id !== userId) {
        throw new Error("Email already registered");
      }
    }

    await this.userRepository.updateUser(userId, updates);
    const updatedUser = await this.userRepository.getUserById(userId);

    if (!updatedUser) {
      throw new Error("Failed to fetch updated user");
    }

    return updatedUser;
  }

  /**
   * Delete user profile from Firestore
   * Note: Firebase Authentication deletion should be handled on client side
   * @param userId - User ID to delete
   */
  async deleteUserAccount(userId: string): Promise<void> {
    try {
      // Delete from Firestore only
      await this.userRepository.deleteUser(userId);
    } catch (error: any) {
      throw new Error(`Failed to delete user profile: ${error.message}`);
    }
  }
}
