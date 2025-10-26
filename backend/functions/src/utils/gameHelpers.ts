import { CellValue } from "../models/cellValue";

/**
 * Check if there's a winner on the board
 * @param boardState - Array of 9 cells representing the game board
 * @returns "X" | "O" if there's a winner, null otherwise
 */
export function checkWinner(boardState: CellValue[]): "X" | "O" | null {
  const winningLines = [
    [0, 1, 2], // Top row
    [3, 4, 5], // Middle row
    [6, 7, 8], // Bottom row
    [0, 3, 6], // Left column
    [1, 4, 7], // Middle column
    [2, 5, 8], // Right column
    [0, 4, 8], // Diagonal top-left to bottom-right
    [2, 4, 6], // Diagonal top-right to bottom-left
  ];

  for (const [a, b, c] of winningLines) {
    if (
      boardState[a] !== "" &&
      boardState[a] === boardState[b] &&
      boardState[a] === boardState[c]
    ) {
      return boardState[a] as "X" | "O";
    }
  }

  return null;
}

/**
 * Check if the game is a draw
 * @param boardState - Array of 9 cells representing the game board
 * @returns True if all cells are filled and no winner, false otherwise
 */
export function isDraw(boardState: CellValue[]): boolean {
  return (
    boardState.every((cell) => cell !== "") && checkWinner(boardState) === null
  );
}

/**
 * Calculate rating change based on game result
 * @param isWinner - Whether the player won
 * @param isDraw - Whether the game was a draw
 * @returns Rating change value (positive or negative)
 */
export function calculateRatingChange(
  isWinner: boolean,
  isDraw: boolean
): number {
  if (isWinner) return 25; // Win: +25 rating
  if (isDraw) return 5; // Draw: +5 rating
  return -15; // Loss: -15 rating
}

/**
 * Generate a unique game ID
 * @returns Unique game ID string
 */
export function generateGameId(): string {
  return `game_${Date.now()}_${Math.random().toString(36).substr(2, 9)}`;
}

/**
 * Serialize object for Realtime Database (convert Dates to timestamps)
 * @param obj - Object to serialize
 * @returns Serialized object with timestamps
 */
export function serializeForRealtimeDB(obj: any): any {
  const serialized: any = {};
  for (const [key, value] of Object.entries(obj)) {
    if (value instanceof Date) {
      serialized[key] = value.getTime();
    } else if (value === null || value === undefined) {
      serialized[key] = null;
    } else if (Array.isArray(value)) {
      serialized[key] = value;
    } else if (typeof value === "object") {
      serialized[key] = serializeForRealtimeDB(value);
    } else {
      serialized[key] = value;
    }
  }
  return serialized;
}

