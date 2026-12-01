import { Directive, input } from '@angular/core';
import { cva, type VariantProps } from 'class-variance-authority';
import { cn } from './cn';

export const uiButtonVariants = cva(
  'inline-flex items-center justify-center gap-2 whitespace-nowrap rounded-lg text-xs font-semibold transition-all duration-150 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-indigo-500/30 focus-visible:ring-offset-1 disabled:pointer-events-none disabled:opacity-50 active:scale-[0.98] cursor-pointer select-none',
  {
    variants: {
      variant: {
        primary: 'bg-blue-600 text-white hover:bg-zinc-800 shadow-xs',
        secondary: 'bg-slate-100 text-slate-900 hover:bg-slate-200',
        outline: 'border border-slate-200 bg-white text-slate-800 hover:bg-slate-50 shadow-2xs',
        destructive: 'bg-red-600 text-white hover:bg-red-700 shadow-xs',
        ghost: 'text-slate-700 hover:bg-slate-100 hover:text-slate-900',
      },
      size: {
        sm: 'h-8 px-3 text-[11px]',
        md: 'h-9 px-4 py-2 text-xs',
        lg: 'h-11 px-6 text-sm',
      },
    },
    defaultVariants: {
      variant: 'primary',
      size: 'md',
    },
  }
);

export type UiButtonVariant = NonNullable<VariantProps<typeof uiButtonVariants>['variant']>;
export type UiButtonSize = NonNullable<VariantProps<typeof uiButtonVariants>['size']>;

@Directive({
  selector: '[uiButton]',
  standalone: true,
  host: {
    '[class]': 'computedClass()',
  },
})
export class UiButtonDirective {
  readonly variant = input<UiButtonVariant>('primary');
  readonly size = input<UiButtonSize>('md');
  readonly class = input<string>('');

  computedClass(): string {
    return cn(uiButtonVariants({ variant: this.variant(), size: this.size() }), this.class());
  }
}
