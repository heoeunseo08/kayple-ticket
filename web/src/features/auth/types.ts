export interface User { id: string; username: string; name: string; phone: string; createdAt: string }
export interface AuthResponse {
  user: User; accessToken: string; refreshToken: string; expiresIn: number; refreshExpiresIn: number;
}
