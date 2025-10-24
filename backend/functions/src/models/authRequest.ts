interface EmailAuthRequest {
  email: string;
  password: string;
  username?: string;
}

interface CustomIdAuthRequest {
  customId: string;
  username?: string;
}

interface DeviceAuthRequest {
  deviceId: string;
  username?: string;
}

