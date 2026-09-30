import { Component, EventEmitter, Input, Output, inject, signal } from '@angular/core';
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
  @Input() initialPortal: 'interno' | 'cliente' = 'interno';

  readonly portal = signal<'interno' | 'cliente'>('interno');
  readonly identificador = signal('');
  readonly password = signal('');
  readonly loading = signal(false);
  readonly errorMessage = signal<string | null>(null);

  ngOnInit(): void {
    this.portal.set(this.initialPortal);
  }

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

}
