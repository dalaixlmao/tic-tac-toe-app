import { db } from "../config/firebase";
import { User } from "../models/user";

/**
 * Repository class for User data access operations
 * Handles all database interactions for User collection
 */
export class UserRepository {
  private collection = db.collection("users");

  /**
   * Create a new user in Firestore
   * @param userData - Partial user data to create
   * @returns Created user with all fields
   */
  async createUser(userData: Partial<User>): Promise<User> {
    const now = new Date();
    const userDoc = {
      ...userData,
      rating: userData.rating ?? 1000,
      wins: userData.wins ?? 0,
      losses: userData.losses ?? 0,
      draws: userData.draws ?? 0,
      createdAt: now,
      updatedAt: now,
    };

    await this.collection.doc(userData.id!).set(userDoc);

    const doc = await this.collection.doc(userData.id!).get();
    return { id: doc.id, ...doc.data() } as User;
  }

  /**
   * Get user by ID
   * @param userId - User ID to fetch
   * @returns User object or null if not found
   */
  async getUserById(userId: string): Promise<User | null> {
    const doc = await this.collection.doc(userId).get();

    if (!doc.exists) {
      return null;
    }

    return { id: doc.id, ...doc.data() } as User;
  }

  /**
   * Get user by email
   * @param email - Email to search for
   * @returns User object or null if not found
   */
  async getUserByEmail(email: string): Promise<User | null> {
    const snapshot = await this.collection
      .where("email", "==", email)
      .limit(1)
      .get();

    if (snapshot.empty) {
      return null;
    }

    const doc = snapshot.docs[0];
    return { id: doc.id, ...doc.data() } as User;
  }

  /**
   * Get user by username
   * @param username - Username to search for
   * @returns User object or null if not found
   */
  async getUserByUsername(username: string): Promise<User | null> {
    const snapshot = await this.collection
      .where("username", "==", username)
      .limit(1)
      .get();

    if (snapshot.empty) {
      return null;
    }

    const doc = snapshot.docs[0];
    return { id: doc.id, ...doc.data() } as User;
  }

  /**
   * Update user data
   * @param userId - User ID to update
   * @param updates - Partial user data to update
   */
  async updateUser(userId: string, updates: Partial<User>): Promise<void> {
    // Filter out undefined values to avoid Firestore errors
    const filteredUpdates: Record<string, any> = {};
    Object.entries(updates).forEach(([key, value]) => {
      if (value !== undefined) {
        filteredUpdates[key] = value;
      }
    });

    await this.collection.doc(userId).update({
      ...filteredUpdates,
      updatedAt: new Date(),
    });
  }

  /**
   * Delete user
   * @param userId - User ID to delete
   */
  async deleteUser(userId: string): Promise<void> {
    await this.collection.doc(userId).delete();
  }

  /**
   * Check if email exists
   * @param email - Email to check
   * @returns True if email exists, false otherwise
   */
  async emailExists(email: string): Promise<boolean> {
    const user = await this.getUserByEmail(email);
    return user !== null;
  }

  /**
   * Check if username exists
   * @param username - Username to check
   * @returns True if username exists, false otherwise
   */
  async usernameExists(username: string): Promise<boolean> {
    const user = await this.getUserByUsername(username);
    return user !== null;
  }
}
