import { LeaderboardRepository } from "../repository/leaderboardRepository";
import {
  LeaderboardEntry,
  LeaderboardPagination,
  LeaderboardResponse,
} from "../models/leaderboard";

/**
 * Service for leaderboard business logic
 * Handles leaderboard calculations, validations, and data processing
 */
export class LeaderboardService {
  private leaderboardRepository: LeaderboardRepository;

  constructor() {
    this.leaderboardRepository = new LeaderboardRepository();
  }

  /**
   * Get leaderboard with pagination
   * @param page - Page number (1-based)
   * @param limit - Number of entries per page
   * @returns Promise<LeaderboardResponse>
   */
  async getLeaderboard(
    page: number = 1,
    limit: number = 20
  ): Promise<LeaderboardResponse> {
    // Validate pagination parameters
    this.validatePaginationParams(page, limit);

    // Calculate offset (0-based)
    const offset = (page - 1) * limit;

    try {
      // Get leaderboard data from repository
      const { entries, total } =
        await this.leaderboardRepository.getUsersByRating(limit, offset);

      // Calculate pagination metadata
      const pagination = this.calculatePagination(page, limit, total);

      return {
        success: true,
        entries,
        pagination,
      };
    } catch (error: any) {
      console.error("Error getting leaderboard:", error);
      throw new Error(`Failed to get leaderboard: ${error.message}`);
    }
  }

  /**
   * Get user's rank in the leaderboard
   * @param userId - User ID to get rank for
   * @returns Promise<number | null>
   */
  async getUserRank(userId: string): Promise<number | null> {
    if (!userId || typeof userId !== "string") {
      throw new Error("Valid userId is required");
    }

    try {
      return await this.leaderboardRepository.getUserRank(userId);
    } catch (error: any) {
      console.error("Error getting user rank:", error);
      throw new Error(`Failed to get user rank: ${error.message}`);
    }
  }

  /**
   * Get users around a specific user's rank for context
   * @param userId - User ID to get context for
   * @param contextSize - Number of users before and after (default: 2)
   * @returns Promise<LeaderboardEntry[]>
   */
  async getUsersAroundRank(
    userId: string,
    contextSize: number = 2
  ): Promise<LeaderboardEntry[]> {
    if (!userId || typeof userId !== "string") {
      throw new Error("Valid userId is required");
    }

    if (contextSize < 0 || contextSize > 10) {
      throw new Error("Context size must be between 0 and 10");
    }

    try {
      return await this.leaderboardRepository.getUsersAroundRank(
        userId,
        contextSize
      );
    } catch (error: any) {
      console.error("Error getting users around rank:", error);
      throw new Error(`Failed to get users around rank: ${error.message}`);
    }
  }

  /**
   * Get top N users from leaderboard
   * @param topN - Number of top users to return
   * @returns Promise<LeaderboardEntry[]>
   */
  async getTopUsers(topN: number = 10): Promise<LeaderboardEntry[]> {
    if (topN < 1 || topN > 100) {
      throw new Error("Top N must be between 1 and 100");
    }

    try {
      const { entries } = await this.leaderboardRepository.getUsersByRating(
        topN,
        0
      );
      return entries;
    } catch (error: any) {
      console.error("Error getting top users:", error);
      throw new Error(`Failed to get top users: ${error.message}`);
    }
  }

  /**
   * Get leaderboard statistics
   * @returns Promise<object> - Statistics about the leaderboard
   */
  async getLeaderboardStats(): Promise<{
    totalUsers: number;
    averageRating: number;
    highestRating: number;
    lowestRating: number;
  }> {
    try {
      const totalUsers = await this.leaderboardRepository.getTotalUsersCount();

      // Get top user for highest rating
      const { entries } = await this.leaderboardRepository.getUsersByRating(
        1,
        0
      );
      const highestRating = entries.length > 0 ? entries[0].rating : 0;

      // Get bottom user for lowest rating
      const bottomResult = await this.leaderboardRepository.getUsersByRating(
        1,
        Math.max(0, totalUsers - 1)
      );
      const lowestRating =
        bottomResult.entries.length > 0 ? bottomResult.entries[0].rating : 0;

      // Calculate average rating (simplified - in production, you might want to store this)
      const averageRating =
        totalUsers > 0
          ? Math.round(((highestRating + lowestRating) / 2) * 100) / 100
          : 0;

      return {
        totalUsers,
        averageRating,
        highestRating,
        lowestRating,
      };
    } catch (error: any) {
      console.error("Error getting leaderboard stats:", error);
      throw new Error(`Failed to get leaderboard stats: ${error.message}`);
    }
  }

  /**
   * Validate pagination parameters
   * @param page - Page number
   * @param limit - Items per page
   */
  private validatePaginationParams(page: number, limit: number): void {
    if (page < 1) {
      throw new Error("Page number must be at least 1");
    }

    if (limit < 1 || limit > 100) {
      throw new Error("Limit must be between 1 and 100");
    }
  }

  /**
   * Calculate pagination metadata
   * @param page - Current page number
   * @param limit - Items per page
   * @param total - Total number of items
   * @returns LeaderboardPagination
   */
  private calculatePagination(
    page: number,
    limit: number,
    total: number
  ): LeaderboardPagination {
    const totalPages = Math.ceil(total / limit);
    const offset = (page - 1) * limit;

    return {
      limit,
      offset,
      total,
      currentPage: page,
      totalPages,
      hasNextPage: page < totalPages,
      hasPreviousPage: page > 1,
    };
  }
}
