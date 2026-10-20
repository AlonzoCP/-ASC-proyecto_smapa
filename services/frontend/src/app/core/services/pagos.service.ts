import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../environments/environment';

export interface PagoBackend {
  id: number;
  cuenta_id: number;
  factura_id?: number | null;
  monto: number;
  fecha_pago: string;
  medio_pago: string;
  numero_transaccion: string;
  estado: string;
  observacion?: string | null;
  cuenta?: {
    numero_cuenta: string;
    cliente?: {
      nombre: string;
      apellido_paterno: string;
    };
  };
}

export interface RegistrarPagoPayload {
  cuenta_id: number;
  factura_id?: number | null;
  monto: number;
  medio_pago: 'Webpay' | 'Transferencia' | 'Caja' | 'Servipag';
}

@Injectable({
  providedIn: 'root',
})
export class PagosService {
  private readonly http = inject(HttpClient);
  private readonly baseUrl = environment.apiUrl;

  getPagos(): Observable<{ status: string; data: { data: PagoBackend[] } | PagoBackend[] }> {
    return this.http.get<{ status: string; data: any }>(`${this.baseUrl}/pagos`);
  }

  getPortalPagos(): Observable<{ status: string; data: { data: PagoBackend[] } | PagoBackend[] }> {
    return this.http.get<{ status: string; data: any }>(`${this.baseUrl}/cliente/pagos`);
  }

  registrarPago(payload: RegistrarPagoPayload): Observable<{
    status: string;
    message: string;
    pago: PagoBackend;
    orden_reposicion?: any;
  }> {
    return this.http.post<any>(`${this.baseUrl}/pagos/registrar`, payload);
  }

  registrarPagoPortal(payload: RegistrarPagoPayload): Observable<{
    status: string;
    message: string;
    pago: PagoBackend;
    orden_reposicion?: any;
  }> {
    return this.http.post<any>(`${this.baseUrl}/cliente/pagos`, payload);
  }

  crearConvenio(payload: {
    cuenta_id: number;
    monto_inicial: number;
    cantidad_cuotas: number;
  }): Observable<{ status: string; message: string; data: any }> {
    return this.http.post<any>(`${this.baseUrl}/convenios/crear`, payload);
  }

  crearConvenioPortal(payload: {
    cuenta_id: number;
    monto_inicial: number;
    cantidad_cuotas: number;
  }): Observable<{ status: string; message: string; data: any }> {
    return this.http.post<any>(`${this.baseUrl}/cliente/convenios`, payload);
  }

  getCortes(): Observable<{ status: string; data: any }> {
    return this.http.get<any>(`${this.baseUrl}/cortes`);
  }

  generarCorte(payload: { cuenta_id: number; motivo: string }): Observable<any> {
    return this.http.post<any>(`${this.baseUrl}/cortes/generar`, payload);
  }
}
