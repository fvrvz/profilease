import { Component, input } from '@angular/core';
import { cva } from 'class-variance-authority';
import { cn } from '../ui/cn';

export type BadgeVariant = 'neutral' | 'teal' | 'indigo' | 'amber' | 'green' | 'red';

const badgeVariants = cva(
  'inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-[11px] font-medium border select-none',
  {
    variants: {
      variant: {
        neutral: 'bg-zinc-100 text-zinc-800 border-zinc-200',
        teal: 'bg-teal-50 text-teal-800 border-teal-200',
        indigo: 'bg-slate-100 text-indigo-800 border-indigo-200',
        amber: 'bg-amber-50 text-amber-800 border-amber-200',
        green: 'bg-emerald-50 text-emerald-800 border-emerald-200',
        red: 'bg-red-50 text-red-800 border-red-200',
      },
    },
    defaultVariants: {
      variant: 'neutral',
    },
  }
);

@Component({
  selector: 'app-sharp-badge',
  template: `
    <span [class]="badgeClasses()">
      <ng-content />
    </span>
  `,
  host: {
    class: 'inline-block',
  },
})
export class SharpBadgeComponent {
  readonly variant = input<BadgeVariant>('neutral');

  badgeClasses(): string {
    return cn(badgeVariants({ variant: this.variant() }));
  }
}
