import { Component, input, model } from '@angular/core';
import { CommonModule } from '@angular/common';
import { SharpIconComponent } from '../components/sharp-icon.component';

@Component({
  selector: 'app-ui-checkbox',
  standalone: true,
  imports: [CommonModule, SharpIconComponent],
  template: `
    <label
      class="inline-flex items-center gap-2.5 select-none"
      [class.cursor-pointer]="!disabled()"
      [class.cursor-not-allowed]="disabled()"
      [class.opacity-50]="disabled()"
    >
      <button
        type="button"
        role="checkbox"
        [attr.aria-checked]="checked()"
        [attr.aria-label]="ariaLabel() || label() || 'Toggle option'"
        [disabled]="disabled()"
        (click)="toggle()"
        class="flex h-4.5 w-4.5 shrink-0 items-center justify-center rounded-md border transition-all focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-blue-500/30 cursor-pointer disabled:cursor-not-allowed"
        [class.bg-blue-600]="checked()"
        [class.border-blue-600]="checked()"
        [class.text-white]="checked()"
        [class.shadow-2xs]="checked()"
        [class.bg-white]="!checked()"
        [class.border-slate-300]="!checked()"
        [class.hover:border-slate-400]="!checked() && !disabled()"
      >
        @if (checked()) {
          <app-sharp-icon name="check" customClass="w-3 h-3" />
        }
      </button>
      @if (label()) {
        <span class="text-xs font-medium text-slate-800">{{ label() }}</span>
      }
      <ng-content />
    </label>
  `,
})
export class UiCheckboxComponent {
  readonly checked = model<boolean>(false);
  readonly label = input<string>('');
  readonly ariaLabel = input<string>('');
  readonly disabled = input<boolean>(false);

  toggle(): void {
    if (this.disabled()) return;
    this.checked.set(!this.checked());
  }
}
