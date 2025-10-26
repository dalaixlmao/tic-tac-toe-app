/**
 * Firebase Cloud Functions Entry Point
 *
 * This file exports all Cloud Functions for the application.
 * Functions are organized by feature in their respective controller files.
 */

// Export authentication functions
export * from "./controllers/authController";

// Export matchmaking functions
export * from "./controllers/matchmakingController";

// Export game functions
export * from "./controllers/gameController";

// Export leaderboard functions
export * from "./controllers/leaderboardController";
