import { GameRepository } from "../repository/gameRepository";
import { UserRepository } from "../repository/userRepository";
import {
  checkWinner,
  isDraw,
  calculateRatingChange,
} from "../utils/gameHelpers";
import * as admin from "firebase-admin";

/**
 * Service class for Game business logic
 * Handles game operations and state management
 */
export class GameService {
  private gameRepository: GameRepository;
  private userRepository: UserRepository;

  constructor() {
    this.gameRepository = new GameRepository();
    this.userRepository = new UserRepository();
  }

  /**
   * Make a move in the game
   * @param gameId - Game ID
   * @param userId - User ID making the move
   * @param position - Board position (0-8)
   * @returns Updated game state
   */
  async makeMove(
    gameId: string,
    userId: string,
    position: number
  ): Promise<any> {
    // Validate position
    if (position < 0 || position > 8) {
      throw new Error("Invalid board position. Must be between 0 and 8.");
    }

    // First, get the game to check state before transaction
    const currentGame = await this.gameRepository.getActiveGame(gameId);

    console.log("🎮 makeMove Debug:", {
      gameId,
      userId,
      position,
      currentGame: currentGame
        ? {
            playerX: currentGame.playerX,
            playerO: currentGame.playerO,
            currentTurn: currentGame.currentTurn,
            status: currentGame.status,
            boardState: currentGame.boardState,
          }
        : null,
    });

    // Validate game exists
    if (!currentGame) {
      throw new Error("Game not found or has been deleted");
    }

    // Validate game status
    if (currentGame.status !== "IN_PROGRESS") {
      throw new Error(
        `Game is not in progress (status: ${currentGame.status})`
      );
    }

    // Determine player's symbol
    let playerSymbol: "X" | "O";
    if (currentGame.playerX === userId) {
      playerSymbol = "X";
    } else if (currentGame.playerO === userId) {
      playerSymbol = "O";
    } else {
      throw new Error("You are not a player in this game");
    }

    console.log("✅ Player symbol determined:", playerSymbol);
    console.log("🎯 Current turn:", currentGame.currentTurn);

    // Check if it's player's turn
    if (currentGame.currentTurn !== playerSymbol) {
      throw new Error(
        `Not your turn (current turn: ${currentGame.currentTurn}, your symbol: ${playerSymbol})`
      );
    }

    // Check if position is empty
    if (currentGame.boardState[position] !== "") {
      throw new Error(`Position ${position} is already occupied`);
    }

    console.log("✅ All validations passed, making move");

    // Make the move
    const updatedBoardState = [...currentGame.boardState];
    updatedBoardState[position] = playerSymbol;

    // Check for winner or draw
    const winner = checkWinner(updatedBoardState);
    const isDrawResult = !winner && isDraw(updatedBoardState);

    let updatedGame: any = {
      ...currentGame,
      boardState: updatedBoardState,
      updatedAt: Date.now(),
    };

    if (winner) {
      updatedGame.status = "FINISHED";
      updatedGame.winner = currentGame[`player${winner}`]; // Convert 'X' -> playerX userId
    } else if (isDrawResult) {
      updatedGame.status = "FINISHED";
      // winner remains undefined for draw
    } else {
      // Switch turn
      updatedGame.currentTurn = playerSymbol === "X" ? "O" : "X";
    }

    console.log("📝 Updating game with:", {
      boardState: updatedGame.boardState,
      currentTurn: updatedGame.currentTurn,
      status: updatedGame.status,
    });

    // Update the game in Realtime Database
    await this.gameRepository.updateActiveGame(gameId, updatedGame);

    // If game finished, update player stats and save to Firestore
    if (updatedGame.status === "FINISHED") {
      await this.finalizeGame(updatedGame);
    }

    return {
      success: true,
      game: updatedGame,
    };
  }

  /**
   * Get active game state
   * @param gameId - Game ID
   * @param userId - User ID requesting the game (for authorization)
   * @returns Game state
   */
  async getGame(gameId: string, userId: string): Promise<any> {
    const game = await this.gameRepository.getActiveGame(gameId);

    if (!game) {
      throw new Error("Game not found");
    }

    // Check if user is a player in this game
    if (game.playerX !== userId && game.playerO !== userId) {
      throw new Error("You are not a player in this game");
    }

    return game;
  }

