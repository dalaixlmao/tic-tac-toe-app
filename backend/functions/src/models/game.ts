type Game = {
  id: string;
  playerX: string;
  playerO: string;
  playerXRating: number;
  playerORating: number;
  board: GameSymbol[][];
  currentTurn: GameSymbol;
  moveCount: number;
  status: GameStatus;
  result: GameResult;
  startedAt: Date;
  turnDeadline: Date;
  moveHistory: Move[];
  version: number;
  winner?: string;
  lastMoveAt?: Date;
  completedAt?: Date;
};
