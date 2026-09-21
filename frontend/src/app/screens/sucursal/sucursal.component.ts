import { Component, signal } from '@angular/core';
import { CardComponent } from '../../shared/components/card/card.component';
import { BarChartComponent, BarChartDataset } from '../../shared/charts/bar-chart/bar-chart.component';
import { COLORS } from '../../shared/tokens/design-tokens';
import { ConsumoSimple } from '../../shared/models/models';

type TabId = 'inicio' | 'facturas' | 'consumo' | 'convenio';

interface QuickAction {
  icon: string;
  label: string;
  sub: string;
}

const CONSUMOS_6M: ConsumoSimple[] = [
  { mes: 'Abr', consumo: 18 },
  { mes: 'May', consumo: 21 },
  { mes: 'Jun', consumo: 52 },
  { mes: 'Jul', consumo: 19 },
  { mes: 'Ago', consumo: 20 },
  { mes: 'Sep', consumo: 18 },
];

@Component({
  selector: 'app-sucursal-screen',
  standalone: true,
  imports: [CardComponent, BarChartComponent],
  templateUrl: './sucursal.component.html',
  styleUrl: './sucursal.component.scss',
})
export class SucursalComponent {
  readonly tab = signal<TabId>('inicio');

  readonly tabs: { id: TabId; label: string }[] = [
    { id: 'inicio', label: 'Inicio' },
    { id: 'facturas', label: 'Mis Boletas' },
    { id: 'consumo', label: 'Mi Consumo' },
    { id: 'convenio', label: 'Convenios' },
  ];

  readonly consumoLabels = CONSUMOS_6M.map((c) => c.mes);
  readonly consumoDatasets: BarChartDataset[] = [
    {
      data: CONSUMOS_6M.map((c) => c.consumo),
      color: CONSUMOS_6M.map((c) => (c.consumo > 40 ? COLORS.red : COLORS.blue)),
    },
  ];

  readonly quickActions: QuickAction[] = [
    { icon: '📄', label: 'Descargar Boleta', sub: 'Sep 2026' },
    { icon: '🔔', label: 'Activar Aviso de Cobro', sub: 'Por email o SMS' },
    { icon: '💰', label: 'Historial de Pagos', sub: 'Últimos 24 meses' },
    { icon: '📞', label: 'Contactar Soporte', sub: 'Lun–Sáb 8:00–18:00' },
  ];

  setTab(id: TabId): void {
    this.tab.set(id);
  }
}
