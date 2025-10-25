import { MatchmakingRepository } from "../repository/matchmakingRepository";
import { UserRepository } from "../repository/userRepository";
import { GameRepository } from "../repository/gameRepository";
import { generateGameId } from "../utils/gameHelpers";
import { Game } from "../models/game";

/**
 * Service class for Matchmaking business logic
 * Handles matchmaking queue operations and player matching
 */
export class MatchmakingService {
  private matchmakingRepository: MatchmakingRepository;
  private userRepository: UserRepository;
  private gameRepository: GameRepository;

  constructor() {
    this.matchmakingRepository = new MatchmakingRepository();
    this.userRepository = new UserRepository();
    this.gameRepository = new GameRepository();
  }

  /**
   * Add user to matchmaking queue
   * @param userId - User ID
   * @returns Queue status and position
   */
  async joinQueue(userId: string): Promise<any> {
    // 1. Get user data
    const user = await this.userRepository.getUserById(userId);
    if (!user) {
      throw new Error("User not found");
    }

    // 2. Check if user already has an active game
    if (user.currentGameId) {
      const gameExists = await this.gameRepository.activeGameExists(
        user.currentGameId
      );
      if (gameExists) {
        return {
          status: "already_in_game",
          gameId: user.currentGameId,
          message: "You are already in an active game",
        };
      } else {
        // Clean up stale gameId
        await this.userRepository.updateUser(userId, {
          currentGameId: undefined,
        });
      }
    }

    // 3. Check if already in queue
    const isInQueue = await this.matchmakingRepository.isInQueue(userId);
    if (isInQueue) {
      const position = await this.matchmakingRepository.getQueuePosition(
        userId
      );
      const queueSize = await this.matchmakingRepository.getQueueSize();

      return {
        status: "already_in_queue",
        queuePosition: position + 1,
        queueSize,
        message: "You are already in the matchmaking queue",
      };
    }

    // 4. Add to queue
    await this.matchmakingRepository.addToQueue(
      userId,
      user.username,
      user.rating
    );

    // 5. Initialize searching status
    await this.matchmakingRepository.initializeSearching(userId);

    // 6. Get queue position
    const position = await this.matchmakingRepository.getQueuePosition(userId);
    const queueSize = await this.matchmakingRepository.getQueueSize();

    return {
      status: "searching",
      queuePosition: position + 1,
      queueSize,
      estimatedWaitSeconds: Math.ceil(queueSize / 2) * 3,
      listenPath: `matchmaking_results/${userId}`,
    };
  }

  /**
   * Remove user from matchmaking queue
   * @param userId - User ID
   * @returns Success status
   */
  async leaveQueue(userId: string): Promise<any> {
    await this.matchmakingRepository.removeFromQueue(userId);
    await this.matchmakingRepository.clearMatchResult(userId);

    return {
      status: "left",
      message: "Successfully left matchmaking queue",
    };
  }

  /**
   * Find and create matches for players in queue
   * @returns Array of created match IDs
   */
  async findMatches(): Promise<string[]> {
    // Get players in queue
    const players = await this.matchmakingRepository.getAllInQueue(20);

    if (players.length < 2) {
      return [];
    }

    // Find best matches
    const matches = this.findBestMatches(players);

    if (matches.length === 0) {
      return [];
    }

    // Create matches
    const gameIds: string[] = [];
    for (const [player1, player2] of matches) {
      const gameId = await this.createMatch(player1, player2);
      if (gameId) {
        gameIds.push(gameId);
      }
    }

    return gameIds;
  }

