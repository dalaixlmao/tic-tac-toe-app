/**
 * Leaderboard entry interface
 * Represents a user's position in the leaderboard
 */
export interface LeaderboardEntry {
  /** User's unique identifier */
  id: string;
  /** Username for display */
  username: string;
  /** User's current rating */
  rating: number;
  /** Number of games won */
  wins: number;
  /** Number of games lost */
  losses: number;
  /** Number of games drawn */
  draws: number;
  /** Total games played */
  totalGames: number;
  /** Win percentage */
  winPercentage: number;
  /** User's rank in leaderboard */
  rank: number;
  /** Last updated timestamp */
  lastUpdated: Date;
}

/**
 * Pagination parameters for leaderboard queries
 */
export interface LeaderboardPagination {
  /** Number of entries per page */
  limit: number;
  /** Starting position (0-based) */
  offset: number;
  /** Total number of entries available */
  total: number;
  /** Current page number (1-based) */
  currentPage: number;
  /** Total number of pages */
  totalPages: number;
  /** Whether there are more pages */
  hasNextPage: boolean;
  /** Whether there are previous pages */
  hasPreviousPage: boolean;
}

/**
 * Leaderboard response interface
 */
export interface LeaderboardResponse {
  /** Success status */
  success: boolean;
  /** Array of leaderboard entries */
  entries: LeaderboardEntry[];
  /** Pagination information */
  pagination: LeaderboardPagination;
}
