import { Component, OnInit, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { PageShellComponent } from '../../shared/components/page-shell/page-shell.component';
import { CardComponent } from '../../shared/components/card/card.component';
import { BadgeComponent } from '../../shared/components/badge/badge.component';
import { PersonalBackend, PersonalPayload, PersonalRole, PersonalService } from '../../core/services/personal.service';

@Component({
  selector: 'app-personal-screen',
  standalone: true,
  imports: [CommonModule, FormsModule, PageShellComponent, CardComponent, BadgeComponent],
  templateUrl: './personal.component.html',
  styleUrl: './personal.component.scss',
})
export class PersonalComponent implements OnInit {
  private readonly personalService = inject(PersonalService);

  readonly personal = signal<PersonalBackend[]>([]);
  readonly search = signal('');
  readonly rolFilter = signal('');
  readonly selected = signal<PersonalBackend | null>(null);
  readonly modalOpen = signal(false);
  readonly saving = signal(false);
  readonly feedback = signal<string | null>(null);
  readonly error = signal<string | null>(null);

  readonly form = signal<PersonalPayload>(this.emptyForm());

  ngOnInit(): void {
    this.cargar();
  }

  cargar(): void {
    this.personalService.listar(this.search(), this.rolFilter()).subscribe({
      next: (res) => this.personal.set(res.data?.data || []),
      error: (err) => this.error.set(err.error?.message || 'No se pudo cargar el personal.'),
    });
  }

  nuevo(): void {
    this.selected.set(null);
    this.form.set(this.emptyForm());
    this.error.set(null);
    this.modalOpen.set(true);
  }

  editar(user: PersonalBackend): void {
    this.selected.set(user);
    this.form.set({
      nombre: user.nombre,
      apellido: user.apellido,
      email: user.email,
      rol: user.rol,
      departamento: user.departamento,
      estado: user.estado,
    });
    this.error.set(null);
    this.modalOpen.set(true);
  }

  guardar(): void {
    const payload = this.form();
    if (!payload.nombre || !payload.apellido || !payload.email || !payload.departamento || (!this.selected() && !payload.password)) {
      this.error.set('Completa todos los campos obligatorios.');
      return;
    }

    this.saving.set(true);
    const request = this.selected()
      ? this.personalService.actualizar(this.selected()!.id, payload)
      : this.personalService.crear(payload);

    request.subscribe({
      next: (res) => {
        this.saving.set(false);
        this.modalOpen.set(false);
        this.feedback.set(res.message);
        this.cargar();
        setTimeout(() => this.feedback.set(null), 5000);
      },
      error: (err) => {
        this.saving.set(false);
        this.error.set(err.error?.message || 'No se pudo guardar el usuario.');
      },
    });
  }

  cambiarEstado(user: PersonalBackend): void {
    this.personalService.cambiarEstado(user.id).subscribe({
      next: (res) => {
        this.feedback.set(res.message);
        this.cargar();
        setTimeout(() => this.feedback.set(null), 5000);
      },
      error: (err) => this.error.set(err.error?.message || 'No se pudo cambiar el estado.'),
    });
  }

  updateField(field: keyof PersonalPayload, value: string | boolean): void {
    this.form.update((current) => ({ ...current, [field]: value }));
  }

  private emptyForm(): PersonalPayload {
    return {
      nombre: '',
      apellido: '',
      email: '',
      password: '',
      rol: 'Trabajador' as PersonalRole,
      departamento: '',
      estado: true,
    };
  }
}
