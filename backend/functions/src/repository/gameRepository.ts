import { db, realtimeDb } from "../config/firebase";
import { Game } from "../models/game";
import { serializeForRealtimeDB } from "../utils/gameHelpers";
import * as admin from "firebase-admin";

/**
 * Repository class for Game data access operations
 * Handles both Realtime Database (active games) and Firestore (game history)
 */
export class GameRepository {
  private firestoreCollection = db.collection("games");
  private realtimeGamesRef = realtimeDb.ref("active_games");

  /**
   * Create active game in Realtime Database
   * @param gameData - Game data to create
   * @returns Created game object
   */
  async createActiveGame(gameData: Partial<Game>): Promise<Game> {
    const now = new Date();
    const game: Game = {
      id: gameData.id!,
      playerX: gameData.playerX!,
      playerO: gameData.playerO!,
      boardState: gameData.boardState || Array(9).fill(""),
      currentTurn: gameData.currentTurn || "X",
      status: "IN_PROGRESS",
      createdAt: now,
      updatedAt: now,
    };

    // Serialize for Realtime DB
    const serializedGame = serializeForRealtimeDB(game);

    await this.realtimeGamesRef.child(game.id).set(serializedGame);

    return game;
  }

  /**
   * Get active game from Realtime Database
   * @param gameId - Game ID to fetch
   * @returns Game object or null if not found
   */
  async getActiveGame(gameId: string): Promise<any | null> {
    const snapshot = await this.realtimeGamesRef.child(gameId).once("value");
    return snapshot.exists() ? snapshot.val() : null;
  }

  /**
   * Update active game in Realtime Database
   * @param gameId - Game ID to update
   * @param updates - Partial game data to update
   * @returns Promise that resolves when update is complete
   */
  async updateActiveGame(gameId: string, updates: Partial<any>): Promise<void> {
    const serializedUpdates = serializeForRealtimeDB({
      ...updates,
      updatedAt: new Date(),
    });

    await this.realtimeGamesRef.child(gameId).update(serializedUpdates);
  }

  /**
   * Remove active game from Realtime Database
   * @param gameId - Game ID to remove
   * @returns Promise that resolves when game is removed
   */
  async removeActiveGame(gameId: string): Promise<void> {
    await this.realtimeGamesRef.child(gameId).remove();
  }

  /**
   * Check if active game exists
   * @param gameId - Game ID to check
   * @returns True if game exists, false otherwise
   */
  async activeGameExists(gameId: string): Promise<boolean> {
    const snapshot = await this.realtimeGamesRef.child(gameId).once("value");
    return snapshot.exists();
  }

