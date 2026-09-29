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

  readonly email = signal('admin@smapa.cl');
  readonly password = signal('admin123');
  readonly loading = signal(false);
  readonly errorMessage = signal<string | null>(null);

  login(): void {
    if (!this.email() || !this.password()) {
      this.errorMessage.set('Por favor, ingresa correo y contraseña.');
      return;
    }

    this.loading.set(true);
    this.errorMessage.set(null);

    this.authService
      .login({
        email: this.email(),
        password: this.password(),
      })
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
      this.email.set('admin@smapa.cl');
      this.password.set('admin123');
    } else if (role === 'operador') {
      this.email.set('operador@smapa.cl');
      this.password.set('operador123');
    } else {
      this.email.set('cliente@smapa.cl');
      this.password.set('cliente123');
    }
    this.login();
  }
}
