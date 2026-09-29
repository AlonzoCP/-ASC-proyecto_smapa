import { Component, OnInit, inject, signal } from '@angular/core';
import { TopNavComponent } from './shared/components/top-nav/top-nav.component';
import { DashboardComponent } from './screens/dashboard/dashboard.component';
import { ClienteComponent } from './screens/cliente/cliente.component';
import { LecturasComponent } from './screens/lecturas/lecturas.component';
import { FacturacionComponent } from './screens/facturacion/facturacion.component';
import { SucursalComponent } from './screens/sucursal/sucursal.component';
import { AuthService } from './core/services/auth.service';

type ScreenId = 'dashboard' | 'clientes' | 'lecturas' | 'facturacion' | 'sucursal';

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
  ],
  templateUrl: './app.component.html',
  styleUrl: './app.component.scss',
})
export class AppComponent implements OnInit {
  private readonly authService = inject(AuthService);

  readonly screen = signal<ScreenId>('dashboard');

  ngOnInit(): void {
    // Si no hay sesión en localStorage, iniciar sesión automáticamente con Admin de prueba
    if (!this.authService.isAuthenticated()) {
      this.authService.login({ email: 'admin@smapa.cl', password: 'admin123' }).subscribe({
        next: () => console.log('Sesión inicial de prueba iniciada como Admin'),
        error: (err) => console.warn('No se pudo autologear, se requerirá login manual:', err),
      });
    }
  }

  onScreenChange(id: string): void {
    this.screen.set(id as ScreenId);
  }
}
