import { Component, input, signal, computed, effect, inject, OnDestroy, PLATFORM_ID } from '@angular/core';
import { isPlatformBrowser } from '@angular/common';
import { form, FormField, required, email, submit } from '@angular/forms/signals';
import { firstValueFrom } from 'rxjs';
import { UserProfile, ServiceItem, AppointmentBooking } from '@profilease/types';
import { AppointmentService } from '@service/appointment.service';
import { CurrencyService } from '@service/currency.service';
import { ToastService } from '@service/toast.service';
import { SharpButtonComponent } from '@shared/components/sharp-button.component';
import { SharpIconComponent } from '@shared/components/sharp-icon.component';

interface DateOption {
  readonly dateString: string; // YYYY-MM-DD
  readonly dayName: string; // e.g. "Monday"
  readonly shortDayName: string;
  readonly displayMonthDay: string; // e.g. "8 Dec" or "Dec 8"
  readonly enabled: boolean;
}

const COUNTRY_LOCALE_MAP: Record<string, { locale: string; timeZone: string }> = {
  in: { locale: 'en-IN', timeZone: 'Asia/Kolkata' },
  india: { locale: 'en-IN', timeZone: 'Asia/Kolkata' },
  us: { locale: 'en-US', timeZone: 'America/New_York' },
  usa: { locale: 'en-US', timeZone: 'America/New_York' },
  'united states': { locale: 'en-US', timeZone: 'America/New_York' },
  gb: { locale: 'en-GB', timeZone: 'Europe/London' },
  uk: { locale: 'en-GB', timeZone: 'Europe/London' },
  'united kingdom': { locale: 'en-GB', timeZone: 'Europe/London' },
  ae: { locale: 'en-AE', timeZone: 'Asia/Dubai' },
  uae: { locale: 'en-AE', timeZone: 'Asia/Dubai' },
  ca: { locale: 'en-CA', timeZone: 'America/Toronto' },
  canada: { locale: 'en-CA', timeZone: 'America/Toronto' },
  au: { locale: 'en-AU', timeZone: 'Australia/Sydney' },
  australia: { locale: 'en-AU', timeZone: 'Australia/Sydney' },
  sg: { locale: 'en-SG', timeZone: 'Asia/Singapore' },
  singapore: { locale: 'en-SG', timeZone: 'Asia/Singapore' },
  de: { locale: 'de-DE', timeZone: 'Europe/Berlin' },
  germany: { locale: 'de-DE', timeZone: 'Europe/Berlin' },
  fr: { locale: 'fr-FR', timeZone: 'Europe/Paris' },
  france: { locale: 'fr-FR', timeZone: 'Europe/Paris' },
};

function isValidTimeZone(tz: string): boolean {
  try {
    Intl.DateTimeFormat(undefined, { timeZone: tz });
    return true;
  } catch {
    return false;
  }
}

@Component({
  selector: 'app-booking-widget',
  imports: [FormField, SharpButtonComponent, SharpIconComponent],
  host: {
    class: 'block my-8',
  },
  templateUrl: './booking-widget.component.html',
})
export class BookingWidgetComponent implements OnDestroy {
  readonly profile = input.required<UserProfile>();
  readonly preselectedServiceId = input<string>();

  protected readonly appointmentService = inject(AppointmentService);
  protected readonly currencyService = inject(CurrencyService);
  private readonly toast = inject(ToastService);
  private readonly platformId = inject(PLATFORM_ID);

  readonly step = signal<number>(1);
  readonly selectedServiceId = signal<string>('');
  readonly selectedDate = signal<string>('');
  readonly selectedTimeSlot = signal<string>('');
  readonly bookedSlots = signal<readonly string[]>([]);
  readonly loadingSlots = signal<boolean>(false);
  readonly confirmedBooking = signal<AppointmentBooking | null>(null);
  readonly nowTick = signal<number>(Date.now());
  private readonly clockTimer: ReturnType<typeof setInterval> | null = null;

  // Signal Form for client intake
  readonly bookingModel = signal({
    clientName: '',
    clientEmail: '',
    clientPhone: '',
    notes: '',
  });

  readonly bookingForm = form(this.bookingModel, (schema) => {
    required(schema.clientName, { message: 'Full Name is required' });
    required(schema.clientEmail, { message: 'Email is required' });
    email(schema.clientEmail, { message: 'Must be a valid email address' });
    required(schema.clientPhone, { message: 'Phone number is required' });
  });

