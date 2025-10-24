interface Move {
  playerId: string;
  symbol: GameSymbol;
  row: number;
  col: number;
  timestamp: Date;
  moveNumber: number;
}
