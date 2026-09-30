import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../environments/environment';

export type PersonalRole = 'Administrador' | 'Trabajador';

export interface PersonalBackend {
  id: number;
  nombre: string;
  apellido: string;
  email: string;
  rol: PersonalRole;
  departamento: string;
  estado: boolean;
  ultimo_acceso?: string | null;
}

export interface PersonalPayload {
  nombre: string;
  apellido: string;
  email: string;
  password?: string;
  rol: PersonalRole;
  departamento: string;
  estado?: boolean;
}

@Injectable({ providedIn: 'root' })
export class PersonalService {
  private readonly http = inject(HttpClient);
  private readonly baseUrl = environment.apiUrl;
  private readonly endpoint = `${this.baseUrl}/interno/personal`;

  listar(search = '', rol = ''): Observable<{ status: string; data: { data: PersonalBackend[] } }> {
    let params = new HttpParams();
    if (search.trim()) params = params.set('search', search.trim());
    if (rol) params = params.set('rol', rol);
    return this.http.get<{ status: string; data: { data: PersonalBackend[] } }>(this.endpoint, { params });
  }

  crear(payload: PersonalPayload): Observable<{ status: string; message: string; data: PersonalBackend }> {
    return this.http.post<{ status: string; message: string; data: PersonalBackend }>(this.endpoint, payload);
  }

  actualizar(id: number, payload: PersonalPayload): Observable<{ status: string; message: string; data: PersonalBackend }> {
    return this.http.put<{ status: string; message: string; data: PersonalBackend }>(`${this.endpoint}/${id}`, payload);
  }

  cambiarEstado(id: number): Observable<{ status: string; message: string; data: PersonalBackend }> {
    return this.http.patch<{ status: string; message: string; data: PersonalBackend }>(`${this.endpoint}/${id}/estado`, {});
  }
}
