import { Component, EventEmitter, Input, Output } from '@angular/core';
import { SCREENS, ScreenDef } from '../../tokens/design-tokens';

@Component({
  selector: 'app-top-nav',
  standalone: true,
  templateUrl: './top-nav.component.html',
  styleUrl: './top-nav.component.scss',
})
export class TopNavComponent {
  @Input({ required: true }) active!: string;
  @Output() activeChange = new EventEmitter<string>();

  readonly screens: ScreenDef[] = SCREENS;

  select(screenId: string): void {
    this.activeChange.emit(screenId);
  }
}
