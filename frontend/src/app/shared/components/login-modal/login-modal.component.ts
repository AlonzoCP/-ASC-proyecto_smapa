import { Component, EventEmitter, Output, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { AuthService } from '../../../core/services/auth.service';

@Component({
  selector: 'app-login-modal',
  standalone: true,
  imports: [FormsModule],
  templateUrl: './login-modal.component.html',
  styleUrl: './login-modal.component.scss',
})
export class LoginModalComponent {
  private readonly authService = inject(AuthService);

  @Output() close = new EventEmitter<void>();

  readonly portal = signal<'interno' | 'cliente'>('interno');
  readonly identificador = signal('');
  readonly password = signal('admin123');
  readonly loading = signal(false);
  readonly errorMessage = signal<string | null>(null);

  login(): void {
    if (!this.identificador() || !this.password()) {
      this.errorMessage.set('Por favor, ingresa tu identificador y contraseña.');
      return;
    }

    this.loading.set(true);
    this.errorMessage.set(null);

    const loginRequest = this.portal() === 'cliente'
      ? this.authService.loginClient({ identificador: this.identificador(), password: this.password() })
      : this.authService.loginInternal({ email: this.identificador(), password: this.password() });

    loginRequest
      .subscribe({
        next: () => {
          this.loading.set(false);
          this.close.emit();
        },
        error: (err) => {
          this.loading.set(false);
          this.errorMessage.set(
            err.error?.message || 'Error al autenticar. Verifica las credenciales.'
          );
        },
      });
  }

  quickLogin(role: 'admin' | 'operador' | 'cliente'): void {
    if (role === 'admin') {
      this.portal.set('interno');
      this.identificador.set('admin@smapa.cl');
      this.password.set('admin123');
    } else if (role === 'operador') {
      this.portal.set('interno');
      this.identificador.set('operador@smapa.cl');
      this.password.set('operador123');
    } else {
      this.portal.set('cliente');
      this.identificador.set('12345678-9');
      this.password.set('cliente123');
    }
    this.login();
  }
}
