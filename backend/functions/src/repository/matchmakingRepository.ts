import { realtimeDb } from "../config/firebase";

/**
 * Repository class for Matchmaking Queue data access operations
 * Handles all Realtime Database interactions for matchmaking
 */
export class MatchmakingRepository {
  private queueRef = realtimeDb.ref("matchmaking_queue");
  private resultsRef = realtimeDb.ref("matchmaking_results");

  /**
   * Add user to matchmaking queue
   * @param userId - User ID
   * @param username - Username for display
   * @param rating - User's rating for matchmaking
   * @returns Promise that resolves when user is added
   */
  async addToQueue(
    userId: string,
    username: string,
    rating: number
  ): Promise<void> {
    const queueEntry = {
      userId,
      username,
      rating,
      createdAt: Date.now(),
    };

    await this.queueRef.child(userId).set(queueEntry);
  }

  /**
   * Remove user from matchmaking queue
   * @param userId - User ID to remove
   * @returns Promise that resolves when user is removed
   */
  async removeFromQueue(userId: string): Promise<void> {
    await this.queueRef.child(userId).remove();
  }

  /**
   * Check if user is in queue
   * @param userId - User ID to check
   * @returns True if user is in queue, false otherwise
   */
  async isInQueue(userId: string): Promise<boolean> {
    const snapshot = await this.queueRef.child(userId).once("value");
    return snapshot.exists();
  }

  /**
   * Get user's queue entry
   * @param userId - User ID
   * @returns Queue entry or null if not found
   */
  async getQueueEntry(userId: string): Promise<any | null> {
    const snapshot = await this.queueRef.child(userId).once("value");
    return snapshot.exists() ? snapshot.val() : null;
  }

  /**
   * Get all players in queue
   * @param limit - Maximum number of players to retrieve
   * @returns Array of queue entries
   */
  async getAllInQueue(limit: number = 10): Promise<any[]> {
    const snapshot = await this.queueRef
      .orderByChild("createdAt")
      .limitToFirst(limit)
      .once("value");

    const players: any[] = [];
    snapshot.forEach((child) => {
      players.push({ key: child.key, ...child.val() });
      return false;
    });

    return players;
  }

  /**
   * Get queue size
   * @returns Number of players in queue
   */
  async getQueueSize(): Promise<number> {
    const snapshot = await this.queueRef.once("value");
    return snapshot.numChildren();
  }

  /**
   * Get user's position in queue
   * @param userId - User ID
   * @returns Position (0-indexed) or -1 if not in queue
   */
  async getQueuePosition(userId: string): Promise<number> {
    const snapshot = await this.queueRef
      .orderByChild("createdAt")
      .once("value");

    let position = 0;
    let found = false;

    snapshot.forEach((child) => {
      if (child.key === userId) {
        found = true;
        return true; // break
      }
      position++;
      return false;
    });

    return found ? position : -1;
  }

  /**
   * Set matchmaking result for user
   * @param userId - User ID
   * @param result - Result object with status and game info
   * @returns Promise that resolves when result is set
   */
  async setMatchResult(userId: string, result: any): Promise<void> {
    await this.resultsRef.child(userId).set({
      ...result,
      timestamp: Date.now(),
    });
  }

  /**
   * Clear matchmaking result for user
   * @param userId - User ID
   * @returns Promise that resolves when result is cleared
   */
  async clearMatchResult(userId: string): Promise<void> {
    await this.resultsRef.child(userId).remove();
  }

  /**
   * Initialize searching status for user
   * @param userId - User ID
   * @returns Promise that resolves when status is set
   */
  async initializeSearching(userId: string): Promise<void> {
    await this.resultsRef.child(userId).set({
      status: "searching",
      timestamp: Date.now(),
    });
  }

  /**
   * Remove multiple users from queue (batch operation)
   * @param userIds - Array of user IDs to remove
   * @returns Promise that resolves when all users are removed
   */
  async removeMultipleFromQueue(userIds: string[]): Promise<void> {
    const updates: any = {};
    userIds.forEach((userId) => {
      updates[`matchmaking_queue/${userId}`] = null;
    });
    await realtimeDb.ref().update(updates);
  }

  /**
   * Clean up stale queue entries (older than specified time)
   * @param maxAgeMs - Maximum age in milliseconds
   * @returns Number of entries cleaned up
   */
  async cleanupStaleEntries(maxAgeMs: number): Promise<number> {
    const now = Date.now();
    const snapshot = await this.queueRef.once("value");
    const staleUsers: string[] = [];

    snapshot.forEach((child) => {
      const entry = child.val();
      if (now - entry.createdAt > maxAgeMs) {
        staleUsers.push(child.key!);
      }
      return false;
    });

    if (staleUsers.length > 0) {
      await this.removeMultipleFromQueue(staleUsers);
    }

    return staleUsers.length;
  }
}
