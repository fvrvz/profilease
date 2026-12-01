import {
  Component,
  ElementRef,
  HostListener,
  computed,
  input,
  model,
  output,
  signal,
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { SharpIconComponent } from '../components/sharp-icon.component';

interface CalendarDay {
  readonly iso: string;
  readonly day: number;
  readonly inCurrentMonth: boolean;
  readonly isToday: boolean;
  readonly isDisabled: boolean;
}

const WEEKDAYS = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'] as const;
const MONTHS = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
] as const;

@Component({
  selector: 'app-ui-date-picker',
  standalone: true,
  imports: [CommonModule, SharpIconComponent],
  template: `
    <div class="relative w-full">
      @if (label()) {
        <label class="block text-xs font-semibold text-slate-800 mb-1.5">{{ label() }}</label>
      }
      <button
        type="button"
        [disabled]="disabled()"
        (click)="toggleOpen()"
        class="w-full min-w-[175px] flex items-center justify-between gap-2 px-3 py-2 rounded-lg border border-slate-200 bg-white text-xs text-slate-900 shadow-2xs transition-colors hover:border-slate-300 focus:outline-none focus:ring-2 focus:ring-blue-500/20 focus:border-blue-500 disabled:opacity-50 disabled:cursor-not-allowed cursor-pointer"
      >
        <span class="flex items-center gap-2 truncate">
          <app-sharp-icon name="calendar" customClass="w-3.5 h-3.5 text-slate-400 shrink-0" />
          <span [class.text-slate-400]="!value()">
            {{ formattedDisplay() || placeholder() }}
          </span>
        </span>
        <app-sharp-icon name="chevron-down" customClass="w-3.5 h-3.5 text-slate-400 shrink-0" />
      </button>

      @if (isOpen()) {
        <div
          class="absolute right-0 sm:left-0 z-50 mt-1.5 w-72 rounded-xl border border-slate-200 bg-white p-3 shadow-lg"
        >
          <!-- Month Header -->
          <div class="flex items-center justify-between mb-3">
            <button
              type="button"
              (click)="prevMonth()"
              class="p-1.5 rounded-lg border border-slate-200 text-slate-600 hover:bg-slate-50 cursor-pointer"
              aria-label="Previous month"
            >
              <app-sharp-icon name="arrow-left" customClass="w-3.5 h-3.5" />
            </button>
            <span class="text-xs font-semibold text-slate-900">
              {{ monthLabel() }} {{ viewYear() }}
            </span>
            <button
              type="button"
              (click)="nextMonth()"
              class="p-1.5 rounded-lg border border-slate-200 text-slate-600 hover:bg-slate-50 cursor-pointer"
              aria-label="Next month"
            >
              <app-sharp-icon name="arrow-right" customClass="w-3.5 h-3.5" />
            </button>
          </div>

          <!-- Weekday labels -->
          <div class="grid grid-cols-7 gap-1 mb-1">
            @for (wd of weekdays; track wd) {
              <div class="text-center text-[10px] font-semibold text-slate-400 py-1">{{ wd }}</div>
            }
          </div>

          <!-- Calendar Grid -->
          <div class="grid grid-cols-7 gap-1">
            @for (cell of calendarDays(); track cell.iso) {
              <button
                type="button"
                [disabled]="cell.isDisabled"
                (click)="selectDate(cell)"
                class="h-8 w-full rounded-lg text-xs font-medium transition-colors flex items-center justify-center cursor-pointer disabled:opacity-30 disabled:cursor-not-allowed"
                [class.bg-blue-600]="value() === cell.iso"
                [class.text-white]="value() === cell.iso"
                [class.font-semibold]="value() === cell.iso || cell.isToday"
                [class.bg-blue-50]="value() !== cell.iso && cell.isToday"
                [class.text-blue-700]="value() !== cell.iso && cell.isToday"
                [class.text-slate-900]="value() !== cell.iso && !cell.isToday && cell.inCurrentMonth"
                [class.text-slate-300]="value() !== cell.iso && !cell.inCurrentMonth"
                [class.hover:bg-slate-100]="value() !== cell.iso && !cell.isDisabled"
              >
                {{ cell.day }}
              </button>
            }
          </div>
        </div>
      }
    </div>
  `,
})
export class UiDatePickerComponent {
  readonly value = model<string>('');
  readonly label = input<string>('');
  readonly placeholder = input<string>('Pick a date');
  readonly minDate = input<string>('');
  readonly disabled = input<boolean>(false);
  readonly dateChange = output<string>();

