import { Component, OnInit, inject, signal } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { PageShellComponent } from '../../shared/components/page-shell/page-shell.component';
import { CardComponent } from '../../shared/components/card/card.component';
import { BadgeComponent } from '../../shared/components/badge/badge.component';
import { TicketBackend, TicketsService } from '../../core/services/tickets.service';

@Component({
  selector: 'app-tickets-screen',
  standalone: true,
  imports: [CommonModule, FormsModule, PageShellComponent, CardComponent, BadgeComponent],
  templateUrl: './tickets.component.html',
  styleUrl: './tickets.component.scss',
})
export class TicketsComponent implements OnInit {
  private readonly ticketsService = inject(TicketsService);

  readonly tickets = signal<TicketBackend[]>([]);
  readonly selected = signal<TicketBackend | null>(null);
  readonly estadoFilter = signal('');
  readonly departamento = signal('');
  readonly prioridad = signal('Media');
  readonly respuesta = signal('');
  readonly estadoResolucion = signal<'En Proceso' | 'Resuelto' | 'Cerrado'>('En Proceso');
  readonly loading = signal(false);
  readonly feedback = signal<string | null>(null);
  readonly error = signal<string | null>(null);

  ngOnInit(): void { this.cargar(); }

  cargar(): void {
    this.loading.set(true);
    this.ticketsService.getInternalTickets().subscribe({
      next: (res) => {
        const items = Array.isArray(res.data) ? res.data : (res.data?.data || []);
        this.tickets.set(this.estadoFilter() ? items.filter((ticket) => ticket.estado === this.estadoFilter()) : items);
        this.loading.set(false);
      },
      error: (err) => { this.loading.set(false); this.error.set(err.error?.message || 'No se pudieron cargar los tickets.'); },
    });
  }

  seleccionar(ticket: TicketBackend): void {
    this.selected.set(ticket);
    this.departamento.set(ticket.departamento_asignado || '');
    this.prioridad.set(ticket.prioridad || 'Media');
    this.respuesta.set(ticket.respuesta || '');
    this.estadoResolucion.set(ticket.estado === 'Pendiente' ? 'En Proceso' : (ticket.estado as 'En Proceso' | 'Resuelto' | 'Cerrado'));
  }

  asignar(): void {
    const ticket = this.selected();
    if (!ticket || !this.departamento()) return;
    this.ticketsService.asignarInternal(ticket.id, {
      departamento_asignado: this.departamento(),
      prioridad: this.prioridad(),
    }).subscribe({ next: (res) => this.actualizado(res.message), error: (err) => this.error.set(err.error?.message || 'No se pudo asignar el ticket.') });
  }

  resolver(): void {
    const ticket = this.selected();
    if (!ticket || this.respuesta().trim().length < 5) return;
    this.ticketsService.resolverInternal(ticket.id, {
      respuesta: this.respuesta(),
      estado: this.estadoResolucion(),
    }).subscribe({ next: (res) => this.actualizado(res.message), error: (err) => this.error.set(err.error?.message || 'No se pudo actualizar el ticket.') });
  }

  private actualizado(message: string): void {
    this.feedback.set(message);
    this.cargar();
    setTimeout(() => this.feedback.set(null), 5000);
  }
}
