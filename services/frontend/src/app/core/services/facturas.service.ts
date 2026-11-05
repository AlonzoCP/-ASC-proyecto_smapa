import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../environments/environment';

export interface DteBackend {
  id: number;
  factura_id: number;
  tipo_dte: string;
  folio: string;
  fecha_emision: string;
  estado_sii: string;
  track_id: string;
  xml: string;
}

export interface FacturaBackend {
  id: number;
  cuenta_id: number;
  numero: string;
  tipo_documento: string;
  folio: string;
  periodo: string;
  fecha_emision: string;
  fecha_vencimiento: string;
  lectura_anterior: number;
  lectura_actual: number;
  consumo: number;
  subtotal: number;
  subsidio: number;
  iva: number;
  total: number;
  saldo_pendiente: number;
  estado: string;
  motivo_anulacion?: string | null;
  cuenta?: {
    id: number;
    numero_cuenta: string;
    direccion_servicio: string;
    cliente?: {
      id: number;
      nombre: string;
      apellido_paterno: string;
      rut: string;
    };
  };
  dte?: DteBackend;
}

@Injectable({
  providedIn: 'root',
})
export class FacturasService {
  private readonly http = inject(HttpClient);
  private readonly baseUrl = environment.apiUrl;

  getFacturas(): Observable<{ status: string; data: { data: FacturaBackend[] } | FacturaBackend[] }> {
    return this.http.get<{ status: string; data: any }>(`${this.baseUrl}/facturas`);
  }

  getPortalFacturas(): Observable<{ status: string; data: { data: FacturaBackend[] } | FacturaBackend[] }> {
    return this.http.get<{ status: string; data: any }>(`${this.baseUrl}/cliente/facturas`);
  }

  getFactura(id: number | string): Observable<{ status: string; data: FacturaBackend }> {
    return this.http.get<{ status: string; data: FacturaBackend }>(`${this.baseUrl}/facturas/${id}`);
  }

  getPortalFactura(id: number | string): Observable<{ status: string; data: FacturaBackend }> {
    return this.http.get<{ status: string; data: FacturaBackend }>(`${this.baseUrl}/cliente/facturas/${id}`);
  }

  downloadPortalFacturaPdf(id: number | string): Observable<Blob> {
    return this.http.get(`${this.baseUrl}/cliente/facturas/${id}/pdf`, {
      responseType: 'blob',
    });
  }

  generarFactura(payload: {
    cuenta_id: number;
    periodo: string;
    subsidio?: number;
  }): Observable<{ status: string; message: string; data: FacturaBackend }> {
    return this.http.post<{ status: string; message: string; data: FacturaBackend }>(
      `${this.baseUrl}/facturas/generar`,
      payload
    );
  }

  anularConNotaCredito(
    id: number | string,
    motivo_anulacion: string
  ): Observable<{ status: string; message: string; data: FacturaBackend; nota_credito_dte: any }> {
    return this.http.patch<{ status: string; message: string; data: FacturaBackend; nota_credito_dte: any }>(
      `${this.baseUrl}/facturas/${id}/anular`,
      { motivo_anulacion }
    );
  }
}
