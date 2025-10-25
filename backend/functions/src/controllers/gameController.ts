import {
  onCall,
  HttpsError,
  CallableRequest,
} from "firebase-functions/v2/https";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { GameService } from "../services/gameService";

/**
 * Make Move in Game
 *
 * Allows authenticated user to make a move in an active game.
 * Validates turn, position, and game state.
 */
export const makeMove = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Authentication check
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    const userId = request.auth.uid;
    const { gameId, position } = request.data;

    // Input validation
    if (!gameId || typeof gameId !== "string") {
      throw new HttpsError(
        "invalid-argument",
        "gameId is required and must be a string"
      );
    }

    if (typeof position !== "number" || position < 0 || position > 8) {
      throw new HttpsError(
        "invalid-argument",
        "position must be a number between 0 and 8"
      );
    }

    const gameService = new GameService();

    try {
      const result = await gameService.makeMove(gameId, userId, position);

      return result;
    } catch (error: any) {
      console.error("Make move error:", error);
      throw new HttpsError(
        "failed-precondition",
        error.message || "Failed to make move"
      );
    }
  }
);

/**
 * Get Game State
 *
 * Retrieves current state of an active game.
 * User must be a player in the game.
 */
export const getGame = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Authentication check
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    const userId = request.auth.uid;
    const { gameId } = request.data;

    // Input validation
    if (!gameId || typeof gameId !== "string") {
      throw new HttpsError(
        "invalid-argument",
        "gameId is required and must be a string"
      );
    }

    const gameService = new GameService();

    try {
      const game = await gameService.getGame(gameId, userId);

      return {
        success: true,
        game,
      };
    } catch (error: any) {
      console.error("Get game error:", error);
      throw new HttpsError("not-found", error.message || "Failed to get game");
    }
  }
);

/**
 * Forfeit Game
 *
 * Allows authenticated user to forfeit/resign from an active game.
 * Opponent automatically wins.
 */
export const forfeitGame = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Authentication check
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    const userId = request.auth.uid;
    const { gameId } = request.data;

    // Input validation
    if (!gameId || typeof gameId !== "string") {
      throw new HttpsError(
        "invalid-argument",
        "gameId is required and must be a string"
      );
    }

    const gameService = new GameService();

    try {
      const result = await gameService.forfeitGame(gameId, userId);

      return result;
    } catch (error: any) {
      console.error("Forfeit game error:", error);
      throw new HttpsError(
        "failed-precondition",
        error.message || "Failed to forfeit game"
      );
    }
  }
);

/**
 * Get User Game History
 *
 * Retrieves game history for authenticated user.
 * Returns list of completed games.
 */
export const getUserGameHistory = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Authentication check
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    const userId = request.auth.uid;
    const { limit } = request.data;

    // Validate limit
    const gameLimit =
      limit && typeof limit === "number" ? Math.min(limit, 50) : 10;

    const gameService = new GameService();

    try {
      const games = await gameService.getUserGameHistory(userId, gameLimit);

      return {
        success: true,
        games,
        count: games.length,
      };
    } catch (error: any) {
      console.error("Get user game history error:", error);
      throw new HttpsError(
        "internal",
        error.message || "Failed to get game history"
      );
    }
  }
);

/**
 * Get User Game Statistics
 *
 * Retrieves game statistics for authenticated user.
 * Returns wins, losses, draws, rating, etc.
 */
export const getUserGameStats = onCall(
  { region: "asia-south2" },
  async (request: CallableRequest) => {
    // Authentication check
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    const userId = request.auth.uid;
    const gameService = new GameService();

    try {
      const stats = await gameService.getUserGameStats(userId);

      return {
        success: true,
        stats,
      };
    } catch (error: any) {
      console.error("Get user game stats error:", error);
      throw new HttpsError(
        "internal",
        error.message || "Failed to get game statistics"
      );
    }
  }
);

/**
 * Cleanup Abandoned Games (Scheduled Function)
 *
 * Runs every 10 minutes to clean up abandoned games.
 * Removes games with no activity for 30 minutes.
 */
export const cleanupAbandonedGames = onSchedule(
  {
    schedule: "every 10 minutes",
    region: "asia-south1",
  },
  async () => {
    const gameService = new GameService();

    try {
      const cleanedCount = await gameService.cleanupAbandonedGames(1800000); // 30 minutes

      if (cleanedCount > 0) {
        console.log(`🧹 Cleaned ${cleanedCount} abandoned games`);
      }
    } catch (error) {
      console.error("Cleanup abandoned games error:", error);
    }
  }
);
