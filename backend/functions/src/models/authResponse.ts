interface AuthResponse {
  success: boolean;
  userId: string;
  username: string;
  message?: string;
  profile?: UserProfile;
}

