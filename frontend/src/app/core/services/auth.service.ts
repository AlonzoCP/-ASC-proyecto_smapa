import { Injectable, inject, signal, computed } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable, tap, catchError, of } from 'rxjs';
import { environment } from '../../../environments/environment';
import { AuthResponse, User, UserPortal } from '../models/user.model';

const TOKEN_KEY = 'smapa_auth_token';
const USER_KEY = 'smapa_auth_user';

@Injectable({
  providedIn: 'root',
})
export class AuthService {
  private readonly http = inject(HttpClient);
  private readonly baseUrl = environment.apiUrl;

  readonly token = signal<string | null>(this.getStoredToken());
  readonly currentUser = signal<User | null>(this.getStoredUser());

  readonly isAuthenticated = computed(() => !!this.token() && !!this.currentUser());
  readonly role = computed(() => this.currentUser()?.rol ?? null);
  readonly portal = computed<UserPortal | null>(() => {
    const user = this.currentUser();
    if (!user) return null;
    return user.portal ?? (user.rol === 'Cliente' ? 'sucursal_virtual' : 'gestion_interna');
  });
  readonly userFullName = computed(() => {
    const u = this.currentUser();
    return u ? `${u.nombre} ${u.apellido}` : 'Invitado';
  });

  private getStoredToken(): string | null {
    try {
      return localStorage.getItem(TOKEN_KEY);
    } catch {
      return null;
    }
  }

  private getStoredUser(): User | null {
    try {
      const raw = localStorage.getItem(USER_KEY);
      return raw ? JSON.parse(raw) : null;
    } catch {
      return null;
    }
  }

  loginInternal(credentials: { email: string; password: string }): Observable<AuthResponse> {
    return this.http.post<AuthResponse>(`${this.baseUrl}/auth/interno/login`, credentials).pipe(
      tap((res) => {
        if (res.access_token && res.user) {
          this.setSession(res.access_token, res.user);
        }
      })
    );
  }

  loginClient(credentials: { identificador: string; password: string }): Observable<AuthResponse> {
    return this.http.post<AuthResponse>(`${this.baseUrl}/auth/cliente/login`, credentials).pipe(
      tap((res) => {
        if (res.access_token && res.user) {
          this.setSession(res.access_token, res.user);
        }
      })
    );
  }

  updateProfile(payload: Record<string, string>): Observable<{ status: string; message: string; data: User }> {
    const endpoint = this.portal() === 'sucursal_virtual' ? '/cliente/perfil' : '/interno/perfil';
    return this.http.put<{ status: string; message: string; data: User }>(`${this.baseUrl}${endpoint}`, payload).pipe(
      tap((res) => {
        if (res.data) {
          const current = this.currentUser();
          this.currentUser.set({ ...current, ...res.data } as User);
          localStorage.setItem(USER_KEY, JSON.stringify(this.currentUser()));
        }
      })
    );
  }

  canAccessPortal(portal: UserPortal): boolean {
    return this.isAuthenticated() && this.portal() === portal;
  }

  logout(): Observable<any> {
    const currentToken = this.token();
    if (!currentToken) {
      this.clearSession();
      return of(null);
    }

    return this.http.post(`${this.baseUrl}/logout`, {}).pipe(
      tap(() => this.clearSession()),
      catchError(() => {
        this.clearSession();
        return of(null);
      })
    );
  }

  fetchProfile(): Observable<User> {
    return this.http.get<User>(`${this.baseUrl}/me`).pipe(
      tap((user) => {
        this.currentUser.set(user);
        localStorage.setItem(USER_KEY, JSON.stringify(user));
      })
    );
  }

  setSession(token: string, user: User): void {
    this.token.set(token);
    this.currentUser.set(user);
    try {
      localStorage.setItem(TOKEN_KEY, token);
      localStorage.setItem(USER_KEY, JSON.stringify(user));
    } catch (e) {
      console.error('Error guardando sesión en localStorage', e);
    }
  }

  clearSession(): void {
    this.token.set(null);
    this.currentUser.set(null);
    try {
      localStorage.removeItem(TOKEN_KEY);
      localStorage.removeItem(USER_KEY);
    } catch (e) {
      console.error('Error limpiando sesión en localStorage', e);
    }
  }
}
