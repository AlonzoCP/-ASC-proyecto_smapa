import { Injectable, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '../../../environments/environment';

export interface TicketBackend {
  id: number;
  cliente_id: number;
  cuenta_id?: number | null;
  usuario_id?: number | null;
  numero_ticket: string;
  tipo: string;
  categoria: string;
  titulo: string;
  descripcion: string;
  prioridad: string;
  estado: string;
  departamento_asignado: string;
  fecha_creacion: string;
  fecha_asignacion?: string | null;
  fecha_resolucion?: string | null;
  fecha_cierre?: string | null;
  respuesta?: string | null;
  satisfaccion?: number | null;
  cliente?: {
    id: number;
    nombre: string;
    apellido_paterno: string;
    rut: string;
  };
  cuenta?: {
    id: number;
    numero_cuenta: string;
  };
}

@Injectable({
  providedIn: 'root',
})
export class TicketsService {
  private readonly http = inject(HttpClient);
  private readonly baseUrl = environment.apiUrl;

  getTickets(): Observable<{ status: string; data: { data: TicketBackend[] } | TicketBackend[] }> {
    return this.http.get<{ status: string; data: any }>(`${this.baseUrl}/tickets`);
  }

  getInternalTickets(): Observable<{ status: string; data: { data: TicketBackend[] } | TicketBackend[] }> {
    return this.http.get<{ status: string; data: any }>(`${this.baseUrl}/interno/tickets`);
  }

  getPortalTickets(): Observable<{ status: string; data: { data: TicketBackend[] } | TicketBackend[] }> {
    return this.http.get<{ status: string; data: any }>(`${this.baseUrl}/cliente/tickets`);
  }

  getTicket(id: number | string): Observable<{ status: string; data: TicketBackend }> {
    return this.http.get<{ status: string; data: TicketBackend }>(`${this.baseUrl}/tickets/${id}`);
  }

  crearTicket(payload: {
    cliente_id?: number;
    cuenta_id?: number;
    tipo: 'Solicitud' | 'Reclamo' | 'Consulta' | 'Incidencia';
    categoria: string;
    canal?: 'Teléfono' | 'Correo Electrónico' | 'Chat en Línea' | 'Sucursal Virtual' | 'Presencial';
    titulo: string;
    descripcion: string;
    prioridad?: string;
  }): Observable<{ status: string; message: string; data: TicketBackend }> {
    const body = {
      ...payload,
      canal: payload.canal || 'Sucursal Virtual',
    };
    return this.http.post<{ status: string; message: string; data: TicketBackend }>(
      `${this.baseUrl}/tickets`,
      body
    );
  }

  crearTicketPortal(payload: Omit<Parameters<TicketsService['crearTicket']>[0], 'cliente_id'>): Observable<{
    status: string;
    message: string;
    data: TicketBackend;
  }> {
    const body = { ...payload, canal: payload.canal || 'Sucursal Virtual' };
    return this.http.post<{ status: string; message: string; data: TicketBackend }>(
      `${this.baseUrl}/cliente/tickets`,
      body
    );
  }

  asignarTicket(
    id: number | string,
    payload: {
      departamento_asignado: string;
      usuario_id?: number;
      prioridad?: string;
    }
  ): Observable<{ status: string; message: string; data: TicketBackend }> {
    return this.http.patch<{ status: string; message: string; data: TicketBackend }>(
      `${this.baseUrl}/tickets/${id}/asignar`,
      payload
    );
  }

  resolverTicket(
    id: number | string,
    payload: {
      respuesta: string;
      estado: 'En Proceso' | 'Resuelto' | 'Cerrado';
    }
  ): Observable<{ status: string; message: string; data: TicketBackend }> {
    return this.http.patch<{ status: string; message: string; data: TicketBackend }>(
      `${this.baseUrl}/tickets/${id}/resolver`,
      payload
    );
  }

  asignarInternal(
    id: number | string,
    payload: { departamento_asignado: string; usuario_id?: number; prioridad?: string }
  ): Observable<{ status: string; message: string; data: TicketBackend }> {
    return this.http.patch<{ status: string; message: string; data: TicketBackend }>(
      `${this.baseUrl}/interno/tickets/${id}/asignar`,
      payload
    );
  }

  resolverInternal(
    id: number | string,
    payload: { respuesta: string; estado: 'En Proceso' | 'Resuelto' | 'Cerrado' }
  ): Observable<{ status: string; message: string; data: TicketBackend }> {
    return this.http.patch<{ status: string; message: string; data: TicketBackend }>(
      `${this.baseUrl}/interno/tickets/${id}/resolver`,
      payload
    );
  }

  consultarEstado(numeroTicket: string): Observable<{ status: string; data: any }> {
    return this.http.get<{ status: string; data: any }>(`${this.baseUrl}/tickets/estado/${numeroTicket}`);
  }
}
