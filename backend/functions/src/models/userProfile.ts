interface UserProfile {
  userId: string;
  username: string;
  displayName: string;
  email?: string;
  rating: number;
  gamesPlayed: number;
  wins: number;
  losses: number;
  draws: number;
  createdAt: number;
  updatedAt: number;
  lastActive: number;
}