  /**
   * Find best player matches based on rating and wait time
   * @param players - Array of players in queue
   * @returns Array of player pairs to match
   */
  private findBestMatches(players: any[]): [any, any][] {
    const matches: [any, any][] = [];
    const matched = new Set<string>();

    // Sort by wait time with rating consideration
    const sorted = players.sort((a, b) => {
      const waitDiff = a.createdAt - b.createdAt;
      const ratingDiff = Math.abs(a.rating - 1500) - Math.abs(b.rating - 1500);
      return waitDiff * 0.7 + ratingDiff * 0.3;
    });

    for (let i = 0; i < sorted.length; i++) {
      if (matched.has(sorted[i].key)) continue;

      for (let j = i + 1; j < sorted.length; j++) {
        if (matched.has(sorted[j].key)) continue;

        const ratingDiff = Math.abs(sorted[i].rating - sorted[j].rating);
        const waitTime = Date.now() - sorted[i].createdAt;

        // Match if rating difference < 200 OR wait time > 30 seconds
        if (ratingDiff < 200 || waitTime > 30000) {
          matches.push([sorted[i], sorted[j]]);
          matched.add(sorted[i].key);
          matched.add(sorted[j].key);
          break;
        }
      }
    }

    return matches;
  }

  /**
   * Create a match between two players
   * @param player1 - First player
   * @param player2 - Second player
   * @returns Game ID if successful, null otherwise
   */
  private async createMatch(
    player1: any,
    player2: any
  ): Promise<string | null> {
    const gameId = generateGameId();

    try {
      // Check if players are still available
      const [p1InQueue, p2InQueue] = await Promise.all([
        this.matchmakingRepository.isInQueue(player1.userId),
        this.matchmakingRepository.isInQueue(player2.userId),
      ]);

      if (!p1InQueue || !p2InQueue) {
        console.log("One or both players no longer in queue");
        return null;
      }

      // Randomly assign X and O
      const isPlayer1X = Math.random() < 0.5;
      const playerXId = isPlayer1X ? player1.userId : player2.userId;
      const playerOId = isPlayer1X ? player2.userId : player1.userId;

      // Create game in Realtime DB
      const game: Partial<Game> = {
        id: gameId,
        playerX: playerXId,
        playerO: playerOId,
        boardState: Array(9).fill(""),
        currentTurn: "X",
      };

      await this.gameRepository.createActiveGame(game);

      // Set match results for both players
      await Promise.all([
        this.matchmakingRepository.setMatchResult(player1.userId, {
          status: "matched",
          gameId,
          opponentId: player2.userId,
          opponentUsername: player2.username,
          symbol: isPlayer1X ? "X" : "O",
        }),
        this.matchmakingRepository.setMatchResult(player2.userId, {
          status: "matched",
          gameId,
          opponentId: player1.userId,
          opponentUsername: player1.username,
          symbol: isPlayer1X ? "O" : "X",
        }),
      ]);

      // Remove from queue
      await this.matchmakingRepository.removeMultipleFromQueue([
        player1.userId,
        player2.userId,
      ]);

      // Update Firestore users with currentGameId
      await Promise.all([
        this.userRepository.updateUser(player1.userId, {
          currentGameId: gameId,
        }),
        this.userRepository.updateUser(player2.userId, {
          currentGameId: gameId,
        }),
      ]);

      console.log(
        `✅ Match created: ${player1.username} vs ${player2.username} (${gameId})`
      );

      return gameId;
    } catch (error) {
      console.error("Create match error:", error);
      return null;
    }
  }

  /**
   * Clean up stale queue entries
   * @param maxAgeMs - Maximum age in milliseconds (default: 5 minutes)
   * @returns Number of entries cleaned up
   */
  async cleanupStaleQueue(maxAgeMs: number = 300000): Promise<number> {
    return await this.matchmakingRepository.cleanupStaleEntries(maxAgeMs);
  }

  /**
   * Get queue statistics
   * @returns Queue statistics
   */
  async getQueueStats(): Promise<any> {
    const queueSize = await this.matchmakingRepository.getQueueSize();
    const players = await this.matchmakingRepository.getAllInQueue(100);

    const avgRating =
      players.length > 0
        ? players.reduce((sum, p) => sum + p.rating, 0) / players.length
        : 0;

    const avgWaitTime =
      players.length > 0
        ? players.reduce((sum, p) => sum + (Date.now() - p.createdAt), 0) /
          players.length
        : 0;

    return {
      queueSize,
      averageRating: Math.round(avgRating),
      averageWaitTimeMs: Math.round(avgWaitTime),
      averageWaitTimeSeconds: Math.round(avgWaitTime / 1000),
    };
  }
}
