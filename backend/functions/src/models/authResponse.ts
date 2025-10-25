import { User } from "./user";

/**
 * Response structure for authentication operations
 */
export interface AuthResponse {
  success: boolean;
  message: string;
  user?: User;
  customToken?: string;
}

/**
 * Response structure for login operations
 */
export interface LoginResponse {
  success: boolean;
  message: string;
  user?: User;
  customToken?: string;
}

/**
 * Response structure for registration operations
 */
export interface RegisterResponse {
  success: boolean;
  message: string;
  user?: User;
  customToken?: string;
}
