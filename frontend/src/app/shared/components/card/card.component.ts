import { Component, Input } from '@angular/core';

@Component({
  selector: 'app-card',
  standalone: true,
  templateUrl: './card.component.html',
  styleUrl: './card.component.scss',
})
export class CardComponent {
  /** Clases utilitarias adicionales (Tailwind), tal como `className` en React */
  @Input() className = '';
}
