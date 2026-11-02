import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { PageShellComponent } from '../../shared/components/page-shell/page-shell.component';
import { BadgeComponent } from '../../shared/components/badge/badge.component';
import { LecturasService } from '../../core/services/lecturas.service';
import { HttpClient } from '@angular/common/http';
import { environment } from '../../../environments/environment';

interface MedidorActivo {
  id: number;
  numero_serie: string;
  cliente: string;
  direccion: string;
  lectura_anterior: number;
  promedio_historico: number;
  estado: string;
}

@Component({
  selector: 'app-lecturas-screen',
  standalone: true,
  imports: [FormsModule, PageShellComponent, BadgeComponent],
  templateUrl: './lecturas.component.html',
  styleUrl: './lecturas.component.scss',
})
export class LecturasComponent implements OnInit {
  private readonly lecturasService = inject(LecturasService);
  private readonly http = inject(HttpClient);
  private readonly baseUrl = environment.apiUrl;

  readonly medidor = signal<MedidorActivo>({
    id: 0,
    numero_serie: '',
    cliente: '',
    direccion: '',
    lectura_anterior: 0,
    promedio_historico: 0,
    estado: '',
  });
  readonly codigoMedidor = signal('');
  readonly medidorEncontrado = signal(false);
  readonly buscandoMedidor = signal(false);
  readonly errorBusqueda = signal<string | null>(null);

  /** Valor del input de lectura */
  readonly lectura = signal('');
  readonly fotoFile = signal<File | null>(null);
  readonly incidencia = signal('');
  readonly enviando = signal(false);
  readonly mensajeRespuesta = signal<{ tipo: 'success' | 'warning' | 'error'; texto: string } | null>(null);

  readonly promedio = computed(() => this.medidor().promedio_historico);
  readonly lecturaAnterior = computed(() => this.medidor().lectura_anterior);

  readonly consumoActual = computed<number | null>(() => {
    const raw = this.lectura();
    if (!raw) return null;
    const num = parseFloat(raw);
    return isNaN(num) ? null : num - this.lecturaAnterior();
  });

  // Aviso previo (referencia rápida para el operador). Solo se muestra si el
  // medidor tiene promedio: sin historial no hay con qué comparar. La decisión
  // final la toma la IA en el backend al confirmar la lectura.
  readonly esAnomaliaAlta = computed(() => {
    const c = this.consumoActual();
    return c !== null && this.promedio() > 0 && c > this.promedio() * 2;
  });

  readonly esAnomaliaMedia = computed(() => {
    const c = this.consumoActual();
    return c !== null && this.promedio() > 0 && c > this.promedio() * 1.5 && !this.esAnomaliaAlta();
  });

  readonly esConsumoBajo = computed(() => {
    const c = this.consumoActual();
    return c !== null && c >= 0 && this.promedio() > 0 && c < this.promedio() * 0.3;
  });

  readonly porcentajePromedio = computed(() => {
    const c = this.consumoActual();
    return c !== null && this.promedio() > 0 ? Math.round((c / this.promedio()) * 100) : 0;
  });

  readonly inputBorderColor = computed(() => {
    if (this.esAnomaliaAlta()) return 'var(--c-red)';
    if (this.esAnomaliaMedia() || this.esConsumoBajo()) return 'var(--c-amber)';
    if (this.lectura()) return 'var(--c-green)';
    return 'var(--c-gray-200)';
  });

  ngOnInit(): void {
  }

  buscarMedidor(): void {
    const codigo = this.codigoMedidor().trim();
    if (!codigo) {
      this.errorBusqueda.set('Ingresa el código o número de serie del medidor.');
      return;
    }

    this.buscandoMedidor.set(true);
    this.errorBusqueda.set(null);
    this.medidorEncontrado.set(false);
    this.http.get<any>(`${this.baseUrl}/medidores/buscar`, { params: { codigo } }).subscribe({
      next: (res) => {
        const m = res.data;
        const cuenta = m.cuenta;
        const cliente = cuenta?.cliente;
        this.medidor.set({
          id: m.id,
          numero_serie: m.numero_serie,
          cliente: cliente ? `${cliente.nombre} ${cliente.apellido_paterno}` : '',
          direccion: cuenta?.direccion_servicio || '',
          lectura_anterior: Number(m.lectura_actual ?? m.lectura_inicial ?? 0),
          promedio_historico: Number(m.promedio_historico ?? 0),
          estado: m.estado || '',
        });
        this.medidorEncontrado.set(true);
        this.buscandoMedidor.set(false);
      },
      error: (err) => {
        this.buscandoMedidor.set(false);
        this.errorBusqueda.set(err.error?.message || 'No se encontró un medidor con ese código.');
        this.medidor.set({ id: 0, numero_serie: '', cliente: '', direccion: '', lectura_anterior: 0, promedio_historico: 0, estado: '' });
      },
    });
  }

  onLecturaChange(value: string): void {
    this.lectura.set(value);
    this.mensajeRespuesta.set(null);
  }

  onFileSelected(event: Event): void {
    const input = event.target as HTMLInputElement;
    if (input.files && input.files[0]) {
      this.fotoFile.set(input.files[0]);
    }
  }

  quitarFoto(): void {
    this.fotoFile.set(null);
  }

  confirmarLectura(): void {
    if (!this.medidor().id) {
      this.mensajeRespuesta.set({ tipo: 'error', texto: 'No hay un medidor disponible para registrar la lectura.' });
      return;
    }

    const valorNum = parseFloat(this.lectura());
    if (isNaN(valorNum)) {
      this.mensajeRespuesta.set({ tipo: 'error', texto: 'Ingrese una lectura numérica válida.' });
      return;
    }

    if (valorNum < this.lecturaAnterior()) {
      this.mensajeRespuesta.set({
        tipo: 'error',
        texto: `La lectura (${valorNum} m³) no puede ser menor a la lectura anterior (${this.lecturaAnterior()} m³).`,
      });
      return;
    }

    this.enviando.set(true);
    this.mensajeRespuesta.set(null);

    this.lecturasService
      .registrarLectura({
        medidor_id: this.medidor().id,
        valor: valorNum,
        tipo_lectura: 'Manual',
        origen: 'Dispositivo Móvil',
        incidencia: this.incidencia() || undefined,
        observacion: this.esAnomaliaAlta() ? 'Consumo fuera de rango detectado en terreno' : undefined,
        imagen: this.fotoFile(),
      })
      .subscribe({
        next: (res) => {
          this.enviando.set(false);
          const esAtipica = res.data?.es_atipica;
          this.mensajeRespuesta.set({
            tipo: esAtipica ? 'warning' : 'success',
            texto: res.message || 'Lectura registrada correctamente.',
          });

          // Actualizar medidor
          this.medidor.update((prev) => ({
            ...prev,
            lectura_anterior: valorNum,
          }));

          // Resetear formulario
          this.lectura.set('');
          this.fotoFile.set(null);
          this.incidencia.set('');
        },
        error: (err) => {
          this.enviando.set(false);
          this.mensajeRespuesta.set({
            tipo: 'error',
            texto: err.error?.message || 'Error al comunicar con el backend de SMAPA.',
          });
        },
      });
  }
}
