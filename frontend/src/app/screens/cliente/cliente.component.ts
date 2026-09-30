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

interface DetailedClientForm {
  nombre: string; apellido_paterno: string; apellido_materno: string; email: string; telefono: string; direccion: string; comuna: string;
  direccion_servicio: string; comuna_servicio: string; tipo_servicio: string; numero_factibilidad: string; proyecto_aprobado: string;
  numero_aprobacion: string; fecha_aprobacion: string; numero_serie: string; marca: string; modelo: string; tipo_medidor: string;
  fecha_instalacion: string; lectura_inicial: number;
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
  readonly terminoBusqueda = signal('');
  readonly buscando = signal(false);

  // Cliente actual
  readonly clienteActual = signal<ClienteBackend | null>(null);
  readonly clientes = signal<ClienteBackend[]>([]);
  readonly cargandoClientes = signal(false);
  readonly errorClientes = signal<string | null>(null);
  readonly numeroCuenta = signal('');
  readonly medidorSerie = signal('');

  // Modales
  readonly modalReclamoAbierto = signal(false);
  readonly modalConvenioAbierto = signal(false);
  readonly modalEdicionAbierto = signal(false);
  readonly modoEdicionDetallada = signal(false);
  readonly guardandoEdicion = signal(false);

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
    monto_total: 0,
    pie_inicial: 0,
    cantidad_cuotas: 6,
  });

  readonly feedbackMsg = signal<string | null>(null);
  readonly edicionForm = signal({ nombre: '', apellido_paterno: '', apellido_materno: '', email: '', telefono: '', direccion: '', comuna: '' });
  readonly edicionDetallada = signal<DetailedClientForm>({
    nombre: '', apellido_paterno: '', apellido_materno: '', email: '', telefono: '', direccion: '', comuna: '', direccion_servicio: '', comuna_servicio: '', tipo_servicio: 'Residencial', numero_factibilidad: '', proyecto_aprobado: '', numero_aprobacion: '', fecha_aprobacion: '', numero_serie: '', marca: '', modelo: '', tipo_medidor: '', fecha_instalacion: '', lectura_inicial: 0,
  });

  readonly tabs: { id: TabId; label: string }[] = [
    { id: 'lecturas', label: 'Historial de Lecturas' },
    { id: 'facturas', label: 'Facturas Emitidas' },
    { id: 'convenios', label: 'Convenios Activos' },
  ];

  readonly summaryStats = signal<SummaryStat[]>([]);

  readonly lecturas = signal<Lectura[]>([]);

  readonly facturas = signal<Factura[]>([]);

  readonly convenios = signal<Convenio[]>([]);

  readonly reclamosCliente = signal<ReclamoCliente[]>([]);

  ngOnInit(): void {
    this.listarClientes();
  }

  listarClientes(): void {
    this.cargandoClientes.set(true);
    this.errorClientes.set(null);
    this.clienteService.listar().subscribe({
      next: (res) => {
        this.clientes.set(res.data?.data || []);
        this.cargandoClientes.set(false);
      },
      error: (err) => {
        this.cargandoClientes.set(false);
        this.errorClientes.set(err.error?.message || 'No se pudo cargar la lista de clientes.');
      },
    });
  }

  buscarCliente(): void {
    const term = this.terminoBusqueda().trim();
    if (!term) {
      this.clienteActual.set(null);
      this.listarClientes();
      return;
    }

    this.buscando.set(true);
    this.clienteService.buscar(term).subscribe({
      next: (res) => {
        this.buscando.set(false);
        this.clientes.set(res.data || []);
        if (res.data?.length === 1) this.seleccionarCliente(res.data[0]);
        else this.clienteActual.set(null);
      },
      error: () => this.buscando.set(false),
    });
  }

  seleccionarCliente(cliente: ClienteBackend): void {
    this.clienteActual.set(cliente);
    const cuenta = cliente.cuentas?.[0] || null;
    this.numeroCuenta.set(cuenta?.numero_cuenta || 'Sin cuenta asociada');
    this.medidorSerie.set(cuenta?.medidor?.numero_serie || 'Sin medidor asociado');
    this.summaryStats.set(cuenta ? [
      {
        label: 'Saldo Pendiente',
        value: `$${Number(cuenta.saldo_actual || 0).toLocaleString('es-CL')}`,
        sub: Number(cuenta.saldo_actual) > 0 ? 'Regularizar pago' : 'Cuenta al día',
        color: Number(cuenta.saldo_actual) > 0 ? 'var(--c-amber)' : 'var(--c-green)',
      },
      { label: 'Consumo Promedio', value: 'Sin datos', sub: 'Requiere lecturas registradas', color: 'var(--c-blue)' },
      { label: 'Convenio Activo', value: 'Sin datos', sub: 'Consultar convenios', color: 'var(--c-green)' },
      { label: 'Estado Servicio', value: cuenta.estado, sub: cuenta.tipo_servicio, color: 'var(--c-navy)' },
    ] : []);
    this.cargarDatosCliente(cliente.id);
  }

  volverALista(): void {
    this.clienteActual.set(null);
    this.terminoBusqueda.set('');
    this.summaryStats.set([]);
    this.numeroCuenta.set('');
    this.medidorSerie.set('');
    this.listarClientes();
  }

  editarCliente(): void {
    const cliente = this.clienteActual();
    if (!cliente) return;
    this.edicionForm.set({
      nombre: cliente.nombre,
      apellido_paterno: cliente.apellido_paterno,
      apellido_materno: cliente.apellido_materno,
      email: cliente.email,
      telefono: cliente.telefono,
      direccion: cliente.direccion,
      comuna: cliente.comuna,
    });
    const cuenta = cliente.cuentas?.[0];
    this.edicionDetallada.set({
      ...this.edicionForm(),
      direccion_servicio: cuenta?.direccion_servicio || '', comuna_servicio: cuenta?.comuna || '', tipo_servicio: cuenta?.tipo_servicio || 'Residencial',
      numero_factibilidad: (cuenta as any)?.numero_factibilidad || '', proyecto_aprobado: (cuenta as any)?.proyecto_aprobado || '', numero_aprobacion: (cuenta as any)?.numero_aprobacion || '', fecha_aprobacion: (cuenta as any)?.fecha_aprobacion || '',
      numero_serie: cuenta?.medidor?.numero_serie || '', marca: cuenta?.medidor?.marca || '', modelo: cuenta?.medidor?.modelo || '', tipo_medidor: cuenta?.medidor?.tipo || '', fecha_instalacion: cuenta?.medidor?.fecha_instalacion || '', lectura_inicial: Number(cuenta?.medidor?.lectura_inicial || 0),
    });
    this.modoEdicionDetallada.set(false);
    this.modalEdicionAbierto.set(true);
  }

  guardarEdicion(): void {
    const cliente = this.clienteActual();
    if (!cliente) return;
    this.guardandoEdicion.set(true);
    const request = this.modoEdicionDetallada()
      ? this.clienteService.actualizarDetallado(cliente.id, { ...this.edicionDetallada() })
      : this.clienteService.actualizar(cliente.id, this.edicionForm());
    request.subscribe({
      next: (res) => {
        this.guardandoEdicion.set(false);
        this.modalEdicionAbierto.set(false);
        this.seleccionarCliente(res.data);
        this.feedbackMsg.set(res.message);
        setTimeout(() => this.feedbackMsg.set(null), 5000);
      },
      error: (err) => {
        this.guardandoEdicion.set(false);
        alert(err.error?.message || 'No se pudo actualizar el cliente.');
      },
    });
  }

  updateEdicion(field: keyof ReturnType<typeof this.edicionForm>, value: string): void {
    this.edicionForm.update((current) => ({ ...current, [field]: value }));
  }

  updateEdicionDetallada(field: keyof DetailedClientForm, value: string | number): void {
    this.edicionDetallada.update((current) => ({ ...current, [field]: value }));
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
              vence: f.fecha_vencimiento || 'Sin fecha',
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

  // Registro de solicitudes y reclamos históricos.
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

    const clienteId = this.clienteActual()?.id;
    if (!clienteId) return;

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

  // Suscribir convenio en cuotas.
  guardarConvenio(): void {
    const c = this.convenioForm();
    const cuentaId = this.clienteActual()?.cuentas?.[0]?.id;
    if (!cuentaId) return;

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
