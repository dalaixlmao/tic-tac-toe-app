import {
  onCall,
  HttpsError,
  CallableRequest,
} from "firebase-functions/v2/https";
import { onValueCreated } from "firebase-functions/v2/database";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { MatchmakingService } from "../services/matchmakingService";

/**
 * Join Matchmaking Queue
 *
 * Adds authenticated user to the matchmaking queue.
 * Returns queue position and listening path for match results.
 */
export const joinMatchmakingQueue = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Authentication check
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    const userId = request.auth.uid;
    const matchmakingService = new MatchmakingService();

    try {
      const result = await matchmakingService.joinQueue(userId);

      return {
        success: true,
        ...result,
      };
    } catch (error: any) {
      console.error("Join matchmaking queue error:", error);
      throw new HttpsError(
        "internal",
        error.message || "Failed to join matchmaking queue"
      );
    }
  }
);

/**
 * Leave Matchmaking Queue
 *
 * Removes authenticated user from the matchmaking queue.
 */
export const leaveMatchmakingQueue = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Authentication check
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    const userId = request.auth.uid;
    const matchmakingService = new MatchmakingService();

    try {
      const result = await matchmakingService.leaveQueue(userId);

      return {
        success: true,
        ...result,
      };
    } catch (error: any) {
      console.error("Leave matchmaking queue error:", error);
      throw new HttpsError(
        "internal",
        error.message || "Failed to leave matchmaking queue"
      );
    }
  }
);

/**
 * Auto-Match Players (Triggered on Queue Entry)
 *
 * Automatically triggered when a new player joins the queue.
 * Finds suitable matches and creates games.
 */
export const autoMatchPlayers = onValueCreated(
  {
    ref: "/matchmaking_queue/{userId}",
    region: "asia-southeast1",
  },
  async (event) => {
    const newPlayer = event.data.val();
    const matchmakingService = new MatchmakingService();

    console.log(
      `🔍 New player in queue: ${newPlayer.username} (${newPlayer.userId})`
    );

    try {
      const gameIds = await matchmakingService.findMatches();

      if (gameIds.length > 0) {
        console.log(
          `✅ Created ${gameIds.length} matches: ${gameIds.join(", ")}`
        );
      } else {
        console.log(
          "⏳ Not enough players for matching or no suitable matches"
        );
      }

      return null;
    } catch (error) {
      console.error("Auto-match error:", error);
      return null;
    }
  }
);

/**
 * Get Queue Statistics
 *
 * Returns current matchmaking queue statistics.
 * Useful for monitoring and debugging.
 */
export const getQueueStats = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Authentication check
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    const matchmakingService = new MatchmakingService();

    try {
      const stats = await matchmakingService.getQueueStats();

      return {
        success: true,
        stats,
      };
    } catch (error: any) {
      console.error("Get queue stats error:", error);
      throw new HttpsError(
        "internal",
        error.message || "Failed to get queue statistics"
      );
    }
  }
);

/**
 * Cleanup Stale Queue Entries (Scheduled Function)
 *
 * Runs every 5 minutes to clean up stale queue entries.
 * Removes entries older than 5 minutes.
 */
export const cleanupStaleQueue = onSchedule(
  {
    schedule: "every 5 minutes",
    region: "asia-south1",
  },
  async () => {
    const matchmakingService = new MatchmakingService();

    try {
      const cleanedCount = await matchmakingService.cleanupStaleQueue(300000); // 5 minutes

      if (cleanedCount > 0) {
        console.log(`🧹 Cleaned ${cleanedCount} stale queue entries`);
      }
    } catch (error) {
      console.error("Cleanup stale queue error:", error);
    }
  }
);
