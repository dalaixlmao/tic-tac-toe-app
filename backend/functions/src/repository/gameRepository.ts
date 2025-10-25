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
      createdAt: new Date(gameData.createdAt),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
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

    return { id: doc.id, ...doc.data() } as Game;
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

    const games: Game[] = snapshot.docs.map((doc) => ({
      id: doc.id,
      ...doc.data(),
    })) as Game[];

    // Also get games where user was playerO
    const snapshot2 = await this.firestoreCollection
      .where("playerO", "==", userId)
      .orderBy("createdAt", "desc")
      .limit(limit)
      .get();

    const games2: Game[] = snapshot2.docs.map((doc) => ({
      id: doc.id,
      ...doc.data(),
    })) as Game[];

    // Combine and sort by createdAt
    const allGames = [...games, ...games2].sort((a, b) => {
      return b.createdAt.getTime() - a.createdAt.getTime();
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
