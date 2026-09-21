import { Component, signal } from '@angular/core';
import { PageShellComponent } from '../../shared/components/page-shell/page-shell.component';
import { CardComponent } from '../../shared/components/card/card.component';
import { BadgeComponent } from '../../shared/components/badge/badge.component';
import { Convenio, Factura, Lectura, ReclamoCliente } from '../../shared/models/models';

type TabId = 'lecturas' | 'facturas' | 'convenios' | 'reclamos';

interface SummaryStat {
  label: string;
  value: string;
  sub: string;
  color: string;
}

const LECTURAS: Lectura[] = [
  { fecha: '09/09/2026', lectura: '03847', consumo: '18 m³', anomalia: false },
  { fecha: '08/08/2026', lectura: '03829', consumo: '21 m³', anomalia: false },
  { fecha: '07/07/2026', lectura: '03808', consumo: '19 m³', anomalia: false },
  { fecha: '06/06/2026', lectura: '03789', consumo: '52 m³', anomalia: true },
  { fecha: '05/05/2026', lectura: '03737', consumo: '20 m³', anomalia: false },
];

const FACTURAS: Factura[] = [
  { folio: 'BL-2026-09-04821', periodo: 'Sep 2026', monto: '$38.450', vence: '25/09/2026', estado: 'Pendiente' },
  { folio: 'BL-2026-08-04103', periodo: 'Ago 2026', monto: '$41.200', vence: '25/08/2026', estado: 'Pagada' },
  { folio: 'BL-2026-07-03651', periodo: 'Jul 2026', monto: '$44.800', vence: '25/07/2026', estado: 'Pagada' },
  { folio: 'BL-2026-06-03199', periodo: 'Jun 2026', monto: '$112.300', vence: '25/06/2026', estado: 'Vencida' },
];

const CONVENIOS: Convenio[] = [
  { id: 'CVN-2026-118', tipo: 'Convenio de Pago', cuotas: '6 cuotas', monto: '$21.800/mes', saldo: '$109.000', estado: 'Vigente' },
];

const RECLAMOS_CLIENTE: ReclamoCliente[] = [
  { ticket: 'RCL-2198', tipo: 'Consumo elevado mes Jun', fecha: '03/06/2026', estado: 'Cerrado' },
  { ticket: 'RCL-1854', tipo: 'Medidor sin lectura visible', fecha: '12/01/2026', estado: 'Cerrado' },
];

@Component({
  selector: 'app-cliente-screen',
  standalone: true,
  imports: [PageShellComponent, CardComponent, BadgeComponent],
  templateUrl: './cliente.component.html',
  styleUrl: './cliente.component.scss',
})
export class ClienteComponent {
  readonly tab = signal<TabId>('lecturas');

  readonly tabs: { id: TabId; label: string }[] = [
    { id: 'lecturas', label: 'Historial de Lecturas' },
    { id: 'facturas', label: 'Facturas Emitidas' },
    { id: 'convenios', label: 'Convenios Activos' },
    { id: 'reclamos', label: 'Registro de Reclamos' },
  ];

  readonly summaryStats: SummaryStat[] = [
    { label: 'Saldo Pendiente', value: '$38.450', sub: 'Vence 25 Sep 2026', color: 'var(--c-amber)' },
    { label: 'Consumo Promedio', value: '19.6 m³', sub: 'Últimos 12 meses', color: 'var(--c-blue)' },
    { label: 'Convenio Activo', value: '$21.800', sub: '6 cuotas restantes', color: 'var(--c-green)' },
    { label: 'Último Pago', value: '$41.200', sub: 'Ago 2026 — Pagado', color: 'var(--c-gray-400)' },
  ];

  readonly lecturas = LECTURAS;
  readonly facturas = FACTURAS;
  readonly convenios = CONVENIOS;
  readonly reclamosCliente = RECLAMOS_CLIENTE;

  setTab(id: TabId): void {
    this.tab.set(id);
  }

  facturaVariant(estado: Factura['estado']): 'green' | 'amber' | 'red' {
    if (estado === 'Pagada') return 'green';
    if (estado === 'Pendiente') return 'amber';
    return 'red';
  }
}
