import { Component, Input } from '@angular/core';

@Component({
  selector: 'app-page-shell',
  standalone: true,
  templateUrl: './page-shell.component.html',
  styleUrl: './page-shell.component.scss',
})
export class PageShellComponent {
  @Input({ required: true }) title!: string;
  @Input({ required: true }) subtitle!: string;
  /** Fecha opcional mostrada como chip en la esquina superior derecha */
  @Input() date?: string;
}