  readonly resolvedLocale = computed<string>(() => {
    const rawCountry = (this.profile().country || '').trim().toLowerCase();
    if (rawCountry && COUNTRY_LOCALE_MAP[rawCountry]) {
      return COUNTRY_LOCALE_MAP[rawCountry].locale;
    }
    if (isPlatformBrowser(this.platformId) && typeof navigator !== 'undefined' && navigator.language) {
      return navigator.language;
    }
    return 'en-IN';
  });

  readonly resolvedTimeZone = computed<string>(() => {
    const explicitTz = (this.profile().timezone || '').trim();
    if (explicitTz && isValidTimeZone(explicitTz)) {
      return explicitTz;
    }
    const rawCountry = (this.profile().country || '').trim().toLowerCase();
    if (rawCountry && COUNTRY_LOCALE_MAP[rawCountry]) {
      return COUNTRY_LOCALE_MAP[rawCountry].timeZone;
    }
    try {
      return Intl.DateTimeFormat().resolvedOptions().timeZone || 'Asia/Kolkata';
    } catch {
      return 'Asia/Kolkata';
    }
  });

  readonly liveLocalTime = computed<string>(() => {
    const tick = this.nowTick();
    try {
      return new Intl.DateTimeFormat(this.resolvedLocale(), {
        timeZone: this.resolvedTimeZone(),
        weekday: 'short',
        day: 'numeric',
        month: 'short',
        hour: 'numeric',
        minute: '2-digit',
        timeZoneName: 'short',
      }).format(new Date(tick));
    } catch {
      return new Date(tick).toLocaleTimeString();
    }
  });

  constructor() {
    if (isPlatformBrowser(this.platformId)) {
      this.clockTimer = setInterval(() => {
        this.nowTick.set(Date.now());
      }, 30000);
    }

    effect(() => {
      const pre = this.preselectedServiceId();
      if (pre) {
        this.selectedServiceId.set(pre);
      } else if (this.profile().services.length > 0 && !this.selectedServiceId()) {
        this.selectedServiceId.set(this.profile().services[0].id);
      }
    });

    effect(() => {
      const dateStr = this.selectedDate();
      const profileId = this.profile().id;
      if (!dateStr || !profileId || !isPlatformBrowser(this.platformId)) {
        this.bookedSlots.set([]);
        return;
      }
      this.loadingSlots.set(true);
      void firstValueFrom(this.appointmentService.getBookedSlots(profileId, dateStr))
        .then((res) => {
          this.bookedSlots.set(Array.isArray(res.bookedSlots) ? res.bookedSlots : []);
          if (this.selectedTimeSlot() && res.bookedSlots.includes(this.selectedTimeSlot())) {
            this.selectedTimeSlot.set('');
          }
        })
        .catch(() => {
          this.bookedSlots.set([]);
        })
        .finally(() => {
          this.loadingSlots.set(false);
        });
    });
  }

  ngOnDestroy(): void {
    if (this.clockTimer) {
      clearInterval(this.clockTimer);
    }
  }

  // Next 14 days availability in practitioner's region/timezone
  readonly availableDates = computed<readonly DateOption[]>(() => {
    const dates: DateOption[] = [];
    const prof = this.profile();
    const locale = this.resolvedLocale();
    const tz = this.resolvedTimeZone();
    const now = new Date(this.nowTick());

    const ymdFormatter = new Intl.DateTimeFormat('en-CA', {
      timeZone: tz,
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    });
    const enDayFormatter = new Intl.DateTimeFormat('en-US', {
      timeZone: tz,
      weekday: 'long',
    });
    const localShortDayFormatter = new Intl.DateTimeFormat(locale, {
      timeZone: tz,
      weekday: 'short',
    });
    const localMonthDayFormatter = new Intl.DateTimeFormat(locale, {
      timeZone: tz,
      day: 'numeric',
      month: 'short',
    });

    for (let i = 1; i <= 14; i++) {
      const d = new Date(now.getTime() + i * 24 * 60 * 60 * 1000);
      const dateString = ymdFormatter.format(d); // YYYY-MM-DD in practitioner's timezone
      const dayOfWeekName = enDayFormatter.format(d);

      const dayConfig = (prof.availability || []).find(
        (a) =>
          (a.day || (a as { dayOfWeek?: string }).dayOfWeek || '').toLowerCase() ===
          dayOfWeekName.toLowerCase()
      );
      const isEnabled = dayConfig ? dayConfig.enabled : false;

      dates.push({
        dateString,
        dayName: dayOfWeekName,
        shortDayName: localShortDayFormatter.format(d),
        displayMonthDay: localMonthDayFormatter.format(d),
        enabled: isEnabled,
      });
    }

    return dates;
  });