  /**
   * Forfeit/resign from game
   * @param gameId - Game ID
   * @param userId - User ID forfeiting
   * @returns Updated game state
   */
  async forfeitGame(gameId: string, userId: string): Promise<any> {
    const game = await this.gameRepository.getActiveGame(gameId);

    if (!game) {
      throw new Error("Game not found");
    }

    if (game.status !== "IN_PROGRESS") {
      throw new Error("Game is already finished");
    }

    // Determine winner (opponent)
    let winner: string;
    if (game.playerX === userId) {
      winner = game.playerO;
    } else if (game.playerO === userId) {
      winner = game.playerX;
    } else {
      throw new Error("You are not a player in this game");
    }

    // Update game
    await this.gameRepository.updateActiveGame(gameId, {
      status: "FINISHED",
      winner,
    });

    const updatedGame = await this.gameRepository.getActiveGame(gameId);

    // Finalize game
    await this.finalizeGame(updatedGame);

    return {
      success: true,
      game: updatedGame,
      message: "Game forfeited",
    };
  }

  /**
   * Finalize game - update player stats and save to history
   * @param game - Game data
   */
  private async finalizeGame(game: any): Promise<void> {
    const { id, playerX, playerO, winner } = game;

    console.log(`🏁 Finalizing game ${id}`);

    // Determine game outcome for each player
    const isXWinner = winner === playerX;
    const isOWinner = winner === playerO;
    const isDrawResult = !winner;

    // Update player X stats
    await this.userRepository.updateUser(playerX, {
      wins: isXWinner ? admin.firestore.FieldValue.increment(1) : undefined,
      losses: isOWinner ? admin.firestore.FieldValue.increment(1) : undefined,
      draws: isDrawResult ? admin.firestore.FieldValue.increment(1) : undefined,
      rating: admin.firestore.FieldValue.increment(
        calculateRatingChange(isXWinner, isDrawResult)
      ),
      currentGameId: undefined,
    } as any);

    // Update player O stats
    await this.userRepository.updateUser(playerO, {
      wins: isOWinner ? admin.firestore.FieldValue.increment(1) : undefined,
      losses: isXWinner ? admin.firestore.FieldValue.increment(1) : undefined,
      draws: isDrawResult ? admin.firestore.FieldValue.increment(1) : undefined,
      rating: admin.firestore.FieldValue.increment(
        calculateRatingChange(isOWinner, isDrawResult)
      ),
      currentGameId: undefined,
    } as any);

    // Save to Firestore history
    await this.gameRepository.saveToHistory(game);

    // Schedule cleanup of active game (10 seconds delay)
    setTimeout(async () => {
      await this.gameRepository.removeActiveGame(id);
      console.log(`🧹 Cleaned up game ${id} from active games`);
    }, 10000);

    console.log(`✅ Game ${id} finalized`);
  }

  /**
   * Get user's game history
   * @param userId - User ID
   * @param limit - Maximum number of games to retrieve
   * @returns Array of games
   */
  async getUserGameHistory(userId: string, limit: number = 10): Promise<any> {
    const games = await this.gameRepository.getUserGameHistory(userId, limit);

    return games.map((game) => ({
      id: game.id,
      playerX: game.playerX,
      playerO: game.playerO,
      boardState: game.boardState,
      status: game.status,
      winner: game.winner,
      createdAt: game.createdAt,
      updatedAt: game.updatedAt,
      isWinner: game.winner === userId,
      isDraw: !game.winner,
    }));
  }

  /**
   * Clean up abandoned games
   * @param maxAgeMs - Maximum age in milliseconds (default: 30 minutes)
   * @returns Number of games cleaned up
   */
  async cleanupAbandonedGames(maxAgeMs: number = 1800000): Promise<number> {
    const abandonedGameIds = await this.gameRepository.cleanupAbandonedGames(
      maxAgeMs
    );

    // Clear currentGameId for affected players
    for (const gameId of abandonedGameIds) {
      // Get game data before it was removed
      const game = await this.gameRepository.getActiveGame(gameId);
      if (game) {
        await Promise.all([
          this.userRepository.updateUser(game.playerX, {
            currentGameId: undefined,
          }),
          this.userRepository.updateUser(game.playerO, {
            currentGameId: undefined,
          }),
        ]);
      }
    }

    return abandonedGameIds.length;
  }

  /**
   * Get game statistics for a user
   * @param userId - User ID
   * @returns Game statistics
   */
  async getUserGameStats(userId: string): Promise<any> {
    const user = await this.userRepository.getUserById(userId);

    if (!user) {
      throw new Error("User not found");
    }

    const totalGames = user.wins + user.losses + user.draws;
    const winRate = totalGames > 0 ? (user.wins / totalGames) * 100 : 0;

    return {
      userId: user.id,
      username: user.username,
      rating: user.rating,
      wins: user.wins,
      losses: user.losses,
      draws: user.draws,
      totalGames,
      winRate: Math.round(winRate * 100) / 100,
      currentGameId: user.currentGameId,
    };
  }
}
