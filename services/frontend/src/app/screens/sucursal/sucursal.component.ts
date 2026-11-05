import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { CardComponent } from '../../shared/components/card/card.component';
import { BadgeComponent } from '../../shared/components/badge/badge.component';
import { BarChartComponent, BarChartDataset } from '../../shared/charts/bar-chart/bar-chart.component';
import { COLORS } from '../../shared/tokens/design-tokens';
import { ConsumoSimple } from '../../shared/models/models';
import { AuthService } from '../../core/services/auth.service';
import { ClienteService, CuentaBackend } from '../../core/services/cliente.service';
import { ReportesService } from '../../core/services/reportes.service';
import { FacturasService, FacturaBackend } from '../../core/services/facturas.service';
import { PagosService } from '../../core/services/pagos.service';
import { TicketBackend, TicketsService } from '../../core/services/tickets.service';
import { ProfileModalComponent } from '../../shared/components/profile-modal/profile-modal.component';

type TabId = 'inicio' | 'facturas' | 'consumo' | 'convenio' | 'solicitudes';

interface QuickAction {
  icon: string;
  label: string;
  sub: string;
  action?: () => void;
}

@Component({
  selector: 'app-sucursal-screen',
  standalone: true,
  imports: [CommonModule, FormsModule, CardComponent, BadgeComponent, BarChartComponent, ProfileModalComponent],
  templateUrl: './sucursal.component.html',
  styleUrl: './sucursal.component.scss',
})
export class SucursalComponent implements OnInit {
  readonly authService = inject(AuthService);
  private readonly clienteService = inject(ClienteService);
  private readonly reportesService = inject(ReportesService);
  private readonly facturasService = inject(FacturasService);
  private readonly pagosService = inject(PagosService);
  private readonly ticketsService = inject(TicketsService);

  readonly tab = signal<TabId>('inicio');

  readonly tabs: { id: TabId; label: string }[] = [
    { id: 'inicio', label: 'Inicio' },
    { id: 'facturas', label: 'Mis Boletas (DTE)' },
    { id: 'consumo', label: 'Mi Consumo Histórico' },
    { id: 'convenio', label: 'Convenios' },
    { id: 'solicitudes', label: 'Solicitudes y reclamos' },
  ];

  // Datos de cuenta y cliente
  readonly cuenta = signal<CuentaBackend | null>(null);
  readonly saldoActual = signal(0);
  readonly facturas = signal<FacturaBackend[]>([]);
  readonly consumos = signal<ConsumoSimple[]>([]);

  // Modales
  readonly modalPagoAbierto = signal(false);
  readonly modalConvenioAbierto = signal(false);
  readonly procesandoPago = signal(false);
  readonly feedback = signal<string | null>(null);
  readonly tickets = signal<TicketBackend[]>([]);
  readonly modalSolicitudAbierta = signal(false);
  readonly profileOpen = signal(false);
  readonly solicitudForm = signal({ tipo: 'Reclamo' as 'Solicitud' | 'Reclamo' | 'Consulta', categoria: 'Fuga en Red', titulo: '', descripcion: '', prioridad: 'Media' });

  // Formulario de pago.
  readonly medioPago = signal<'Webpay' | 'Transferencia' | 'Servipag'>('Webpay');
  readonly montoPago = signal(0);

  // Formulario de convenio.
  readonly cuotasConvenio = signal(6);

  readonly consumoLabels = computed(() => this.consumos().map((c) => c.mes));
  readonly consumoDatasets = computed<BarChartDataset[]>(() => [
    {
      data: this.consumos().map((c) => c.consumo),
      color: this.consumos().map((c) => (c.consumo > 40 ? COLORS.red : COLORS.blue)),
    },
  ]);

  readonly quickActions: QuickAction[] = [
    { icon: '📄', label: 'Descargar Boleta', sub: 'Septiembre 2026', action: () => this.tab.set('facturas') },
    { icon: '💰', label: 'Historial de Pagos', sub: 'Pagos conciliados', action: () => this.abrirHistorialPagos() },
    { icon: '🤝', label: 'Convenio de Pago', sub: 'Hasta 24 cuotas', action: () => this.modalConvenioAbierto.set(true) },
  ];

  ngOnInit(): void {
    this.cargarDatosSucursal();
  }

  cargarDatosSucursal(): void {
    // La cuenta se obtiene desde la sesión del cliente, nunca desde un ID fijo.
    this.clienteService.getPortalCuentas().subscribe({
      next: (res) => {
        const cuentas = res.data?.data || [];
        const cuenta = cuentas[0];

        if (!cuenta) {
          this.cuenta.set(null);
          this.saldoActual.set(0);
          this.montoPago.set(0);
          this.consumos.set([]);
          return;
        }

        this.cuenta.set(cuenta);
        this.saldoActual.set(Number(cuenta.saldo_actual) || 0);
        this.montoPago.set(Number(cuenta.saldo_actual) || 0);
        this.cargarHistorialConsumos(cuenta.id);
      },
      error: () => {
        this.cuenta.set(null);
        this.saldoActual.set(0);
        this.montoPago.set(0);
        this.consumos.set([]);
      },
    });

    // Las boletas ya vienen filtradas por el cliente autenticado.
    this.facturasService.getPortalFacturas().subscribe({
      next: (res) => {
        const items: FacturaBackend[] = Array.isArray(res.data) ? res.data : (res.data?.data || []);
        this.facturas.set(items);
      },
      error: () => this.facturas.set([]),
    });

    this.cargarSolicitudes();
  }

