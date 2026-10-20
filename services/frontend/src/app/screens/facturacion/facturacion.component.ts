import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { PageShellComponent } from '../../shared/components/page-shell/page-shell.component';
import { CardComponent } from '../../shared/components/card/card.component';
import { BadgeComponent } from '../../shared/components/badge/badge.component';
import { Factura, EstadoFactura } from '../../shared/models/models';
import { FacturasService, FacturaBackend } from '../../core/services/facturas.service';
import { ReportesService } from '../../core/services/reportes.service';
import { ClienteService, CuentaBackend } from '../../core/services/cliente.service';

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

@Component({
  selector: 'app-facturacion-screen',
  standalone: true,
  imports: [CommonModule, FormsModule, PageShellComponent, CardComponent, BadgeComponent],
  templateUrl: './facturacion.component.html',
  styleUrl: './facturacion.component.scss',
})
export class FacturacionComponent implements OnInit {
  private readonly facturasService = inject(FacturasService);
  private readonly reportesService = inject(ReportesService);
  private readonly clienteService = inject(ClienteService);

  readonly facturasData = signal<FacturaBackend[]>([]);
  readonly filtros: (EstadoFactura | 'Todos')[] = ['Todos', 'Pendiente', 'Pagada', 'Vencida', 'Anulada'];
  readonly tableHeaders = ['FOLIO DTE', 'CLIENTE / CUENTA', 'MONTO TOTAL', 'EMISIÓN', 'VENCIMIENTO', 'ESTADO'];

  readonly filtro = signal<EstadoFactura | 'Todos'>('Todos');
  readonly selected = signal<FacturaBackend | null>(null);

  readonly resumen = signal<ResumenKpi[]>([
    { label: 'Total Facturado', val: '$0', color: 'var(--c-gray-900)' },
    { label: 'Recaudado', val: '$0', color: 'var(--c-green)' },
    { label: 'Deuda por Cobrar', val: '$0', color: 'var(--c-amber)' },
    { label: 'Boletas Emitidas', val: '0', color: 'var(--c-blue)' },
  ]);

  // Modal para anular con nota de crédito.
  readonly modalAnularAbierto = signal(false);
  readonly motivoAnulacion = signal('Lectura errónea en medidor o reclamo comercial fundado');
  readonly feedback = signal<string | null>(null);

  // Modal para emitir boleta.
  readonly modalEmitirAbierto = signal(false);
  readonly periodoEmision = signal(new Date().toISOString().slice(0, 7));
  readonly subsidioEmision = signal(0);
  readonly cuentas = signal<CuentaBackend[]>([]);
  readonly cuentaEmision = signal<number | null>(null);

  readonly filtered = computed(() => {
    const f = this.filtro();
    const data = this.facturasData();
    if (f === 'Todos') return data;
    return data.filter((x) => {
      const estadoNorm = x.estado === 'Emitida' ? 'Pendiente' : x.estado;
      return estadoNorm === f;
    });
  });

  readonly desglose = computed<DesgloseRow[]>(() => {
    const s = this.selected();
    if (!s) return [];
    return [
      { label: `Agua Potable (${s.consumo || 0} m³)`, val: `$${(s.subtotal || 0).toLocaleString('es-CL')}` },
      { label: 'Alcantarillado y Tratamiento', val: '$0' },
      { label: 'IVA (19%)', val: `$${(s.iva || 0).toLocaleString('es-CL')}` },
      { label: 'Subsidio Aplicado', val: `-$${(s.subsidio || 0).toLocaleString('es-CL')}`, sub: true },
    ];
  });

  ngOnInit(): void {
    this.cargarFacturas();
    this.cargarResumenFinanciero();
    this.cargarCuentas();
  }

  cargarCuentas(): void {
    this.clienteService.listar().subscribe({
      next: (res) => this.cuentas.set(res.data?.data?.flatMap((cliente: any) => cliente.cuentas || []) || []),
      error: () => this.cuentas.set([]),
    });
  }

  cargarFacturas(): void {
    this.facturasService.getFacturas().subscribe({
      next: (res) => {
        const items: FacturaBackend[] = Array.isArray(res.data) ? res.data : (res.data?.data || []);
        if (items.length > 0) {
          this.facturasData.set(items);
          if (!this.selected()) {
            this.selected.set(items[0]);
          } else {
            // Actualizar la seleccionada con los nuevos datos
            const updated = items.find((i) => i.id === this.selected()?.id) || items[0];
            this.selected.set(updated);
          }
        }
      },
      error: (e) => console.warn('Error cargando facturas:', e),
    });
  }

  cargarResumenFinanciero(): void {
    this.reportesService.getDashboardKpis().subscribe({
      next: (res) => {
        if (res.status === 'success' && res.data) {
          const fin = res.data.finanzas;
          this.resumen.set([
            { label: 'Total Facturado', val: `$${fin.monto_facturado.toLocaleString('es-CL')}`, color: 'var(--c-gray-900)' },
            { label: 'Recaudado (Conciliado)', val: `$${fin.monto_recaudado.toLocaleString('es-CL')}`, color: 'var(--c-green)' },
            { label: 'Deuda Pendiente', val: `$${fin.monto_morosidad.toLocaleString('es-CL')}`, color: 'var(--c-amber)' },
            { label: 'Facturas en Sistema', val: String(this.facturasData().length), color: 'var(--c-blue)' },
          ]);
        }
      },
    });
  }

  setFiltro(f: EstadoFactura | 'Todos'): void {
    this.filtro.set(f);
  }

  select(factura: FacturaBackend): void {
    this.selected.set(factura);
  }

  variant(estado: string): 'green' | 'amber' | 'red' | 'gray' {
    if (estado === 'Pagada') return 'green';
    if (estado === 'Pendiente' || estado === 'Emitida') return 'amber';
    if (estado === 'Vencida') return 'red';
    return 'gray';
  }

  // Anulación con nota de crédito.
  anularFactura(): void {
    const sel = this.selected();
    if (!sel) return;

    this.facturasService.anularConNotaCredito(sel.id, this.motivoAnulacion()).subscribe({
      next: (res) => {
        this.modalAnularAbierto.set(false);
        this.feedback.set(
          `Factura ${sel.numero || sel.folio} anulada correctamente. Se emitió Nota de Crédito SII (Track: ${res.nota_credito_dte?.track_id || 'OK'}).`
        );
        setTimeout(() => this.feedback.set(null), 7000);
        this.cargarFacturas();
        this.cargarResumenFinanciero();
      },
      error: (err) => alert(err.error?.message || 'Error al anular la factura.'),
    });
  }

  // Emisión masiva o individual de boleta y DTE.
  emitirFactura(): void {
    const cuentaId = this.cuentaEmision() || this.selected()?.cuenta_id;
    if (!cuentaId) return;

    this.facturasService
      .generarFactura({
        cuenta_id: cuentaId,
        periodo: this.periodoEmision(),
        subsidio: this.subsidioEmision(),
      })
      .subscribe({
        next: (res) => {
          this.modalEmitirAbierto.set(false);
          this.feedback.set(
            `Boleta generada con éxito: ${res.data.numero}. DTE Sincronizado con SII (${res.data.dte?.estado_sii || 'Aceptado'}).`
          );
          setTimeout(() => this.feedback.set(null), 7000);
          this.cargarFacturas();
          this.cargarResumenFinanciero();
        },
        error: (err) => alert(err.error?.message || 'Error al emitir factura: Verifique que exista una lectura válida.'),
      });
  }
}
