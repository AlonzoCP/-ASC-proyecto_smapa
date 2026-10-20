import { Component, OnInit, effect, inject, signal } from '@angular/core';
import { TopNavComponent } from './shared/components/top-nav/top-nav.component';
import { DashboardComponent } from './screens/dashboard/dashboard.component';
import { ClienteComponent } from './screens/cliente/cliente.component';
import { LecturasComponent } from './screens/lecturas/lecturas.component';
import { FacturacionComponent } from './screens/facturacion/facturacion.component';
import { SucursalComponent } from './screens/sucursal/sucursal.component';
import { TicketsComponent } from './screens/tickets/tickets.component';
import { PersonalComponent } from './screens/personal/personal.component';
import { EnrolamientoComponent } from './screens/enrolamiento/enrolamiento.component';
import { LoginModalComponent } from './shared/components/login-modal/login-modal.component';
import { AuthService } from './core/services/auth.service';

type ScreenId = 'dashboard' | 'clientes' | 'tickets' | 'lecturas' | 'facturacion' | 'personal' | 'enrolamiento' | 'sucursal';

/**
 * Componente raíz: mantiene qué pantalla está activa y gestiona la sesión inicial.
 */
@Component({
  selector: 'app-root',
  standalone: true,
  imports: [
    TopNavComponent,
    DashboardComponent,
    ClienteComponent,
    LecturasComponent,
    FacturacionComponent,
    SucursalComponent,
    TicketsComponent,
    PersonalComponent,
    EnrolamientoComponent,
    LoginModalComponent,
  ],
  templateUrl: './app.component.html',
  styleUrl: './app.component.scss',
})
export class AppComponent implements OnInit {
  readonly authService = inject(AuthService);

  readonly screen = signal<ScreenId>(this.getStoredScreen());
  readonly landingLoginOpen = signal(false);
  readonly landingPortal = signal<'interno' | 'cliente'>('interno');

  constructor() {
    effect(() => {
      const portal = this.authService.portal();
      if (portal === 'sucursal_virtual') {
        this.screen.set('sucursal');
      } else if (
        portal === 'gestion_interna' &&
        (this.screen() === 'sucursal' || (this.screen() === 'personal' && this.authService.role() !== 'Administrador'))
      ) {
        this.screen.set('dashboard');
      }
    });
  }

  ngOnInit(): void {
    // La sesión debe iniciarse explícitamente desde el portal correspondiente.
  }

  onScreenChange(id: string): void {
    const requestedScreen = id as ScreenId;
    if (this.authService.portal() === 'sucursal_virtual' && requestedScreen !== 'sucursal') return;
    if (this.authService.portal() === 'gestion_interna' && requestedScreen === 'sucursal') return;
    if (requestedScreen === 'personal' && this.authService.role() !== 'Administrador') return;
    this.screen.set(requestedScreen);
    this.persistScreen(requestedScreen);
  }

  openLandingLogin(portal: 'interno' | 'cliente'): void {
    this.landingPortal.set(portal);
    this.landingLoginOpen.set(true);
  }

  private getStoredScreen(): ScreenId {
    try {
      const stored = localStorage.getItem('smapa_active_screen');
      const valid: ScreenId[] = ['dashboard', 'clientes', 'tickets', 'lecturas', 'facturacion', 'personal', 'enrolamiento', 'sucursal'];
      return stored && valid.includes(stored as ScreenId) ? stored as ScreenId : 'dashboard';
    } catch {
      return 'dashboard';
    }
  }

  private persistScreen(screen: ScreenId): void {
    try { localStorage.setItem('smapa_active_screen', screen); } catch { /* storage unavailable */ }
  }
}
