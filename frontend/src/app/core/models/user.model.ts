export type UserRole = 'Administrador' | 'Trabajador' | 'Cliente';

export interface User {
  id: number;
  nombre: string;
  apellido: string;
  email: string;
  rol: UserRole;
  departamento?: string | null;
  estado?: boolean;
  ultimo_acceso?: string;
}

export interface AuthResponse {
  status: string;
  message: string;
  access_token: string;
  token_type: string;
  user: User;
}
