interface MatchMakingQueue {
  id: string;
  userId: string;
  rating: number;
  joinedAt: Date;
  preferences: {
    maxWaitTime: number;
  };
}
