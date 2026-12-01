import { Directive, input } from '@angular/core';
import { cn } from './cn';

@Directive({
  selector: '[uiInput]',
  standalone: true,
  host: {
    '[class]': 'computedClass()',
  },
})
export class UiInputDirective {
  readonly class = input<string>('');

  computedClass(): string {
    return cn(
      'flex w-full rounded-lg border border-slate-200 bg-white px-3.5 py-2.5 text-sm text-slate-900 shadow-2xs transition-colors placeholder:text-slate-400 focus:border-zinc-900 focus:outline-none focus:ring-3 focus:ring-zinc-900/15 disabled:cursor-not-allowed disabled:opacity-50',
      this.class()
    );
  }
}
