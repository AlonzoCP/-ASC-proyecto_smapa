import { Component, computed, signal } from '@angular/core';
import { PageShellComponent } from '../../shared/components/page-shell/page-shell.component';
import { CardComponent } from '../../shared/components/card/card.component';
import { BadgeComponent } from '../../shared/components/badge/badge.component';
import { Factura, EstadoFactura } from '../../shared/models/models';

interface DesgloseRow {
  label: string;
  val: string;
  sub?: boolean;
}

interface ResumenKpi {
  label: string;
  val: string;
  color: string;
}

const FACTURAS_DATA: Factura[] = [
  { folio: 'BL-2026-09-05120', cliente: 'Pedro Soto Muñoz', cuenta: '106-031-0042', monto: '$28.900', fecha: '09/09/2026', vence: '25/09/2026', estado: 'Pendiente' },
  { folio: 'BL-2026-09-05119', cliente: 'Rosa Valdés Ibáñez', cuenta: '106-028-7891', monto: '$156.200', fecha: '09/09/2026', vence: '25/09/2026', estado: 'Vencida' },
  { folio: 'BL-2026-09-05118', cliente: 'Jorge Canales Trigo', cuenta: '106-045-2213', monto: '$41.500', fecha: '08/09/2026', vence: '25/09/2026', estado: 'Pagada' },
  { folio: 'BL-2026-09-05117', cliente: 'Marcela Fuentes Díaz', cuenta: '106-012-9934', monto: '$33.100', fecha: '08/09/2026', vence: '25/09/2026', estado: 'Pendiente' },
  { folio: 'BL-2026-09-05116', cliente: 'Tomás Arenas Leal', cuenta: '106-067-1108', monto: '$29.750', fecha: '07/09/2026', vence: '25/09/2026', estado: 'Anulada' },
  { folio: 'BL-2026-09-05115', cliente: 'Sandra Reyes Cruz', cuenta: '106-019-5572', monto: '$38.400', fecha: '07/09/2026', vence: '25/09/2026', estado: 'Pagada' },
];

const FILTROS: (EstadoFactura | 'Todos')[] = ['Todos', 'Pendiente', 'Pagada', 'Vencida', 'Anulada'];

const DESGLOSE: DesgloseRow[] = [
  { label: 'Agua Potable', val: '$21.400' },
  { label: 'Alcantarillado', val: '$8.300' },
  { label: 'Tratamiento Aguas Servidas', val: '$6.200' },
  { label: 'Subsidio Aplicado', val: '-$7.100', sub: true },
];

const RESUMEN: ResumenKpi[] = [
  { label: 'Total Emitido', val: '$1.245M', color: 'var(--c-gray-900)' },
  { label: 'Recaudado', val: '$1.085M', color: 'var(--c-green)' },
  { label: 'Pendiente', val: '$112.500', color: 'var(--c-amber)' },
  { label: 'Vencido', val: '$47.300', color: 'var(--c-red)' },
];

@Component({
  selector: 'app-facturacion-screen',
  standalone: true,
  imports: [PageShellComponent, CardComponent, BadgeComponent],
  templateUrl: './facturacion.component.html',
  styleUrl: './facturacion.component.scss',
})
export class FacturacionComponent {
  readonly facturasData = FACTURAS_DATA;
  readonly filtros = FILTROS;
  readonly desglose = DESGLOSE;
  readonly resumen = RESUMEN;
  readonly tableHeaders = ['FOLIO', 'CLIENTE', 'MONTO', 'EMISIÓN', 'VENCIMIENTO', 'ESTADO'];

  readonly filtro = signal<EstadoFactura | 'Todos'>('Todos');
  readonly selected = signal<Factura>(FACTURAS_DATA[1]);

  readonly filtered = computed(() => {
    const f = this.filtro();
    return f === 'Todos' ? this.facturasData : this.facturasData.filter((x) => x.estado === f);
  });

  setFiltro(f: EstadoFactura | 'Todos'): void {
    this.filtro.set(f);
  }

  select(factura: Factura): void {
    this.selected.set(factura);
  }

  variant(estado: EstadoFactura): 'green' | 'amber' | 'red' | 'gray' {
    if (estado === 'Pagada') return 'green';
    if (estado === 'Pendiente') return 'amber';
    if (estado === 'Vencida') return 'red';
    return 'gray';
  }

  folioCorto(folio: string): string {
    return folio.slice(-8);
  }
}
