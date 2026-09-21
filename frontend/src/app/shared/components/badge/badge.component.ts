import { Component, Input } from '@angular/core';
import { BadgeVariant } from '../../tokens/design-tokens';

@Component({
  selector: 'app-badge',
  standalone: true,
  templateUrl: './badge.component.html',
  styleUrl: './badge.component.scss',
})
export class BadgeComponent {
  @Input({ required: true }) label!: string;
  @Input({ required: true }) variant!: BadgeVariant;
}
