export interface ConsumoMensual {
  mes: string;
  actual: number;
  anterior: number;
}

export interface EstadoCuenta {
  name: string;
  value: number;
  color: string;
}

export type EstadoReclamo = 'Abierto' | 'En proceso' | 'Cerrado';

export interface Reclamo {
  ticket: string;
  cliente: string;
  tipo: string;
  fecha: string;
  estado: EstadoReclamo;
}

export interface Lectura {
  fecha: string;
  lectura: string;
  consumo: string;
  anomalia: boolean;
}

export type EstadoFactura = 'Pendiente' | 'Pagada' | 'Vencida' | 'Anulada';

export interface Factura {
  folio: string;
  cliente?: string;
  cuenta?: string;
  periodo?: string;
  monto: string;
  fecha?: string;
  vence: string;
  estado: EstadoFactura;
}

export interface Convenio {
  id: string;
  tipo: string;
  cuotas: string;
  monto: string;
  saldo: string;
  estado: string;
}

export interface ReclamoCliente {
  ticket: string;
  tipo: string;
  fecha: string;
  estado: string;
}

export interface ConsumoSimple {
  mes: string;
  consumo: number;
}
