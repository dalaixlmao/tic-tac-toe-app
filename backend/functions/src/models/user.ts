interface User {
  id: string;
  email: string;
  username: string;
  passwordHash: string;
  rating: number;
  gamesPlayed: number;
  wins: number;
  losses: number;
  draws: number;
  createdAt: Date;
  updatedAt: Date;
  lastActive?: Date;
}
