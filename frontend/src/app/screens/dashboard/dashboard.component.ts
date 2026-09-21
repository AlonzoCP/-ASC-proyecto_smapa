import { Component } from '@angular/core';
import { PageShellComponent } from '../../shared/components/page-shell/page-shell.component';
import { CardComponent } from '../../shared/components/card/card.component';
import { BadgeComponent } from '../../shared/components/badge/badge.component';
import { BarChartComponent, BarChartDataset } from '../../shared/charts/bar-chart/bar-chart.component';
import { PieChartComponent } from '../../shared/charts/pie-chart/pie-chart.component';
import { COLORS } from '../../shared/tokens/design-tokens';
import { ConsumoMensual, EstadoCuenta, Reclamo } from '../../shared/models/models';

interface KpiCard {
  label: string;
  value: string;
  hint?: string;
  hintStrong?: string;
  hintColor?: string;
  progressPercent?: number;
  topBorderColor?: string;
}

interface ActividadItem {
  icon: string;
  val: string;
  label: string;
  color: string;
}

const CONSUMO_DATA: ConsumoMensual[] = [
  { mes: 'Abr', actual: 38500, anterior: 36200 },
  { mes: 'May', actual: 41200, anterior: 38800 },
  { mes: 'Jun', actual: 43800, anterior: 41000 },
  { mes: 'Jul', actual: 46100, anterior: 44500 },
  { mes: 'Ago', actual: 44300, anterior: 46000 },
  { mes: 'Sep', actual: 39800, anterior: 41500 },
];

const ESTADO_CUENTAS: EstadoCuenta[] = [
  { name: 'Al día (68%)', value: 68, color: COLORS.green },
  { name: '30 días (15%)', value: 15, color: COLORS.blue },
  { name: '60 días (8%)', value: 8, color: COLORS.amber },
  { name: '90+ días (9%)', value: 9, color: COLORS.red },
];

const RECLAMOS: Reclamo[] = [
  { ticket: 'RCL-2247', cliente: 'María González Pérez', tipo: 'Fuga en medidor', fecha: '09/09/2026', estado: 'Abierto' },
  { ticket: 'RCL-2246', cliente: 'Roberto Arce Fuentes', tipo: 'Cobro incorrecto', fecha: '09/09/2026', estado: 'En proceso' },
  { ticket: 'RCL-2245', cliente: 'Ana Pizarro Mora', tipo: 'Sin suministro', fecha: '08/09/2026', estado: 'Abierto' },
  { ticket: 'RCL-2244', cliente: 'Luis Herrera Soto', tipo: 'Medidor dañado', fecha: '08/09/2026', estado: 'Cerrado' },
  { ticket: 'RCL-2243', cliente: 'Carmen Díaz Lagos', tipo: 'Presión baja', fecha: '07/09/2026', estado: 'En proceso' },
];

@Component({
  selector: 'app-dashboard-screen',
  standalone: true,
  imports: [PageShellComponent, CardComponent, BadgeComponent, BarChartComponent, PieChartComponent],
  templateUrl: './dashboard.component.html',
  styleUrl: './dashboard.component.scss',
})
export class DashboardComponent {
  readonly kpis: KpiCard[] = [
    { label: 'Facturación', value: '$1.245M', hintStrong: '+4.2%', hint: 'de incremento mensual', hintColor: COLORS.green },
    { label: 'Recaudación', value: '87.3%', hint: 'meta institucional del 90%', progressPercent: 87.3 },
    { label: 'Morosos', value: '18.420', hint: 'De un total de 206.000 clientes', topBorderColor: COLORS.amber },
    {
      label: 'Órdenes Corte',
      value: '1.247',
      hintStrong: 'Crítico',
      hint: 'pendientes de ejecución',
      hintColor: COLORS.red,
      topBorderColor: COLORS.red,
    },
  ];

  readonly consumoLabels = CONSUMO_DATA.map((c) => c.mes);
  readonly consumoDatasets: BarChartDataset[] = [
    { label: 'Anterior', data: CONSUMO_DATA.map((c) => c.anterior), color: COLORS.gray200 },
    { label: 'Actual', data: CONSUMO_DATA.map((c) => c.actual), color: COLORS.blue },
  ];

  readonly estadoCuentas = ESTADO_CUENTAS;

  readonly actividadHoy: ActividadItem[] = [
    { icon: '⚡', val: '45', label: 'Lecturas Procesadas', color: COLORS.blue },
    { icon: '💬', val: '12', label: 'Reclamos Recibidos', color: COLORS.amber },
    { icon: '✂', val: '8', label: 'Cortes Programados', color: COLORS.red },
    { icon: '💳', val: '23', label: 'Pagos Recibidos', color: COLORS.green },
  ];

  readonly reclamos = RECLAMOS;
  readonly tableHeaders = ['TICKET', 'CLIENTE / TITULAR', 'TIPO DE RECLAMO', 'FECHA INGRESO', 'ESTADO'];

  badgeVariant(estado: Reclamo['estado']): 'red' | 'amber' | 'green' {
    if (estado === 'Abierto') return 'red';
    if (estado === 'En proceso') return 'amber';
    return 'green';
  }
}
