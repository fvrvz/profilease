import { Component, inject, signal, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { form, FormField, required, submit } from '@angular/forms/signals';
import { firstValueFrom } from 'rxjs';
import { DayAvailability, WeekDay } from '@profilease/types';
import { ClientAuthService } from '@service/client-auth.service';
import { CurrencyService } from '@service/currency.service';
import { ToastService } from '@service/toast.service';
import { SharpButtonComponent } from '@shared/components/sharp-button.component';
import { SharpSelectComponent, SharpSelectOption } from '@shared/components/sharp-select.component';
import { UiTimezoneSelectComponent } from '@shared/ui/ui-timezone-select.component';
import { UiTimeSelectComponent } from '@shared/ui/ui-time-select.component';
import { UiDatePickerComponent } from '@shared/ui/ui-date-picker.component';
import { UiCheckboxComponent } from '@shared/ui/ui-checkbox.component';
import { UiBadgeComponent } from '@shared/ui/ui-badge.component';

@Component({
  selector: 'app-portal-availability',
  imports: [
    CommonModule,
    FormField,
    SharpButtonComponent,
    SharpSelectComponent,
    UiTimezoneSelectComponent,
    UiTimeSelectComponent,
    UiDatePickerComponent,
    UiCheckboxComponent,
    UiBadgeComponent,
  ],
  templateUrl: './portal-availability.component.html',
})
export class PortalAvailabilityComponent implements OnInit {
  private readonly clientAuth = inject(ClientAuthService);
  private readonly toast = inject(ToastService);
  protected readonly currencyService = inject(CurrencyService);

  readonly currentProfile = this.clientAuth.currentProfile;
  readonly saveSuccess = signal<boolean>(false);

  readonly slotDurationOptions: readonly SharpSelectOption[] = [
    { value: '15', label: '15 mins' },
    { value: '30', label: '30 mins' },
    { value: '45', label: '45 mins' },
    { value: '60', label: '60 mins' },
    { value: '90', label: '90 mins' },
  ];

  readonly regionalState = signal({
    country: 'United States',
    currency: 'USD',
    timezone: 'America/New_York',
    timingsNote: 'Monday - Friday: 09:00 - 17:00 EST',
  });

  readonly regionalForm = form(this.regionalState, (schema) => {
    required(schema.country, { message: 'Country is required' });
    required(schema.currency, { message: 'Currency is required' });
    required(schema.timezone, { message: 'Timezone is required' });
  });

  readonly weeklySchedule = signal<DayAvailability[]>([]);
  readonly blockedDates = signal<string[]>([]);
  readonly newBlockedDate = signal<string>('');

  ngOnInit(): void {
    const p = this.currentProfile();
    if (p) {
      this.blockedDates.set([...(p.blockedDates || [])]);
      this.regionalState.set({
        country: p.country || 'United States',
        currency: p.currency || 'USD',
        timezone: p.timezone || 'America/New_York',
        timingsNote: p.timingsNote || '',
      });

      if (p.availability && p.availability.length > 0) {
        this.weeklySchedule.set([...p.availability]);
      } else {
        const days: WeekDay[] = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
        this.weeklySchedule.set(
          days.map((d) => ({
            day: d,
            enabled: d !== 'Saturday' && d !== 'Sunday',
            startTime: '09:00',
            endTime: '17:00',
            slotDurationMinutes: 30,
          }))
        );
      }
    }
  }

  onSaveRegional(event: Event): void {
    event.preventDefault();
    void submit(this.regionalForm, async () => {
      const val = this.regionalState();
      this.toast.startLoading('Saving regional settings...');
      try {
        await firstValueFrom(
          this.clientAuth.updateProfile({
            country: val.country,
            currency: val.currency,
            timezone: val.timezone,
            timingsNote: val.timingsNote,
          })
        );
        this.saveSuccess.set(true);
        this.toast.showSuccess('Regional settings saved!');
        setTimeout(() => this.saveSuccess.set(false), 3000);
      } catch {
        this.toast.showError('Failed to save regional settings.');
      } finally {
        this.toast.stopLoading();
      }
    });
  }

  toggleDay(index: number): void {
    const list = [...this.weeklySchedule()];
    list[index] = { ...list[index], enabled: !list[index].enabled };
    this.weeklySchedule.set(list);
  }

  updateDayTime(index: number, key: 'startTime' | 'endTime', event: Event): void {
    const target = event.target as HTMLInputElement;
    this.updateDayTimeValue(index, key, target.value);
  }

  updateDayTimeValue(index: number, key: 'startTime' | 'endTime', val: string): void {
    const list = [...this.weeklySchedule()];
    list[index] = { ...list[index], [key]: val };
    this.weeklySchedule.set(list);
  }

  updateDayDuration(index: number, event: Event): void {
    const target = event.target as HTMLSelectElement;
    const list = [...this.weeklySchedule()];
    list[index] = { ...list[index], slotDurationMinutes: Number(target.value) || 30 };
    this.weeklySchedule.set(list);
  }

  updateDurationValue(index: number, val: string): void {
    const list = [...this.weeklySchedule()];
    list[index] = { ...list[index], slotDurationMinutes: Number(val) || 30 };
    this.weeklySchedule.set(list);
  }

  onCurrencySelect(val: string): void {
    this.regionalState.update((s) => ({ ...s, currency: val }));
  }

  onTimezoneSelect(val: string): void {
    this.regionalState.update((s) => ({ ...s, timezone: val }));
  }

  saveAvailabilitySchedule(): void {
    this.toast.startLoading('Saving weekly availability...');
    this.clientAuth
      .updateProfile({
        availability: this.weeklySchedule(),
        blockedDates: this.blockedDates(),
      } as Record<string, unknown>)
      .subscribe({
        next: () => {
          this.toast.stopLoading();
          this.toast.showSuccess('Schedule & blocked dates saved!');
        },
        error: () => {
          this.toast.stopLoading();
          this.toast.showError('Failed to save weekly schedule.');
        },
      });
  }

  addBlockedDate(dateStr: string): void {
    const clean = dateStr.trim();
    if (!clean) return;
    if (!this.blockedDates().includes(clean)) {
      this.blockedDates.update((list) => [...list, clean].sort());
      this.saveAvailabilitySchedule();
    }
    this.newBlockedDate.set('');
  }

  removeBlockedDate(dateStr: string): void {
    this.blockedDates.update((list) => list.filter((d) => d !== dateStr));
    this.saveAvailabilitySchedule();
  }
}
