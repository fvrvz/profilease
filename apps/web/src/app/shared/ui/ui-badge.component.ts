import { Component, computed, input } from '@angular/core';
import { cva, type VariantProps } from 'class-variance-authority';
import { cn } from './cn';

const uiBadgeVariants = cva(
  'inline-flex items-center gap-1.5 rounded-full border px-2.5 py-0.5 text-[11px] font-semibold transition-colors select-none',
  {
    variants: {
      variant: {
        default: 'border-transparent bg-slate-900 text-white',
        secondary: 'border-slate-200 bg-slate-100 text-slate-700',
        destructive: 'border-red-200 bg-red-50 text-red-700',
        outline: 'border-slate-200 bg-white text-slate-700',
        success: 'border-emerald-200 bg-emerald-50 text-emerald-700',
        warning: 'border-amber-200 bg-amber-50 text-amber-800',
        info: 'border-blue-200 bg-blue-50 text-blue-700',
      },
    },
    defaultVariants: {
      variant: 'secondary',
    },
  }
);

export type UiBadgeVariant = VariantProps<typeof uiBadgeVariants>['variant'];

@Component({
  selector: 'app-ui-badge',
  standalone: true,
  template: `
    <span [class]="computedClass()">
      <ng-content />
    </span>
  `,
  host: {
    class: 'inline-flex',
  },
})
export class UiBadgeComponent {
  readonly variant = input<UiBadgeVariant>('secondary');
  readonly class = input<string>('');

  readonly computedClass = computed(() =>
    cn(uiBadgeVariants({ variant: this.variant() }), this.class())
  );
}
