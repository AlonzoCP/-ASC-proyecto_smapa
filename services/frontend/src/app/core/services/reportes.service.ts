import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../environments/environment';

export interface DashboardData {
  status: string;
  data: {
    tickets: {
      total: number;
      pendientes: number;
      en_proceso: number;
      resueltos: number;
      por_categoria: { categoria: string; total: number }[];
    };
    finanzas: {
      monto_facturado: number;
      monto_recaudado: number;
      monto_morosidad: number;
    };
  };
}

export interface HistorialConsumosResponse {
  status: string;
  cuenta: string;
  data: {
    fecha_lectura: string;
    valor: number;
    consumo: number;
    tipo_lectura: string;
  }[];
}

@Injectable({
  providedIn: 'root',
})
export class ReportesService {
  private readonly http = inject(HttpClient);
  private readonly baseUrl = environment.apiUrl;

  getDashboardKpis(): Observable<DashboardData> {
    return this.http.get<DashboardData>(`${this.baseUrl}/reportes/dashboard`);
  }

  getHistorialConsumos(cuentaId: number | string): Observable<HistorialConsumosResponse> {
    return this.http.get<HistorialConsumosResponse>(`${this.baseUrl}/cuentas/${cuentaId}/consumos`);
  }

  getPortalHistorialConsumos(cuentaId: number | string): Observable<HistorialConsumosResponse> {
    return this.http.get<HistorialConsumosResponse>(`${this.baseUrl}/cliente/cuentas/${cuentaId}/consumos`);
  }
}
