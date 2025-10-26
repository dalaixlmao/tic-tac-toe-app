import { z } from "zod";
import { cellValueSchema } from "./cellValue";

const gameSchema = z.object({
  id: z.string(),
  playerX: z.string(),
  playerO: z.string(),
  boardState: z.array(cellValueSchema).length(9).default(Array(9).fill("")),
  currentTurn: z.enum(["X", "O"]),
  status: z.enum(["IN_PROGRESS", "FINISHED"]),
  winner: z.string().optional(),
  playerXRatingChange: z.number().optional(),
  playerORatingChange: z.number().optional(),
  createdAt: z.date(),
  updatedAt: z.date(),
});

export type Game = z.infer<typeof gameSchema>;
export { gameSchema };
