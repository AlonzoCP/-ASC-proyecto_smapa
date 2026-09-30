import { Component, EventEmitter, Output, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { AuthService } from '../../../core/services/auth.service';

interface ProfileForm {
  nombre: string;
  apellido?: string;
  apellido_paterno?: string;
  apellido_materno?: string;
  email: string;
  telefono?: string;
  direccion?: string;
  comuna?: string;
  departamento?: string;
  password: string;
  password_confirmation: string;
}

@Component({
  selector: 'app-profile-modal',
  standalone: true,
  imports: [FormsModule],
  templateUrl: './profile-modal.component.html',
  styleUrl: './profile-modal.component.scss',
})
export class ProfileModalComponent {
  readonly authService = inject(AuthService);
  @Output() close = new EventEmitter<void>();

  readonly editing = signal(false);
  readonly saving = signal(false);
  readonly error = signal<string | null>(null);
  readonly feedback = signal<string | null>(null);
  readonly form = signal<ProfileForm>({ nombre: '', email: '', password: '', password_confirmation: '' });

  constructor() {
    this.resetForm();
  }

  startEditing(): void {
    this.error.set(null);
    this.feedback.set(null);
    this.resetForm();
    this.editing.set(true);
  }

  update(field: keyof ProfileForm, value: string): void {
    this.form.update((current) => ({ ...current, [field]: value }));
  }

  save(): void {
    this.error.set(null);
    const values = this.form();
    if (!values.email || !values.nombre || !values.password_confirmation && values.password) {
      this.error.set('Completa los campos obligatorios.');
      return;
    }
    if (values.password && values.password !== values.password_confirmation) {
      this.error.set('Las contraseñas no coinciden.');
      return;
    }

    const payload: Record<string, string> = { ...values };
    if (!payload['password']) {
      delete payload['password'];
      delete payload['password_confirmation'];
    }

    this.saving.set(true);
    this.authService.updateProfile(payload).subscribe({
      next: (res) => {
        this.saving.set(false);
        this.editing.set(false);
        this.feedback.set(res.message);
      },
      error: (err) => {
        this.saving.set(false);
        this.error.set(err.error?.message || 'No fue posible actualizar el perfil.');
      },
    });
  }

  logout(): void {
    this.authService.logout().subscribe(() => this.close.emit());
  }

  private resetForm(): void {
    const user = this.authService.currentUser();
    if (!user) return;
    const isClient = user.rol === 'Cliente';
    this.form.set(isClient ? {
      nombre: user.nombre || '',
      apellido_paterno: user.apellido_paterno || user.apellido || '',
      apellido_materno: user.apellido_materno || '',
      email: user.email || '',
      telefono: user.telefono || '',
      direccion: user.direccion || '',
      comuna: user.comuna || '',
      password: '',
      password_confirmation: '',
    } : {
      nombre: user.nombre || '',
      apellido: user.apellido || '',
      email: user.email || '',
      departamento: user.departamento || '',
      password: '',
      password_confirmation: '',
    });
  }
}
