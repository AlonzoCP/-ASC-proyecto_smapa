import { Component, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { PageShellComponent } from '../../shared/components/page-shell/page-shell.component';
import { CardComponent } from '../../shared/components/card/card.component';
import { ClienteService, EnrolamientoPayload } from '../../core/services/cliente.service';

@Component({
  selector: 'app-enrolamiento-screen',
  standalone: true,
  imports: [CommonModule, FormsModule, PageShellComponent, CardComponent],
  templateUrl: './enrolamiento.component.html',
  styleUrl: './enrolamiento.component.scss',
})
export class EnrolamientoComponent {
  private readonly clienteService = inject(ClienteService);

  readonly form = signal<EnrolamientoPayload>(this.emptyForm());
  readonly saving = signal(false);
  readonly feedback = signal<string | null>(null);
  readonly error = signal<string | null>(null);

  update(field: keyof EnrolamientoPayload, value: string | number): void {
    this.form.update((current) => ({ ...current, [field]: value }));
  }

  guardar(): void {
    this.error.set(null);
    this.feedback.set(null);
    const payload = this.form();

    if (payload.password !== payload.password_confirmation) {
      this.error.set('Las contraseñas no coinciden.');
      return;
    }

    this.saving.set(true);
    this.clienteService.enrolar(payload).subscribe({
      next: (res) => {
        this.saving.set(false);
        this.feedback.set(`${res.message} Cuenta asignada: ${res.data.cuenta.numero_cuenta}.`);
        this.form.set(this.emptyForm());
      },
      error: (err) => {
        this.saving.set(false);
        this.error.set(err.error?.message || 'No fue posible completar el enrolamiento.');
      },
    });
  }

  private emptyForm(): EnrolamientoPayload {
    return {
      rut: '', nombre: '', apellido_paterno: '', apellido_materno: '', email: '', password: '', password_confirmation: '',
      telefono: '', direccion: '', comuna: '', direccion_servicio: '', comuna_servicio: '', tipo_servicio: 'Residencial',
      numero_factibilidad: '', proyecto_aprobado: '', numero_aprobacion: '', fecha_aprobacion: '', observacion_enrolamiento: '',
      numero_serie: '', marca: '', modelo: '', tipo_medidor: '', fecha_instalacion: '', lectura_inicial: 0,
    };
  }
}
