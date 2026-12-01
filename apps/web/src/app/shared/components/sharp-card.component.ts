import { Component, input } from '@angular/core';

@Component({
  selector: 'app-sharp-card',
  template: `
    <div
      class="bg-white border border-slate-200/90 rounded-xl shadow-xs transition-all duration-200"
      [class]="cardClasses()"
    >
      @if (title()) {
        <div class="px-5 py-3.5 border-b border-zinc-100 flex items-center justify-between bg-zinc-50/50 rounded-t-xl">
          <h3 class="text-xs font-semibold tracking-tight text-zinc-900">{{ title() }}</h3>
          <ng-content select="[card-header-actions]" />
        </div>
      }
      <div [class]="bodyPadding()">
        <ng-content />
      </div>
      <ng-content select="[card-footer]" />
    </div>
  `,
  host: {
    class: 'block',
  },
})
export class SharpCardComponent {
  readonly title = input<string>();
  readonly bordered = input<boolean>(true);
  readonly elevated = input<boolean>(false);
  readonly accentBorder = input<'none' | 'teal' | 'indigo' | 'amber' | 'neutral'>('none');
  readonly bodyPadding = input<string>('p-5');

  cardClasses(): string {
    const borders = this.bordered() ? 'border-slate-200' : 'border-transparent';
    const shadows = this.elevated() ? 'shadow-xs rounded-lg' : '';

    const accents: Record<string, string> = {
      none: '',
      teal: 'border-l-4 border-l-teal-600',
      indigo: 'border-l-4 border-l-indigo-600',
      amber: 'border-l-4 border-l-amber-500',
      neutral: 'border-l-4 border-l-neutral-900',
    };

    return `${borders} ${shadows} ${accents[this.accentBorder()] || ''}`;
  }
}
