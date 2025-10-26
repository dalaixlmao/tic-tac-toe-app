import { db } from "../config/firebase";
import { LeaderboardEntry } from "../models/leaderboard";
import { User } from "../models/user";

/**
 * Repository for leaderboard data access operations
 * Handles all database queries related to user rankings and statistics
 */
export class LeaderboardRepository {
  private usersCollection = db.collection("users");

  /**
   * Get users sorted by rating in descending order with pagination
   * @param limit - Number of entries per page
   * @param offset - Starting position (0-based)
   * @returns Promise<{entries: LeaderboardEntry[], total: number}>
   */
  async getUsersByRating(
    limit: number,
    offset: number
  ): Promise<{ entries: LeaderboardEntry[]; total: number }> {
    try {
      // Get total count first
      const totalSnapshot = await this.usersCollection
        .where("rating", ">=", 0)
        .get();
      const total = totalSnapshot.size;

      // Get paginated results sorted by rating (descending)
      const snapshot = await this.usersCollection
        .where("rating", ">=", 0)
        .orderBy("rating", "desc")
        .orderBy("wins", "desc") // Secondary sort by wins
        .orderBy("username", "asc") // Tertiary sort by username for consistency
        .offset(offset)
        .limit(limit)
        .get();

      const entries: LeaderboardEntry[] = snapshot.docs.map((doc, index) => {
        const userData = doc.data() as User;
        const totalGames = userData.wins + userData.losses + userData.draws;
        const winPercentage =
          totalGames > 0 ? (userData.wins / totalGames) * 100 : 0;

        return {
          id: doc.id,
          username: userData.username,
          rating: userData.rating,
          wins: userData.wins,
          losses: userData.losses,
          draws: userData.draws,
          totalGames,
          winPercentage: Math.round(winPercentage * 100) / 100, // Round to 2 decimal places
          rank: offset + index + 1,
          lastUpdated: userData.updatedAt || userData.createdAt,
        };
      });

      return { entries, total };
    } catch (error) {
      console.error("Error getting users by rating:", error);
      throw new Error(`Database error: ${error}`);
    }
  }

  /**
   * Get total count of users with ratings
   * @returns Promise<number>
   */
  async getTotalUsersCount(): Promise<number> {
    try {
      const snapshot = await this.usersCollection
        .where("rating", ">=", 0)
        .get();
      return snapshot.size;
    } catch (error) {
      console.error("Error getting total users count:", error);
      throw new Error(`Database error: ${error}`);
    }
  }

  /**
   * Get user's rank in the leaderboard
   * @param userId - User ID to get rank for
   * @returns Promise<number | null> - Rank (1-based) or null if user not found
   */
  async getUserRank(userId: string): Promise<number | null> {
    try {
      const userDoc = await this.usersCollection.doc(userId).get();

      if (!userDoc.exists) {
        return null;
      }

      const userData = userDoc.data() as User;

      // Count users with higher rating
      const higherRatingSnapshot = await this.usersCollection
        .where("rating", ">", userData.rating)
        .get();

      // Count users with same rating but more wins
      const sameRatingSnapshot = await this.usersCollection
        .where("rating", "==", userData.rating)
        .where("wins", ">", userData.wins)
        .get();

      // Count users with same rating and wins but alphabetically before username
      const sameRatingWinsSnapshot = await this.usersCollection
        .where("rating", "==", userData.rating)
        .where("wins", "==", userData.wins)
        .where("username", "<", userData.username)
        .get();

      const rank =
        higherRatingSnapshot.size +
        sameRatingSnapshot.size +
        sameRatingWinsSnapshot.size +
        1;

      return rank;
    } catch (error) {
      console.error("Error getting user rank:", error);
      throw new Error(`Database error: ${error}`);
    }
  }

  /**
   * Get users around a specific user's rank (for context)
   * @param userId - User ID to get context for
   * @param contextSize - Number of users before and after (default: 2)
   * @returns Promise<LeaderboardEntry[]>
   */
  async getUsersAroundRank(
    userId: string,
    contextSize: number = 2
  ): Promise<LeaderboardEntry[]> {
    try {
      const userRank = await this.getUserRank(userId);

      if (!userRank) {
        return [];
      }

      const startOffset = Math.max(0, userRank - contextSize - 1);
      const limit = contextSize * 2 + 1;

      const result = await this.getUsersByRating(limit, startOffset);
      return result.entries;
    } catch (error) {
      console.error("Error getting users around rank:", error);
      throw new Error(`Database error: ${error}`);
    }
  }
}
