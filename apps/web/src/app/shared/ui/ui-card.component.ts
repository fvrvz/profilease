import { Component, input } from '@angular/core';
import { cn } from './cn';

@Component({
  selector: 'app-ui-card',
  standalone: true,
  template: `
    <div [class]="cardClass()">
      @if (title()) {
        <div class="px-5 py-4 border-b border-slate-100 flex items-center justify-between gap-3">
          <div>
            <h3 class="text-sm font-semibold text-slate-900 tracking-tight">{{ title() }}</h3>
            @if (description()) {
              <p class="text-xs text-slate-500 mt-0.5">{{ description() }}</p>
            }
          </div>
          <ng-content select="[card-actions]" />
        </div>
      }
      <div [class]="bodyClass()">
        <ng-content />
      </div>
    </div>
  `,
})
export class UiCardComponent {
  readonly title = input<string>('');
  readonly description = input<string>('');
  readonly class = input<string>('');
  readonly bodyClass = input<string>('p-5');

  cardClass(): string {
    return cn('bg-white border border-slate-200/80 rounded-2xl shadow-xs pf-animate-in', this.class());
  }
}
