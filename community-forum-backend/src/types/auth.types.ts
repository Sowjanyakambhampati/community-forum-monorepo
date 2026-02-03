export interface JwtPayload {
  userId: string;
  email: string;
  role: string;
}

export interface AuthUser {
  id: string;
  email: string;
  role: string;
  neighborhood_id: string | null;
  is_verified: boolean;
  is_active: boolean;
}
