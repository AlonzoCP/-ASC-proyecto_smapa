import { Component, signal } from '@angular/core';
import { TopNavComponent } from './shared/components/top-nav/top-nav.component';
import { DashboardComponent } from './screens/dashboard/dashboard.component';
import { ClienteComponent } from './screens/cliente/cliente.component';
import { LecturasComponent } from './screens/lecturas/lecturas.component';
import { FacturacionComponent } from './screens/facturacion/facturacion.component';
import { SucursalComponent } from './screens/sucursal/sucursal.component';

type ScreenId = 'dashboard' | 'clientes' | 'lecturas' | 'facturacion' | 'sucursal';

/**
 * Componente raíz. Equivalente al `export default function App()` de React:
 * mantiene qué pantalla está activa y la renderiza junto al TopNav.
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
export class AppComponent {
  readonly screen = signal<ScreenId>('dashboard');

  onScreenChange(id: string): void {
    this.screen.set(id as ScreenId);
  }
}