  readonly selectedService = computed<ServiceItem | undefined>(() => {
    const id = this.selectedServiceId();
    return this.profile().services.find((s) => s.id === id);
  });

  readonly selectedDateDisplay = computed<string>(() => {
    const dStr = this.selectedDate();
    if (!dStr) return '';
    const d = new Date(`${dStr}T12:00:00Z`);
    try {
      return new Intl.DateTimeFormat(this.resolvedLocale(), {
        timeZone: 'UTC',
        weekday: 'long',
        month: 'short',
        day: 'numeric',
      }).format(d);
    } catch {
      return dStr;
    }
  });

  readonly availableTimeSlots = computed<readonly string[]>(() => {
    const dStr = this.selectedDate();
    if (!dStr) return [];

    const d = new Date(`${dStr}T12:00:00Z`);
    const currentDay = new Intl.DateTimeFormat('en-US', {
      timeZone: 'UTC',
      weekday: 'long',
    }).format(d);

    const config = (this.profile().availability || []).find(
      (a) =>
        (a.day || (a as { dayOfWeek?: string }).dayOfWeek || '').toLowerCase() ===
        currentDay.toLowerCase()
    );
    if (!config || !config.enabled) return [];

    const slots: string[] = [];
    const [startH, startM] = config.startTime.split(':').map(Number);
    const [endH, endM] = config.endTime.split(':').map(Number);
    const duration = config.slotDurationMinutes || 30;

    let currentMinutes = startH * 60 + startM;
    const endMinutes = endH * 60 + endM;

    while (currentMinutes + duration <= endMinutes) {
      const h = Math.floor(currentMinutes / 60);
      const m = currentMinutes % 60;
      const timeStr = `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}`;
      slots.push(timeStr);
      currentMinutes += duration;
    }

    return slots;
  });

  isSlotBooked(slot: string): boolean {
    return this.bookedSlots().includes(slot);
  }

  formatTimeSlot(slot: string): string {
    if (!slot || !slot.includes(':')) return slot;
    const [h, m] = slot.split(':').map(Number);
    const d = new Date(Date.UTC(2026, 0, 1, h, m));
    try {
      return new Intl.DateTimeFormat(this.resolvedLocale(), {
        timeZone: 'UTC',
        hour: 'numeric',
        minute: '2-digit',
        hour12: true,
      }).format(d);
    } catch {
      return slot;
    }
  }

  selectDate(d: string): void {
    this.selectedDate.set(d);
    this.selectedTimeSlot.set('');
  }

  goToStep(n: number): void {
    this.step.set(n);
  }

  onSubmitBooking(e: Event): void {
    e.preventDefault();
    void submit(this.bookingForm, async () => {
      const modelVal = this.bookingModel();
      const slot = this.selectedTimeSlot();
      this.toast.startLoading('Confirming your appointment...');
      try {
        const booking = await firstValueFrom(
          this.appointmentService.book({
            profileId: this.profile().id,
            serviceId: this.selectedServiceId(),
            clientName: modelVal.clientName,
            clientEmail: modelVal.clientEmail,
            clientPhone: modelVal.clientPhone,
            appointmentDate: this.selectedDate(),
            appointmentTime: slot,
            notes: modelVal.notes,
          })
        );
        this.bookedSlots.update((prev) => (prev.includes(slot) ? prev : [...prev, slot]));
        this.confirmedBooking.set(booking);
        this.step.set(4);
        this.toast.showSuccess('Appointment confirmed!');
      } catch (err: unknown) {
        const msg =
          (err as { error?: { error?: string } })?.error?.error ||
          'Unable to complete booking. Please try again.';
        this.toast.showError(msg);
      } finally {
        this.toast.stopLoading();
      }
    });
  }

  resetBooking(): void {
    this.step.set(1);
    this.selectedTimeSlot.set('');
    this.confirmedBooking.set(null);
    this.bookingModel.set({
      clientName: '',
      clientEmail: '',
      clientPhone: '',
      notes: '',
    });
  }
}
