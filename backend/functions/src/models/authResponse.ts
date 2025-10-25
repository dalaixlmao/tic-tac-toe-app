import { User } from "./user";

/**
 * Response structure for user profile operations
 */
export interface AuthResponse {
  success: boolean;
  message: string;
  user?: User;
}

/**
 * Response structure for profile creation operations
 */
export interface RegisterResponse {
  success: boolean;
  message: string;
  user?: User;
}
