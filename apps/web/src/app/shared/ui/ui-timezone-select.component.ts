import { Component, computed, input, model, output } from '@angular/core';
import { CommonModule } from '@angular/common';
import { SharpSelectComponent, SharpSelectOption } from '../components/sharp-select.component';

const COMMON_TIMEZONES: readonly SharpSelectOption[] = [
  { value: 'Pacific/Honolulu', label: '(UTC-10:00) Hawaii', sublabel: 'Honolulu' },
  { value: 'America/Anchorage', label: '(UTC-09:00) Alaska Time', sublabel: 'Anchorage' },
  { value: 'America/Los_Angeles', label: '(UTC-08:00) Pacific Time (US & Canada)', sublabel: 'Los Angeles, Seattle, Vancouver' },
  { value: 'America/Denver', label: '(UTC-07:00) Mountain Time (US & Canada)', sublabel: 'Denver, Phoenix, Calgary' },
  { value: 'America/Chicago', label: '(UTC-06:00) Central Time (US & Canada)', sublabel: 'Chicago, Dallas, Mexico City' },
  { value: 'America/New_York', label: '(UTC-05:00) Eastern Time (US & Canada)', sublabel: 'New York, Miami, Toronto' },
  { value: 'America/Sao_Paulo', label: '(UTC-03:00) Brasilia Time', sublabel: 'São Paulo, Rio de Janeiro' },
  { value: 'Europe/London', label: '(UTC+00:00) Greenwich Mean Time', sublabel: 'London, Dublin, Lisbon' },
  { value: 'Europe/Paris', label: '(UTC+01:00) Central European Time', sublabel: 'Paris, Berlin, Madrid, Rome' },
  { value: 'Africa/Cairo', label: '(UTC+02:00) Eastern European Time', sublabel: 'Cairo, Athens, Bucharest' },
  { value: 'Africa/Johannesburg', label: '(UTC+02:00) South Africa Standard Time', sublabel: 'Johannesburg, Cape Town' },
  { value: 'Asia/Riyadh', label: '(UTC+03:00) Arabia Standard Time', sublabel: 'Riyadh, Doha, Kuwait' },
  { value: 'Asia/Dubai', label: '(UTC+04:00) Gulf Standard Time', sublabel: 'Dubai, Abu Dhabi, Muscat' },
  { value: 'Asia/Karachi', label: '(UTC+05:00) Pakistan Standard Time', sublabel: 'Karachi, Lahore, Islamabad' },
  { value: 'Asia/Kolkata', label: '(UTC+05:30) India Standard Time', sublabel: 'Mumbai, New Delhi, Bengaluru' },
  { value: 'Asia/Dhaka', label: '(UTC+06:00) Bangladesh Standard Time', sublabel: 'Dhaka' },
  { value: 'Asia/Bangkok', label: '(UTC+07:00) Indochina Time', sublabel: 'Bangkok, Jakarta, Ho Chi Minh' },
  { value: 'Asia/Singapore', label: '(UTC+08:00) Singapore & Malaysia Time', sublabel: 'Singapore, Kuala Lumpur, Manila' },
  { value: 'Asia/Shanghai', label: '(UTC+08:00) China Standard Time', sublabel: 'Beijing, Shanghai, Hong Kong' },
  { value: 'Asia/Tokyo', label: '(UTC+09:00) Japan Standard Time', sublabel: 'Tokyo, Osaka' },
  { value: 'Asia/Seoul', label: '(UTC+09:00) Korea Standard Time', sublabel: 'Seoul' },
  { value: 'Australia/Sydney', label: '(UTC+10:00) Australian Eastern Time', sublabel: 'Sydney, Melbourne, Brisbane' },
  { value: 'Pacific/Auckland', label: '(UTC+12:00) New Zealand Standard Time', sublabel: 'Auckland, Wellington' },
];

@Component({
  selector: 'app-ui-timezone-select',
  standalone: true,
  imports: [CommonModule, SharpSelectComponent],
  template: `
    <app-sharp-select
      [options]="timezoneOptions()"
      [value]="value()"
      [label]="label()"
      [placeholder]="placeholder()"
      [disabled]="disabled()"
      [searchable]="true"
      (selectionChange)="onSelect($event)"
    />
  `,
})
export class UiTimezoneSelectComponent {
  readonly value = model<string>('America/New_York');
  readonly label = input<string>('');
  readonly placeholder = input<string>('Select timezone...');
  readonly disabled = input<boolean>(false);
  readonly selectionChange = output<string>();

  readonly timezoneOptions = computed<readonly SharpSelectOption[]>(() => {
    const current = this.value();
    if (!current || COMMON_TIMEZONES.some((tz) => tz.value === current)) {
      return COMMON_TIMEZONES;
    }
    const friendly = current.replace(/_/g, ' ').replace(/\//g, ' — ');
    return [{ value: current, label: friendly, sublabel: 'Detected timezone' }, ...COMMON_TIMEZONES];
  });

  onSelect(val: string): void {
    this.value.set(val);
    this.selectionChange.emit(val);
  }
}