  readonly weekdays = WEEKDAYS;
  readonly isOpen = signal<boolean>(false);

  private readonly now = new Date();
  readonly viewYear = signal<number>(this.now.getFullYear());
  readonly viewMonth = signal<number>(this.now.getMonth());

  constructor(private readonly elementRef: ElementRef) {}

  readonly monthLabel = computed(() => MONTHS[this.viewMonth()]);

  readonly formattedDisplay = computed(() => {
    const val = this.value();
    if (!val) return '';
    const [y, m, d] = val.split('-').map(Number);
    if (!y || !m || !d) return val;
    const date = new Date(y, m - 1, d);
    return date.toLocaleDateString('en-US', {
      month: 'short',
      day: 'numeric',
      year: 'numeric',
    });
  });

  readonly calendarDays = computed<CalendarDay[]>(() => {
    const year = this.viewYear();
    const month = this.viewMonth();
    const firstDay = new Date(year, month, 1).getDay();
    const daysInMonth = new Date(year, month + 1, 0).getDate();
    const prevMonthDays = new Date(year, month, 0).getDate();
    const todayIso = this.toIso(this.now.getFullYear(), this.now.getMonth(), this.now.getDate());
    const min = this.minDate();

    const cells: CalendarDay[] = [];

    for (let i = firstDay - 1; i >= 0; i--) {
      const d = prevMonthDays - i;
      const prevDate = new Date(year, month - 1, d);
      const iso = this.toIso(prevDate.getFullYear(), prevDate.getMonth(), prevDate.getDate());
      cells.push({
        iso,
        day: d,
        inCurrentMonth: false,
        isToday: iso === todayIso,
        isDisabled: Boolean(min && iso < min),
      });
    }

    for (let d = 1; d <= daysInMonth; d++) {
      const iso = this.toIso(year, month, d);
      cells.push({
        iso,
        day: d,
        inCurrentMonth: true,
        isToday: iso === todayIso,
        isDisabled: Boolean(min && iso < min),
      });
    }

    const remaining = 42 - cells.length;
    for (let d = 1; d <= remaining; d++) {
      const nextDate = new Date(year, month + 1, d);
      const iso = this.toIso(nextDate.getFullYear(), nextDate.getMonth(), nextDate.getDate());
      cells.push({
        iso,
        day: d,
        inCurrentMonth: false,
        isToday: iso === todayIso,
        isDisabled: Boolean(min && iso < min),
      });
    }

    return cells;
  });

  toggleOpen(): void {
    if (this.disabled()) return;
    if (!this.isOpen() && this.value()) {
      const [y, m] = this.value().split('-').map(Number);
      if (y && m) {
        this.viewYear.set(y);
        this.viewMonth.set(m - 1);
      }
    }
    this.isOpen.update((v) => !v);
  }

  prevMonth(): void {
    if (this.viewMonth() === 0) {
      this.viewMonth.set(11);
      this.viewYear.update((y) => y - 1);
    } else {
      this.viewMonth.update((m) => m - 1);
    }
  }

  nextMonth(): void {
    if (this.viewMonth() === 11) {
      this.viewMonth.set(0);
      this.viewYear.update((y) => y + 1);
    } else {
      this.viewMonth.update((m) => m + 1);
    }
  }

  selectDate(cell: CalendarDay): void {
    if (cell.isDisabled) return;
    this.value.set(cell.iso);
    this.dateChange.emit(cell.iso);
    this.isOpen.set(false);
  }

  @HostListener('document:click', ['$event'])
  onDocumentClick(event: MouseEvent): void {
    if (!this.elementRef.nativeElement.contains(event.target)) {
      this.isOpen.set(false);
    }
  }

  private toIso(year: number, monthZero: number, day: number): string {
    return `${year}-${(monthZero + 1).toString().padStart(2, '0')}-${day.toString().padStart(2, '0')}`;
  }
}
