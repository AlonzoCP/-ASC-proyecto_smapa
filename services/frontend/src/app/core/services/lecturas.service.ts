import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../environments/environment';

export interface LecturaBackend {
  id: number;
  medidor_id: number;
  usuario_id: number;
  fecha_lectura: string;
  valor: number;
  consumo: number;
  tipo_lectura: string;
  origen: string;
  imagen?: string | null;
  incidencia?: string | null;
  observacion?: string | null;
  estado_validacion: string;
  es_atipica: boolean;
  medidor?: {
    id: number;
    numero_serie: string;
    cuenta?: {
      numero_cuenta: string;
      cliente?: {
        nombre: string;
        apellido_paterno: string;
      };
    };
  };
}

export interface RegistrarLecturaPayload {
  medidor_id: number;
  valor: number;
  tipo_lectura?: string;
  origen?: string;
  incidencia?: string;
  observacion?: string;
  imagen?: File | null;
}

export interface RegistrarLecturaResponse {
  status: string;
  message: string;
  data: LecturaBackend;
  promedio_historico_m3: number;
}

@Injectable({
  providedIn: 'root',
})
export class LecturasService {
  private readonly http = inject(HttpClient);
  private readonly baseUrl = environment.apiUrl;

  getLecturas(): Observable<{ status: string; data: { data: LecturaBackend[] } | LecturaBackend[] }> {
    return this.http.get<{ status: string; data: any }>(`${this.baseUrl}/lecturas`);
  }

  registrarLectura(payload: RegistrarLecturaPayload): Observable<RegistrarLecturaResponse> {
    const formData = new FormData();
    formData.append('medidor_id', String(payload.medidor_id));
    formData.append('valor', String(payload.valor));
    if (payload.tipo_lectura) formData.append('tipo_lectura', payload.tipo_lectura);
    if (payload.origen) formData.append('origen', payload.origen);
    if (payload.incidencia) formData.append('incidencia', payload.incidencia);
    if (payload.observacion) formData.append('observacion', payload.observacion);
    if (payload.imagen) formData.append('imagen', payload.imagen);

    return this.http.post<RegistrarLecturaResponse>(`${this.baseUrl}/lecturas`, formData);
  }
}
