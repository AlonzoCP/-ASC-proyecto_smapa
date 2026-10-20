import { Component, EventEmitter, Input, Output, computed, inject, signal } from '@angular/core';
import { SCREENS, ScreenDef } from '../../tokens/design-tokens';
import { AuthService } from '../../../core/services/auth.service';
import { LoginModalComponent } from '../login-modal/login-modal.component';
import { ProfileModalComponent } from '../profile-modal/profile-modal.component';

@Component({
  selector: 'app-top-nav',
  standalone: true,
  imports: [LoginModalComponent, ProfileModalComponent],
  templateUrl: './top-nav.component.html',
  styleUrl: './top-nav.component.scss',
})
export class TopNavComponent {
  readonly authService = inject(AuthService);

  @Input({ required: true }) active!: string;
  @Output() activeChange = new EventEmitter<string>();

  readonly screens = computed<ScreenDef[]>(() => {
    const portal = this.authService.portal();
    if (portal === 'sucursal_virtual') {
      return SCREENS.filter((screen) => screen.id === 'sucursal');
    }
    if (portal === 'gestion_interna') {
      const role = this.authService.role();
      return SCREENS.filter((screen) => screen.id !== 'sucursal' && (screen.id !== 'personal' || role === 'Administrador'));
    }
    return [];
  });
  readonly showLoginModal = signal(false);
  readonly showProfileModal = signal(false);

  select(screenId: string): void {
    this.activeChange.emit(screenId);
  }

  get userInitials(): string {
    const user = this.authService.currentUser();
    if (!user) return '??';
    const first = user.nombre ? user.nombre.charAt(0) : '';
    const last = user.apellido ? user.apellido.charAt(0) : '';
    return (first + last).toUpperCase() || 'SM';
  }

  toggleLoginModal(): void {
    this.showLoginModal.update((v) => !v);
  }

  toggleProfileModal(): void {
    this.showProfileModal.update((v) => !v);
  }

  logout(): void {
    this.authService.logout().subscribe();
  }
}
