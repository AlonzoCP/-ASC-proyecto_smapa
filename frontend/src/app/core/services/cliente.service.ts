import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../environments/environment';

export interface ClienteBackend {
  id: number;
  rut: string;
  nombre: string;
  apellido_paterno: string;
  apellido_materno: string;
  email: string;
  telefono: string;
  direccion: string;
  comuna: string;
  estado: boolean;
  cuentas?: CuentaBackend[];
}

export interface MedidorBackend {
  id: number;
  cuenta_id: number;
  numero_serie: string;
  marca: string;
  modelo: string;
  tipo: string;
  estado: string;
  fecha_instalacion: string;
  fecha_ultima_calibracion?: string;
  lectura_inicial: number;
  lectura_actual: number;
  lecturas?: any[];
}

export interface CuentaBackend {
  id: number;
  cliente_id: number;
  numero_cuenta: string;
  direccion_servicio: string;
  comuna: string;
  tipo_servicio: string;
  saldo_actual: number;
  saldo_vencido: number;
  estado: string;
  fecha_alta: string;
  fecha_baja?: string;
  cliente?: ClienteBackend;
  medidor?: MedidorBackend;
  facturas?: any[];
  pagos?: any[];
}

export interface VerificarClienteResponse {
  status: string;
  verified: boolean;
  message: string;
  cliente: ClienteBackend;
  cuenta_asociada?: CuentaBackend;
  detalle_verificacion: {
    rut: { ingresado: string; registrado: string; valido: boolean };
    nombre: { ingresado: string; registrado: string; valido: boolean };
    direccion: { ingresado: string; registrado: string; valido: boolean };
  };
}

export interface EnrolamientoPayload {
  rut: string;
  nombre: string;
  apellido_paterno: string;
  apellido_materno: string;
  email: string;
  password: string;
  password_confirmation: string;
  telefono: string;
  direccion: string;
  comuna: string;
  direccion_servicio: string;
  comuna_servicio: string;
  tipo_servicio: 'Residencial' | 'Comercial' | 'Industrial';
  numero_factibilidad: string;
  proyecto_aprobado: string;
  numero_aprobacion: string;
  fecha_aprobacion: string;
  observacion_enrolamiento?: string;
  numero_serie: string;
  marca: string;
  modelo: string;
  tipo_medidor: string;
  fecha_instalacion: string;
  lectura_inicial: number;
}

@Injectable({
  providedIn: 'root',
})
export class ClienteService {
  private readonly http = inject(HttpClient);
  private readonly baseUrl = environment.apiUrl;

  buscar(termino: string): Observable<{ status: string; data: ClienteBackend[] }> {
    const params = new HttpParams().set('termino', termino);
    return this.http.get<{ status: string; data: ClienteBackend[] }>(`${this.baseUrl}/clientes/buscar`, { params });
  }

  listar(): Observable<{ status: string; data: { data: ClienteBackend[] } }> {
    return this.http.get<{ status: string; data: { data: ClienteBackend[] } }>(`${this.baseUrl}/clientes`);
  }

  actualizar(id: number, payload: Partial<ClienteBackend>): Observable<{ status: string; message: string; data: ClienteBackend }> {
    return this.http.put<{ status: string; message: string; data: ClienteBackend }>(`${this.baseUrl}/clientes/${id}`, payload);
  }

  actualizarDetallado(id: number, payload: Record<string, string | number>): Observable<{ status: string; message: string; data: ClienteBackend }> {
    return this.http.put<{ status: string; message: string; data: ClienteBackend }>(`${this.baseUrl}/clientes/${id}/detallado`, payload);
  }

  verificar(payload: {
    numero_cuenta?: string;
    rut?: string;
    nombre?: string;
    direccion?: string;
  }): Observable<VerificarClienteResponse> {
    return this.http.post<VerificarClienteResponse>(`${this.baseUrl}/clientes/verificar`, payload);
  }

  getCuenta(id: number | string): Observable<{ status: string; data: CuentaBackend }> {
    return this.http.get<{ status: string; data: CuentaBackend }>(`${this.baseUrl}/cuentas/${id}`);
  }

  getPortalCuentas(): Observable<{ status: string; data: { data: CuentaBackend[] } }> {
    return this.http.get<{ status: string; data: { data: CuentaBackend[] } }>(`${this.baseUrl}/cliente/cuentas`);
  }

  getPortalCuenta(id: number | string): Observable<{ status: string; data: CuentaBackend }> {
    return this.http.get<{ status: string; data: CuentaBackend }>(`${this.baseUrl}/cliente/cuentas/${id}`);
  }

  enrolar(payload: EnrolamientoPayload): Observable<{ status: string; message: string; data: any }> {
    return this.http.post<{ status: string; message: string; data: any }>(`${this.baseUrl}/interno/enrolamientos`, payload);
  }

  altaServicio(payload: {
    cliente_id: number;
    direccion_servicio: string;
    comuna: string;
    tipo_servicio: string;
    numero_serie_medidor?: string;
  }): Observable<any> {
    return this.http.post(`${this.baseUrl}/cuentas/alta`, payload);
  }

  bajaServicio(cuentaId: number | string, motivo_cierre: string): Observable<any> {
    return this.http.post(`${this.baseUrl}/cuentas/${cuentaId}/baja`, { motivo_cierre });
  }
}
