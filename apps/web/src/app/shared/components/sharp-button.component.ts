import { Component, input, output } from '@angular/core';
import { cva } from 'class-variance-authority';
import { cn } from '../ui/cn';

export type ButtonVariant = 'primary' | 'secondary' | 'outline' | 'danger' | 'ghost';

const buttonVariants = cva(
  'inline-flex items-center justify-center font-medium tracking-tight text-xs rounded-lg transition-all duration-150 border focus:outline-none focus:ring-2 focus:ring-zinc-900/20 focus:ring-offset-1 disabled:opacity-50 disabled:cursor-not-allowed select-none cursor-pointer active:scale-[0.98]',
  {
    variants: {
      variant: {
        primary: 'bg-blue-600 text-white border-blue-600 hover:bg-blue-700 shadow-xs',
        secondary: 'bg-slate-100 text-slate-900 border-slate-200 hover:bg-slate-200',
        outline: 'bg-white text-slate-900 border-slate-200 hover:bg-slate-50 shadow-2xs',
        danger: 'bg-red-600 text-white border-red-600 hover:bg-red-700 shadow-xs',
        ghost: 'bg-transparent text-slate-700 border-transparent hover:bg-slate-100 hover:text-slate-900',
      },
      size: {
        sm: 'px-3 py-1.5 text-[11px]',
        md: 'px-4 py-2 text-xs',
        lg: 'px-6 py-3 text-sm font-semibold',
      },
      fullWidth: {
        true: 'w-full',
        false: '',
      },
    },
    defaultVariants: {
      variant: 'primary',
      size: 'md',
      fullWidth: false,
    },
  }
);

@Component({
  selector: 'app-sharp-button',
  template: `
    <button
      [type]="type()"
      [disabled]="disabled() || loading()"
      (click)="onClick($event)"
      [class]="buttonClasses()"
    >
      @if (loading()) {
        <svg class="animate-spin -ml-1 mr-2 h-4 w-4 text-current" fill="none" viewBox="0 0 24 24">
          <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
          <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8v8H4z"></path>
        </svg>
      }
      <ng-content />
    </button>
  `,
  host: {
    class: 'inline-block',
  },
})
export class SharpButtonComponent {
  readonly variant = input<ButtonVariant>('primary');
  readonly type = input<'button' | 'submit' | 'reset'>('button');
  readonly disabled = input<boolean>(false);
  readonly loading = input<boolean>(false);
  readonly size = input<'sm' | 'md' | 'lg'>('md');
  readonly fullWidth = input<boolean>(false);

  readonly btnClick = output<MouseEvent>();

  onClick(event: MouseEvent): void {
    if (!this.disabled() && !this.loading()) {
      this.btnClick.emit(event);
    }
  }

  buttonClasses(): string {
    return cn(
      buttonVariants({
        variant: this.variant(),
        size: this.size(),
        fullWidth: this.fullWidth(),
      })
    );
  }
}
