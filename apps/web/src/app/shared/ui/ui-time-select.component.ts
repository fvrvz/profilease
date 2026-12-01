import { Component, computed, input, model, output } from '@angular/core';
import { CommonModule } from '@angular/common';
import { SharpSelectComponent, SharpSelectOption } from '../components/sharp-select.component';

function formatTime24To12(hhmm: string): string {
  const [hStr, mStr] = hhmm.split(':');
  const h = Number(hStr);
  if (Number.isNaN(h) || !mStr) return hhmm;
  const period = h >= 12 ? 'PM' : 'AM';
  const hour12 = h % 12 === 0 ? 12 : h % 12;
  return `${hour12.toString().padStart(2, '0')}:${mStr} ${period}`;
}

const TIME_SLOTS: readonly SharpSelectOption[] = Array.from({ length: 48 }, (_, i) => {
  const totalMinutes = i * 30;
  const hours = Math.floor(totalMinutes / 60);
  const mins = totalMinutes % 60;
  const value = `${hours.toString().padStart(2, '0')}:${mins.toString().padStart(2, '0')}`;
  return {
    value,
    label: formatTime24To12(value),
    icon: 'clock',
  };
});

@Component({
  selector: 'app-ui-time-select',
  standalone: true,
  imports: [CommonModule, SharpSelectComponent],
  template: `
    <app-sharp-select
      [options]="timeOptions()"
      [value]="value()"
      [label]="label()"
      [placeholder]="placeholder()"
      [disabled]="disabled()"
      [searchable]="false"
      (selectionChange)="onSelect($event)"
    />
  `,
})
export class UiTimeSelectComponent {
  readonly value = model<string>('09:00');
  readonly label = input<string>('');
  readonly placeholder = input<string>('Select time');
  readonly disabled = input<boolean>(false);
  readonly selectionChange = output<string>();

  readonly timeOptions = computed<readonly SharpSelectOption[]>(() => {
    const current = this.value();
    if (!current || TIME_SLOTS.some((opt) => opt.value === current)) {
      return TIME_SLOTS;
    }
    return [{ value: current, label: formatTime24To12(current), icon: 'clock' }, ...TIME_SLOTS];
  });

  onSelect(val: string): void {
    this.value.set(val);
    this.selectionChange.emit(val);
  }
}
