import z from "zod";

/**
 * Schema for user profile creation request
 * This is called after Firebase Authentication is done on the client side
 */
export const registerRequestSchema = z.object({
  userId: z.string().min(1, "User ID is required"),
  email: z.string().email("Invalid email format"),
  username: z.string().min(3, "Username must be at least 3 characters"),
});

/**
 * Schema for user profile update request
 */
export const updateProfileRequestSchema = z.object({
  username: z
    .string()
    .min(3, "Username must be at least 3 characters")
    .optional(),
  email: z.string().email("Invalid email format").optional(),
});

export type RegisterRequest = z.infer<typeof registerRequestSchema>;
export type UpdateProfileRequest = z.infer<typeof updateProfileRequestSchema>;