  cargarSolicitudes(): void {
    this.ticketsService.getPortalTickets().subscribe({
      next: (res) => this.tickets.set(Array.isArray(res.data) ? res.data : (res.data?.data || [])),
      error: () => this.tickets.set([]),
    });
  }

  abrirSolicitud(): void {
    this.solicitudForm.set({ tipo: 'Reclamo', categoria: 'Fuga en Red', titulo: '', descripcion: '', prioridad: 'Media' });
    this.modalSolicitudAbierta.set(true);
  }

  enviarSolicitud(): void {
    const form = this.solicitudForm();
    if (!form.titulo.trim() || form.descripcion.trim().length < 10) return;
    this.ticketsService.crearTicketPortal(form).subscribe({
      next: (res) => {
        this.modalSolicitudAbierta.set(false);
        this.feedback.set(`Solicitud ${res.data.numero_ticket} registrada correctamente.`);
        this.cargarSolicitudes();
        this.tab.set('solicitudes');
        setTimeout(() => this.feedback.set(null), 6000);
      },
      error: (err) => this.feedback.set(err.error?.message || 'No fue posible registrar la solicitud.'),
    });
  }

  updateSolicitud(field: keyof ReturnType<typeof this.solicitudForm>, value: string): void {
    this.solicitudForm.update((current) => ({ ...current, [field]: value }));
  }

  private cargarHistorialConsumos(cuentaId: number): void {
    this.reportesService.getPortalHistorialConsumos(cuentaId).subscribe({
      next: (res) => {
        this.consumos.set(
          res.data.map((d) => ({
            mes: new Date(d.fecha_lectura).toLocaleDateString('es-CL', { month: 'short' }),
            consumo: Number(d.consumo),
          }))
        );
      },
      error: () => this.consumos.set([]),
    });
  }

  setTab(id: TabId): void {
    this.tab.set(id);
  }

  // Pago en línea.
  ejecutarPago(): void {
    const cuentaId = this.cuenta()?.id;
    const monto = this.montoPago();

    if (!cuentaId || monto <= 0) return;

    this.procesandoPago.set(true);

    this.pagosService
      .registrarPagoPortal({
        cuenta_id: cuentaId,
        monto: monto,
        medio_pago: this.medioPago(),
      })
      .subscribe({
        next: (res) => {
          this.procesandoPago.set(false);
          this.modalPagoAbierto.set(false);

          let mensaje = `¡Pago exitoso! Transacción ${res.pago.numero_transaccion} procesada y conciliada automáticamente vía ${this.medioPago()}.`;
          if (res.orden_reposicion) {
            mensaje += ` Se generó la orden de reposición prioritaria (${res.orden_reposicion.numero_orden}) tras regularizar la deuda.`;
          }

          this.feedback.set(mensaje);
          setTimeout(() => this.feedback.set(null), 8000);

          this.saldoActual.update((s) => Math.max(0, s - monto));
          this.cargarDatosSucursal();
        },
        error: (err) => {
          this.procesandoPago.set(false);
          alert(err.error?.message || 'Error al procesar el pago.');
        },
      });
  }

  // Suscribir convenio desde sucursal.
  suscribirConvenio(): void {
    const cuentaId = this.cuenta()?.id;
    const monto = this.saldoActual();
    const pieInicial = Math.round(monto * 0.2);

    if (!cuentaId || monto <= 0) return;

    this.pagosService
      .crearConvenioPortal({
        cuenta_id: cuentaId,
        monto_inicial: pieInicial,
        cantidad_cuotas: this.cuotasConvenio(),
      })
      .subscribe({
        next: (res) => {
          this.modalConvenioAbierto.set(false);
          this.feedback.set(
            `Convenio N° ${res.data?.numero_convenio || 'CVN-2026'} suscrito exitosamente en ${this.cuotasConvenio()} cuotas.`
          );
          setTimeout(() => this.feedback.set(null), 8000);
          this.tab.set('convenio');
        },
        error: (err) => alert(err.error?.message || 'Error al suscribir convenio.'),
      });
  }

  descargarBoleta(f: FacturaBackend): void {
    this.facturasService.downloadPortalFacturaPdf(f.id).subscribe({
      next: (pdf) => {
        const url = URL.createObjectURL(pdf);
        const link = document.createElement('a');
        link.href = url;
        link.download = `boleta-${f.numero || f.folio}.pdf`;
        document.body.appendChild(link);
        link.click();
        link.remove();
        setTimeout(() => URL.revokeObjectURL(url), 100);
      },
      error: () => {
        this.feedback.set('No fue posible descargar la boleta. Inténtalo nuevamente.');
        setTimeout(() => this.feedback.set(null), 6000);
      },
    });
  }

  abrirHistorialPagos(): void {
    this.pagosService.getPortalPagos().subscribe({
      next: (res) => {
        const items = Array.isArray(res.data) ? res.data : (res.data?.data || []);
        alert(`Se registran ${items.length} pagos conciliados en la cuenta.`);
      },
    });
  }
}
