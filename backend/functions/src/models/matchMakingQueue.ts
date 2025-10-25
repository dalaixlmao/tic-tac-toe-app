import z from "zod";

const matchmakingQueueSchema = z.object({
  userId: z.string(),
  rating: z.number(),
  createdAt: z.date().default(new Date()),
});

export type MatchmakingQueue = z.infer<typeof matchmakingQueueSchema>;
export { matchmakingQueueSchema };
