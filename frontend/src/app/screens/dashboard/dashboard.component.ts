import { Component, OnInit, inject, signal } from '@angular/core';
import { PageShellComponent } from '../../shared/components/page-shell/page-shell.component';
import { CardComponent } from '../../shared/components/card/card.component';
import { BadgeComponent } from '../../shared/components/badge/badge.component';
import { BarChartComponent, BarChartDataset } from '../../shared/charts/bar-chart/bar-chart.component';
import { PieChartComponent } from '../../shared/charts/pie-chart/pie-chart.component';
import { COLORS } from '../../shared/tokens/design-tokens';
import { Reclamo } from '../../shared/models/models';
import { ReportesService } from '../../core/services/reportes.service';
import { TicketsService, TicketBackend } from '../../core/services/tickets.service';
import { LecturasService } from '../../core/services/lecturas.service';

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

@Component({
  selector: 'app-dashboard-screen',
  standalone: true,
  imports: [PageShellComponent, CardComponent, BadgeComponent, BarChartComponent, PieChartComponent],
  templateUrl: './dashboard.component.html',
  styleUrl: './dashboard.component.scss',
})
export class DashboardComponent implements OnInit {
  private readonly reportesService = inject(ReportesService);
  private readonly ticketsService = inject(TicketsService);
  private readonly lecturasService = inject(LecturasService);

  readonly kpis = signal<KpiCard[]>([
    { label: 'Facturación', value: 'Sin datos', hint: 'Esperando información del backend' },
    { label: 'Recaudación', value: 'Sin datos', hint: 'Esperando información del backend' },
    { label: 'Deuda por Cobrar', value: 'Sin datos', hint: 'Esperando información del backend', topBorderColor: COLORS.amber },
    { label: 'Tickets Activos', value: 'Sin datos', hint: 'Esperando información del backend', topBorderColor: COLORS.red },
  ]);

  readonly consumoLabels: string[] = [];
  readonly consumoDatasets: BarChartDataset[] = [];

  readonly estadoCuentas: { name: string; value: number; color: string }[] = [];

  readonly actividadHoy = signal<ActividadItem[]>([
    { icon: '⚡', val: '0', label: 'Lecturas Procesadas', color: COLORS.blue },
    { icon: '💬', val: '0', label: 'Reclamos Registrados', color: COLORS.amber },
    { icon: '✂', val: '0', label: 'Cortes Programados', color: COLORS.red },
    { icon: '💳', val: '0', label: 'Pagos Recibidos', color: COLORS.green },
  ]);

  readonly reclamos = signal<Reclamo[]>([]);
  readonly tableHeaders = ['TICKET', 'CLIENTE / TITULAR', 'TIPO DE RECLAMO', 'FECHA INGRESO', 'ESTADO'];

  ngOnInit(): void {
    this.cargarDatosBackend();
  }

  cargarDatosBackend(): void {
    // 1. RU 02 / RU 15: Cargar KPIs del backend
    this.reportesService.getDashboardKpis().subscribe({
      next: (res) => {
        if (res.status === 'success' && res.data) {
          const fin = res.data.finanzas;
          const tck = res.data.tickets;

          // Formateo CLP
          const facturadoStr = fin.monto_facturado > 1000000 
            ? `$${(fin.monto_facturado / 1000000).toFixed(2)}M` 
            : `$${fin.monto_facturado.toLocaleString('es-CL')}`;

          const morosidadStr = fin.monto_morosidad > 1000000
            ? `$${(fin.monto_morosidad / 1000000).toFixed(2)}M`
            : `$${fin.monto_morosidad.toLocaleString('es-CL')}`;

          const recaudadoPct = fin.monto_facturado > 0
            ? ((fin.monto_recaudado / fin.monto_facturado) * 100).toFixed(1)
            : '0';

          this.kpis.set([
            {
              label: 'Facturación Real',
              value: facturadoStr,
              hintStrong: 'SII DTE',
              hint: 'monto emitido',
              hintColor: COLORS.green,
            },
            {
              label: 'Recaudación Conciliada',
              value: `${recaudadoPct}%`,
              hint: `$${fin.monto_recaudado.toLocaleString('es-CL')} ingresados`,
              progressPercent: parseFloat(recaudadoPct),
            },
            {
              label: 'Deuda por Cobrar',
              value: morosidadStr,
              hint: 'Saldo pendiente total clientes',
              topBorderColor: COLORS.amber,
            },
            {
              label: 'Tickets Activos',
              value: String(tck.pendientes + tck.en_proceso),
              hintStrong: `${tck.pendientes} Pendientes`,
              hint: `de ${tck.total} totales`,
              hintColor: COLORS.red,
              topBorderColor: COLORS.red,
            },
          ]);

          this.actividadHoy.update((acts) => [
            acts[0],
            { icon: '💬', val: String(tck.total), label: 'Reclamos Registrados', color: COLORS.amber },
            acts[2],
            acts[3],
          ]);
        }
      },
      error: (e) => console.warn('Error cargando KPIs del backend:', e),
    });

    // 2. RU 05 / RU 06: Cargar Reclamos reales
    this.ticketsService.getTickets().subscribe({
      next: (res) => {
        const items: TicketBackend[] = Array.isArray(res.data) ? res.data : (res.data?.data || []);
        const mapped: Reclamo[] = items.map((t) => ({
            ticket: t.numero_ticket,
            cliente: t.cliente ? `${t.cliente.nombre} ${t.cliente.apellido_paterno}` : 'Cliente General',
            tipo: t.titulo || t.categoria || t.tipo,
            fecha: t.fecha_creacion ? new Date(t.fecha_creacion).toLocaleDateString('es-CL') : 'Hoy',
            estado: (t.estado === 'Pendiente' ? 'Abierto' : t.estado === 'En Proceso' ? 'En proceso' : 'Cerrado'),
          }));
        this.reclamos.set(mapped);
      },
      error: (e) => console.warn('Error cargando tickets del backend:', e),
    });

    // 3. RU 18: Conteo de lecturas
    this.lecturasService.getLecturas().subscribe({
      next: (res) => {
        const items = Array.isArray(res.data) ? res.data : (res.data?.data || []);
        this.actividadHoy.update((acts) => [
          { icon: '⚡', val: String(items.length), label: 'Lecturas Procesadas', color: COLORS.blue },
          acts[1], acts[2], acts[3],
        ]);
      },
      error: (e) => console.warn('Error cargando lecturas del backend:', e),
    });
  }

  badgeVariant(estado: Reclamo['estado']): 'red' | 'amber' | 'green' {
    if (estado === 'Abierto') return 'red';
    if (estado === 'En proceso') return 'amber';
    return 'green';
  }
}
