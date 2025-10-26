import {
  onCall,
  HttpsError,
  CallableRequest,
} from "firebase-functions/v2/https";
import { LeaderboardService } from "../services/leaderboardService";

/**
 * Get Leaderboard
 *
 * Retrieves the leaderboard with users sorted by rating in descending order.
 * Supports pagination for efficient data retrieval.
 */
export const getLeaderboard = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Authentication check
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    try {
      const { page, limit } = request.data;

      // Parse and validate pagination parameters
      const pageNumber =
        page && typeof page === "number" && page > 0 ? page : 1;
      const pageLimit =
        limit && typeof limit === "number" && limit > 0 ? limit : 20;

      // Call service to get leaderboard
      const leaderboardService = new LeaderboardService();
      const result = await leaderboardService.getLeaderboard(
        pageNumber,
        pageLimit
      );

      return result;
    } catch (error: any) {
      console.error("Get leaderboard error:", error);

      if (error.message.includes("Page number must be")) {
        throw new HttpsError("invalid-argument", error.message);
      }

      if (error.message.includes("Limit must be")) {
        throw new HttpsError("invalid-argument", error.message);
      }

      throw new HttpsError(
        "internal",
        error.message || "Failed to get leaderboard"
      );
    }
  }
);

/**
 * Get User Rank
 *
 * Retrieves the current rank of a specific user in the leaderboard.
 * Requires authentication.
 */
export const getUserRank = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Authentication check
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    try {
      const { userId } = request.data;

      // Input validation
      if (!userId || typeof userId !== "string") {
        throw new HttpsError("invalid-argument", "Valid userId is required");
      }

      // Call service to get user rank
      const leaderboardService = new LeaderboardService();
      const rank = await leaderboardService.getUserRank(userId);

      if (rank === null) {
        throw new HttpsError("not-found", "User not found in leaderboard");
      }

      return {
        success: true,
        userId,
        rank,
      };
    } catch (error: any) {
      console.error("Get user rank error:", error);

      if (error.message.includes("Valid userId")) {
        throw new HttpsError("invalid-argument", error.message);
      }

      if (error.message.includes("not found")) {
        throw new HttpsError("not-found", error.message);
      }

      throw new HttpsError(
        "internal",
        error.message || "Failed to get user rank"
      );
    }
  }
);

/**
 * Get Users Around Rank
 *
 * Retrieves users around a specific user's rank for context.
 * Useful for showing nearby players in the leaderboard.
 */
export const getUsersAroundRank = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Authentication check
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    try {
      const { userId, contextSize } = request.data;

      // Input validation
      if (!userId || typeof userId !== "string") {
        throw new HttpsError("invalid-argument", "Valid userId is required");
      }

      const context =
        contextSize && typeof contextSize === "number" ? contextSize : 2;

      if (context < 0 || context > 10) {
        throw new HttpsError(
          "invalid-argument",
          "Context size must be between 0 and 10"
        );
      }

      // Call service to get users around rank
      const leaderboardService = new LeaderboardService();
      const entries = await leaderboardService.getUsersAroundRank(
        userId,
        context
      );

      return {
        success: true,
        userId,
        contextSize: context,
        entries,
        count: entries.length,
      };
    } catch (error: any) {
      console.error("Get users around rank error:", error);

      if (error.message.includes("Valid userId")) {
        throw new HttpsError("invalid-argument", error.message);
      }

      if (error.message.includes("Context size")) {
        throw new HttpsError("invalid-argument", error.message);
      }

      throw new HttpsError(
        "internal",
        error.message || "Failed to get users around rank"
      );
    }
  }
);

/**
 * Get Top Users
 *
 * Retrieves the top N users from the leaderboard.
 * Useful for displaying top performers.
 */
export const getTopUsers = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Authentication check
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    try {
      const { topN } = request.data;

      // Parse and validate topN parameter
      const topCount = topN && typeof topN === "number" && topN > 0 ? topN : 10;

      if (topCount < 1 || topCount > 100) {
        throw new HttpsError(
          "invalid-argument",
          "Top N must be between 1 and 100"
        );
      }

      // Call service to get top users
      const leaderboardService = new LeaderboardService();
      const entries = await leaderboardService.getTopUsers(topCount);

      return {
        success: true,
        topN: topCount,
        entries,
        count: entries.length,
      };
    } catch (error: any) {
      console.error("Get top users error:", error);

      if (error.message.includes("Top N must be")) {
        throw new HttpsError("invalid-argument", error.message);
      }

      throw new HttpsError(
        "internal",
        error.message || "Failed to get top users"
      );
    }
  }
);

/**
 * Get Leaderboard Statistics
 *
 * Retrieves overall statistics about the leaderboard.
 * Includes total users, average rating, highest/lowest ratings.
 */
export const getLeaderboardStats = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Authentication check
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    try {
      // Call service to get leaderboard stats
      const leaderboardService = new LeaderboardService();
      const stats = await leaderboardService.getLeaderboardStats();

      return {
        success: true,
        stats,
      };
    } catch (error: any) {
      console.error("Get leaderboard stats error:", error);
      throw new HttpsError(
        "internal",
        error.message || "Failed to get leaderboard statistics"
      );
    }
  }
);
