import { Component, computed, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { PageShellComponent } from '../../shared/components/page-shell/page-shell.component';
import { BadgeComponent } from '../../shared/components/badge/badge.component';

const PROMEDIO = 19.6;
const LECTURA_ANTERIOR = 3829;

@Component({
  selector: 'app-lecturas-screen',
  standalone: true,
  imports: [FormsModule, PageShellComponent, BadgeComponent],
  templateUrl: './lecturas.component.html',
  styleUrl: './lecturas.component.scss',
})
export class LecturasComponent {
  readonly promedio = PROMEDIO;
  readonly lecturaAnterior = LECTURA_ANTERIOR;

  /** Valor del input, como string tal como en el formulario original */
  readonly lectura = signal('');
  readonly foto = signal(false);

  readonly consumoActual = computed<number | null>(() => {
    const raw = this.lectura();
    if (!raw) return null;
    return parseInt(raw, 10) - LECTURA_ANTERIOR;
  });

  readonly esAnomaliaAlta = computed(() => {
    const c = this.consumoActual();
    return c !== null && c > PROMEDIO * 2;
  });

  readonly esAnomaliaMedia = computed(() => {
    const c = this.consumoActual();
    return c !== null && c > PROMEDIO * 1.5 && !this.esAnomaliaAlta();
  });

  readonly porcentajePromedio = computed(() => {
    const c = this.consumoActual();
    return c !== null ? Math.round((c / PROMEDIO) * 100) : 0;
  });

  readonly inputBorderColor = computed(() => {
    if (this.esAnomaliaAlta()) return 'var(--c-red)';
    if (this.esAnomaliaMedia()) return 'var(--c-amber)';
    if (this.lectura()) return 'var(--c-green)';
    return 'var(--c-gray-200)';
  });

  onLecturaChange(value: string): void {
    this.lectura.set(value);
  }

  toggleFoto(): void {
    this.foto.update((v) => !v);
  }
}
