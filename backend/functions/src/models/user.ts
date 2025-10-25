import z from "zod";

const userSchema = z.object({
  id: z.string(),
  email: z.email(),
  username: z.string(),
  rating: z.number().default(0),
  wins: z.number().default(0),
  losses: z.number().default(0),
  draws: z.number().default(0),
  currentGameId: z.string().optional(),
  createdAt: z.date().default(new Date()),
  updatedAt: z.date().default(new Date()),
});

export type User = z.infer<typeof userSchema>;
export { userSchema };