  /**
   * Save finished game to Firestore history
   * @param gameData - Complete game data
   * @returns Promise that resolves when game is saved
   */
  async saveToHistory(gameData: any): Promise<void> {
    await this.firestoreCollection.doc(gameData.id).set({
      id: gameData.id,
      playerX: gameData.playerX,
      playerO: gameData.playerO,
      boardState: gameData.boardState,
      currentTurn: gameData.currentTurn,
      status: "FINISHED",
      winner: gameData.winner || null,
      playerXRatingChange: gameData.playerXRatingChange || 0,
      playerORatingChange: gameData.playerORatingChange || 0,
      createdAt: new Date(gameData.createdAt),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }

  /**
   * Finalize game with transaction - atomically update player stats and save game history
   * Ensures data consistency by executing all updates in a single Firestore transaction
   * @param params - Transaction parameters including game data and player updates
   */
  async finalizeGameTransaction(params: {
    gameId: string;
    gameData: any;
    playerX: string;
    playerO: string;
    playerXUpdates: {
      wins: number;
      losses: number;
      draws: number;
      ratingChange: number;
    };
    playerOUpdates: {
      wins: number;
      losses: number;
      draws: number;
      ratingChange: number;
    };
  }): Promise<void> {
    const {
      gameId,
      gameData,
      playerX,
      playerO,
      playerXUpdates,
      playerOUpdates,
    } = params;

    // Run Firestore transaction for atomic updates
    await db.runTransaction(async (transaction) => {
      // References
      const gameRef = db.collection("games").doc(gameId);
      const playerXRef = db.collection("users").doc(playerX);
      const playerORef = db.collection("users").doc(playerO);

      // Read current player data
      const playerXDoc = await transaction.get(playerXRef);
      const playerODoc = await transaction.get(playerORef);

      if (!playerXDoc.exists || !playerODoc.exists) {
        throw new Error("One or both players not found");
      }

      const playerXData = playerXDoc.data();
      const playerOData = playerODoc.data();

      // Prepare game document for history
      const gameDoc = {
        id: gameData.id,
        playerX: gameData.playerX,
        playerO: gameData.playerO,
        boardState: gameData.boardState,
        currentTurn: gameData.currentTurn,
        status: "FINISHED",
        winner: gameData.winner || null,
        playerXRatingChange: gameData.playerXRatingChange || 0,
        playerORatingChange: gameData.playerORatingChange || 0,
        createdAt: new Date(gameData.createdAt),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      };

      // Calculate new player stats
      const newPlayerXStats = {
        wins: (playerXData?.wins || 0) + playerXUpdates.wins,
        losses: (playerXData?.losses || 0) + playerXUpdates.losses,
        draws: (playerXData?.draws || 0) + playerXUpdates.draws,
        rating: (playerXData?.rating || 1000) + playerXUpdates.ratingChange,
        currentGameId: admin.firestore.FieldValue.delete(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      };

      const newPlayerOStats = {
        wins: (playerOData?.wins || 0) + playerOUpdates.wins,
        losses: (playerOData?.losses || 0) + playerOUpdates.losses,
        draws: (playerOData?.draws || 0) + playerOUpdates.draws,
        rating: (playerOData?.rating || 1000) + playerOUpdates.ratingChange,
        currentGameId: admin.firestore.FieldValue.delete(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      };

      // Execute all writes in transaction
      transaction.set(gameRef, gameDoc);
      transaction.update(playerXRef, newPlayerXStats);
      transaction.update(playerORef, newPlayerOStats);

      console.log(`🔄 Transaction completed for game ${gameId}`);
      console.log(
        `  PlayerX: ${playerX} - Rating: ${playerXData?.rating || 1000} → ${
          newPlayerXStats.rating
        } (${playerXUpdates.ratingChange > 0 ? "+" : ""}${
          playerXUpdates.ratingChange
        })`
      );
      console.log(
        `  PlayerO: ${playerO} - Rating: ${playerOData?.rating || 1000} → ${
          newPlayerOStats.rating
        } (${playerOUpdates.ratingChange > 0 ? "+" : ""}${
          playerOUpdates.ratingChange
        })`
      );
    });
  }

  /**
   * Get game from Firestore history
   * @param gameId - Game ID to fetch
   * @returns Game object or null if not found
   */
  async getGameFromHistory(gameId: string): Promise<Game | null> {
    const doc = await this.firestoreCollection.doc(gameId).get();

    if (!doc.exists) {
      return null;
    }

    const data = doc.data()!;
    return {
      id: doc.id,
      ...data,
      createdAt: data.createdAt?.toDate
        ? data.createdAt.toDate()
        : data.createdAt,
      updatedAt: data.updatedAt?.toDate
        ? data.updatedAt.toDate()
        : data.updatedAt,
    } as Game;
  }

  /**
   * Get user's game history from Firestore
   * @param userId - User ID
   * @param limit - Maximum number of games to retrieve
   * @returns Array of games
   */
  async getUserGameHistory(
    userId: string,
    limit: number = 10
  ): Promise<Game[]> {
    const snapshot = await this.firestoreCollection
      .where("playerX", "==", userId)
      .orderBy("createdAt", "desc")
      .limit(limit)
      .get();

    const games: Game[] = snapshot.docs.map((doc) => {
      const data = doc.data();
      return {
        id: doc.id,
        ...data,
        createdAt: data.createdAt?.toDate
          ? data.createdAt.toDate()
          : data.createdAt,
        updatedAt: data.updatedAt?.toDate
          ? data.updatedAt.toDate()
          : data.updatedAt,
      };
    }) as Game[];

    // Also get games where user was playerO
    const snapshot2 = await this.firestoreCollection
      .where("playerO", "==", userId)
      .orderBy("createdAt", "desc")
      .limit(limit)
      .get();

    const games2: Game[] = snapshot2.docs.map((doc) => {
      const data = doc.data();
      return {
        id: doc.id,
        ...data,
        createdAt: data.createdAt?.toDate
          ? data.createdAt.toDate()
          : data.createdAt,
        updatedAt: data.updatedAt?.toDate
          ? data.updatedAt.toDate()
          : data.updatedAt,
      };
    }) as Game[];

    // Combine and sort by createdAt
    const allGames = [...games, ...games2].sort((a, b) => {
      const timeA =
        a.createdAt instanceof Date
          ? a.createdAt.getTime()
          : new Date(a.createdAt).getTime();
      const timeB =
        b.createdAt instanceof Date
          ? b.createdAt.getTime()
          : new Date(b.createdAt).getTime();
      return timeB - timeA;
    });

    return allGames.slice(0, limit);
  }

  /**
   * Clean up abandoned active games (no activity for specified time)
   * @param maxAgeMs - Maximum age in milliseconds
   * @returns Number of games cleaned up
   */
  async cleanupAbandonedGames(maxAgeMs: number): Promise<string[]> {
    const now = Date.now();
    const snapshot = await this.realtimeGamesRef.once("value");
    const abandonedGameIds: string[] = [];

    snapshot.forEach((child) => {
      const game = child.val();
      if (now - game.updatedAt > maxAgeMs) {
        abandonedGameIds.push(child.key!);
      }
      return false;
    });

    // Remove abandoned games
    for (const gameId of abandonedGameIds) {
      await this.removeActiveGame(gameId);
    }

    return abandonedGameIds;
  }

  /**
   * Perform atomic transaction on active game
   * @param gameId - Game ID
   * @param transactionFn - Transaction function that receives current game state
   * @returns Transaction result
   */
  async transactionOnActiveGame(
    gameId: string,
    transactionFn: (currentData: any) => any
  ): Promise<{ committed: boolean; snapshot: any }> {
    console.log("🔧 Starting transaction for game:", gameId);

    try {
      const result = await this.realtimeGamesRef
        .child(gameId)
        .transaction(transactionFn);

      console.log("🔧 Transaction completed:", {
        committed: result.committed,
        hasSnapshot: !!result.snapshot,
      });

      return result;
    } catch (error) {
      console.error("🔧 Transaction error:", error);
      throw error;
    }
  }
}
