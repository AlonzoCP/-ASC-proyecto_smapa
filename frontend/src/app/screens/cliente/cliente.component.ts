import { Component, OnInit, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { PageShellComponent } from '../../shared/components/page-shell/page-shell.component';
import { CardComponent } from '../../shared/components/card/card.component';
import { BadgeComponent } from '../../shared/components/badge/badge.component';
import { Convenio, Factura, Lectura, ReclamoCliente } from '../../shared/models/models';
import { ClienteService, ClienteBackend } from '../../core/services/cliente.service';
import { TicketsService } from '../../core/services/tickets.service';
import { FacturasService } from '../../core/services/facturas.service';
import { LecturasService } from '../../core/services/lecturas.service';
import { PagosService } from '../../core/services/pagos.service';

type TabId = 'lecturas' | 'facturas' | 'convenios' | 'reclamos';

interface SummaryStat {
  label: string;
  value: string;
  sub: string;
  color: string;
}

@Component({
  selector: 'app-cliente-screen',
  standalone: true,
  imports: [CommonModule, FormsModule, PageShellComponent, CardComponent, BadgeComponent],
  templateUrl: './cliente.component.html',
  styleUrl: './cliente.component.scss',
})
export class ClienteComponent implements OnInit {
  private readonly clienteService = inject(ClienteService);
  private readonly ticketsService = inject(TicketsService);
  private readonly facturasService = inject(FacturasService);
  private readonly lecturasService = inject(LecturasService);
  private readonly pagosService = inject(PagosService);

  readonly tab = signal<TabId>('lecturas');
  readonly terminoBusqueda = signal('12345678-9');
  readonly buscando = signal(false);

  // Cliente actual
  readonly clienteActual = signal<ClienteBackend | null>(null);
  readonly numeroCuenta = signal('CTA-001234');
  readonly medidorSerie = signal('MED-998877');

  // Modales
  readonly modalReclamoAbierto = signal(false);
  readonly modalConvenioAbierto = signal(false);

  // Formulario Reclamo
  readonly reclamoForm = signal({
    tipo: 'Reclamo',
    categoria: 'Fuga en Red',
    titulo: '',
    descripcion: '',
    prioridad: 'Media',
  });

  // Formulario Convenio
  readonly convenioForm = signal({
    monto_total: 109000,
    pie_inicial: 21800,
    cantidad_cuotas: 6,
  });

  readonly feedbackMsg = signal<string | null>(null);

  readonly tabs: { id: TabId; label: string }[] = [
    { id: 'lecturas', label: 'Historial de Lecturas' },
    { id: 'facturas', label: 'Facturas Emitidas' },
    { id: 'convenios', label: 'Convenios Activos' },
    { id: 'reclamos', label: 'Registro de Reclamos' },
  ];

  readonly summaryStats = signal<SummaryStat[]>([
    { label: 'Saldo Pendiente', value: '$38.450', sub: 'Vence 25 Sep 2026', color: 'var(--c-amber)' },
    { label: 'Consumo Promedio', value: '19.6 m³', sub: 'Últimos 12 meses', color: 'var(--c-blue)' },
    { label: 'Convenio Activo', value: '$21.800', sub: '6 cuotas restantes', color: 'var(--c-green)' },
    { label: 'Último Pago', value: '$41.200', sub: 'Ago 2026 — Pagado', color: 'var(--c-gray-400)' },
  ]);

  readonly lecturas = signal<Lectura[]>([
    { fecha: '09/09/2026', lectura: '03847', consumo: '18 m³', anomalia: false },
    { fecha: '08/08/2026', lectura: '03829', consumo: '21 m³', anomalia: false },
    { fecha: '07/07/2026', lectura: '03808', consumo: '19 m³', anomalia: false },
  ]);

  readonly facturas = signal<Factura[]>([
    { folio: 'BL-2026-09-04821', periodo: 'Sep 2026', monto: '$38.450', vence: '25/09/2026', estado: 'Pendiente' },
    { folio: 'BL-2026-08-04103', periodo: 'Ago 2026', monto: '$41.200', vence: '25/08/2026', estado: 'Pagada' },
  ]);

  readonly convenios = signal<Convenio[]>([
    { id: 'CVN-2026-118', tipo: 'Convenio de Pago en Cuotas', cuotas: '6 cuotas', monto: '$21.800/mes', saldo: '$109.000', estado: 'Vigente' },
  ]);

  readonly reclamosCliente = signal<ReclamoCliente[]>([
    { ticket: 'RCL-2198', tipo: 'Consumo elevado mes Jun', fecha: '03/06/2026', estado: 'Cerrado' },
  ]);

  ngOnInit(): void {
    this.buscarCliente();
  }

  buscarCliente(): void {
    const term = this.terminoBusqueda().trim();
    if (!term) return;

    this.buscando.set(true);
    this.clienteService.buscar(term).subscribe({
      next: (res) => {
        this.buscando.set(false);
        if (res.data && res.data.length > 0) {
          const cli = res.data[0];
          this.clienteActual.set(cli);

          const cuenta = cli.cuentas && cli.cuentas.length > 0 ? cli.cuentas[0] : null;
          if (cuenta) {
            this.numeroCuenta.set(cuenta.numero_cuenta);
            this.summaryStats.set([
              {
                label: 'Saldo Pendiente',
                value: `$${cuenta.saldo_actual ? cuenta.saldo_actual.toLocaleString('es-CL') : '0'}`,
                sub: cuenta.saldo_actual > 0 ? 'Regularizar pago' : 'Cuenta al día',
                color: cuenta.saldo_actual > 0 ? 'var(--c-amber)' : 'var(--c-green)',
              },
              { label: 'Consumo Promedio', value: '20.0 m³', sub: 'Últimos 12 meses', color: 'var(--c-blue)' },
              { label: 'Convenio Activo', value: '$21.800', sub: '6 cuotas restantes', color: 'var(--c-green)' },
              { label: 'Estado Servicio', value: cuenta.estado, sub: cuenta.tipo_servicio, color: 'var(--c-navy)' },
            ]);
          }

          this.cargarDatosCliente(cli.id);
        }
      },
      error: () => this.buscando.set(false),
    });
  }

  cargarDatosCliente(clienteId: number): void {
    // 1. Cargar tickets
    this.ticketsService.getTickets().subscribe({
      next: (res) => {
        const items = Array.isArray(res.data) ? res.data : (res.data?.data || []);
        if (items.length > 0) {
          this.reclamosCliente.set(
            items.map((t: any) => ({
              ticket: t.numero_ticket,
              tipo: `${t.categoria || t.tipo} - ${t.titulo}`,
              fecha: new Date(t.fecha_creacion).toLocaleDateString('es-CL'),
              estado: t.estado,
            }))
          );
        }
      },
    });

    // 2. Cargar facturas
    this.facturasService.getFacturas().subscribe({
      next: (res) => {
        const items = Array.isArray(res.data) ? res.data : (res.data?.data || []);
        if (items.length > 0) {
          this.facturas.set(
            items.map((f: any) => ({
              folio: f.numero || f.folio,
              periodo: f.periodo || 'Mensual',
              monto: `$${f.total ? f.total.toLocaleString('es-CL') : '0'}`,
              vence: f.fecha_vencimiento || '25/09/2026',
              estado: f.estado === 'Emitida' ? 'Pendiente' : f.estado,
            }))
          );
        }
      },
    });

    // 3. Cargar lecturas
    this.lecturasService.getLecturas().subscribe({
      next: (res) => {
        const items = Array.isArray(res.data) ? res.data : (res.data?.data || []);
        if (items.length > 0) {
          this.lecturas.set(
            items.map((l: any) => ({
              fecha: new Date(l.fecha_lectura).toLocaleDateString('es-CL'),
              lectura: String(l.valor),
              consumo: `${l.consumo} m³`,
              anomalia: !!l.es_atipica,
            }))
          );
        }
      },
    });
  }

  setTab(id: TabId): void {
    this.tab.set(id);
  }

  facturaVariant(estado: Factura['estado']): 'green' | 'amber' | 'red' {
    if (estado === 'Pagada') return 'green';
    if (estado === 'Pendiente') return 'amber';
    return 'red';
  }

  // RU 03 / RU 05 / RU 14: Registrar Reclamo con derivación automática
  guardarReclamo(): void {
    const f = this.reclamoForm();
    if (!f.titulo || !f.descripcion) {
      alert('Por favor ingrese el título y la descripción del reclamo.');
      return;
    }

    if (f.descripcion.trim().length < 10) {
      alert('La descripción debe contener al menos 10 caracteres para detallar el problema.');
      return;
    }

    const clienteId = this.clienteActual()?.id || 1;

    this.ticketsService
      .crearTicket({
        cliente_id: clienteId,
        tipo: f.tipo as any,
        categoria: f.categoria,
        canal: 'Presencial',
        titulo: f.titulo,
        descripcion: f.descripcion,
        prioridad: f.prioridad,
      })
      .subscribe({
        next: (res) => {
          this.modalReclamoAbierto.set(false);
          this.feedbackMsg.set(
            `Ticket ${res.data.numero_ticket} registrado y derivado automáticamente a: ${res.data.departamento_asignado}`
          );
          setTimeout(() => this.feedbackMsg.set(null), 6000);
          this.cargarDatosCliente(clienteId);
          this.tab.set('reclamos');
        },
        error: (err) => alert(err.error?.message || 'Error al registrar reclamo.'),
      });
  }

  // RU 26: Suscribir convenio en cuotas
  guardarConvenio(): void {
    const c = this.convenioForm();
    const cuentaId = this.clienteActual()?.cuentas?.[0]?.id || 1;

    this.pagosService
      .crearConvenio({
        cuenta_id: cuentaId,
        monto_inicial: c.pie_inicial,
        cantidad_cuotas: c.cantidad_cuotas,
      })
      .subscribe({
        next: (res) => {
          this.modalConvenioAbierto.set(false);
          this.feedbackMsg.set(`Convenio suscrito exitosamente: ${res.message || 'Convenio generado en cuotas.'}`);
          setTimeout(() => this.feedbackMsg.set(null), 6000);
          this.convenios.update((prev) => [
            {
              id: res.data?.numero_convenio || 'CVN-2026-NUEVO',
              tipo: 'Convenio de Pago en Cuotas',
              cuotas: `${c.cantidad_cuotas} cuotas`,
              monto: `$${Math.round((c.monto_total - c.pie_inicial) / c.cantidad_cuotas).toLocaleString('es-CL')}/mes`,
              saldo: `$${(c.monto_total - c.pie_inicial).toLocaleString('es-CL')}`,
              estado: 'Vigente',
            },
            ...prev,
          ]);
          this.tab.set('convenios');
        },
        error: (err) => alert(err.error?.message || 'Error al generar convenio.'),
      });
  }
}
