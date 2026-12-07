import { Component, inject, OnInit, signal, computed, PLATFORM_ID } from '@angular/core';
import { CommonModule, isPlatformBrowser } from '@angular/common';
import { AppointmentStatus } from '@profilease/types';
import { AppointmentService } from '@service/appointment.service';
import { ClientAuthService } from '@service/client-auth.service';
import { CurrencyService } from '@service/currency.service';
import { getProfessionMeta } from '../../core/utils/profession-presets';
import { SharpBadgeComponent, BadgeVariant } from '@shared/components/sharp-badge.component';
import { SharpIconComponent } from '@shared/components/sharp-icon.component';
import { formatTime24To12 } from '@shared/utils/time-format';
import { ChartCardComponent, ChartDatasetInput } from '@shared/components/chart-card.component';

@Component({
  selector: 'app-portal-appointments',
  imports: [
    CommonModule,
    SharpBadgeComponent,
    SharpIconComponent,
    ChartCardComponent,
  ],
  templateUrl: './portal-appointments.component.html',
})
export class PortalAppointmentsComponent implements OnInit {
  private readonly appointmentService = inject(AppointmentService);
  private readonly clientAuth = inject(ClientAuthService);
  readonly currencyService = inject(CurrencyService);
  private readonly platformId = inject(PLATFORM_ID);

  readonly filterOptions = ['all', 'pending', 'confirmed', 'completed', 'declined', 'cancelled'] as const;
  readonly selectedFilter = signal<string>('all');
  readonly showQrModal = signal<boolean>(false);

  readonly currentProfile = this.clientAuth.currentProfile;
  readonly appointments = this.appointmentService.appointments;
  readonly professionMeta = computed(() => getProfessionMeta(this.currentProfile()?.profession));

  readonly filteredAppointments = computed(() => {
    const list = this.appointments();
    const filter = this.selectedFilter();
    if (filter === 'all') return list;
    return list.filter((a) => a.status === filter);
  });

  readonly confirmedCount = computed(
    () => this.appointments().filter((a) => a.status === 'confirmed' || a.status === 'completed').length
  );
  readonly pendingCount = computed(
    () => this.appointments().filter((a) => a.status === 'pending').length
  );
  readonly confirmationRate = computed(() => {
    const total = this.appointments().length;
    if (!total) return 100;
    return Math.round((this.confirmedCount() / total) * 100);
  });

  readonly estimatedRevenue = computed(() => {
    const profile = this.currentProfile();
    const services = profile?.services || [];
    const priceById = new Map(services.map((s) => [s.id, s.price || 0]));
    return this.appointments()
      .filter((a) => a.status === 'confirmed' || a.status === 'completed')
      .reduce((sum, a) => sum + (priceById.get(a.serviceId) ?? 0), 0);
  });

  // Chart 1: 14-day Bookings Trend (Line/Area)
  readonly trendLabels = computed(() => {
    const days: string[] = [];
    for (let i = 13; i >= 0; i--) {
      const d = new Date(Date.now() - i * 86400000);
      days.push(d.toLocaleDateString(undefined, { month: 'short', day: 'numeric' }));
    }
    return days;
  });

  readonly trendDatasets = computed<ChartDatasetInput[]>(() => {
    const counts = new Array<number>(14).fill(0);
    const todayStart = new Date();
    todayStart.setHours(0, 0, 0, 0);

    for (const apt of this.appointments()) {
      const target = new Date(`${apt.appointmentDate}T00:00:00`);
      const diffDays = Math.round((todayStart.getTime() - target.getTime()) / 86400000);
      const idx = 13 - diffDays;
      if (idx >= 0 && idx < 14) {
        counts[idx]++;
      }
    }

    return [
      {
        label: 'Bookings',
        data: counts,
        borderColor: '#2563eb',
        backgroundColor: 'rgba(37, 99, 235, 0.1)',
        fill: true,
        tension: 0.35,
      },
    ];
  });

  // Chart 2: Top Services (Vertical Bar)
  readonly serviceChartLabels = computed(() => {
    const counts = new Map<string, number>();
    for (const apt of this.appointments()) {
      const title = apt.serviceTitle || 'Consultation';
      counts.set(title, (counts.get(title) || 0) + 1);
    }
    const entries = [...counts.entries()].sort((a, b) => b[1] - a[1]).slice(0, 5);
    return entries.length > 0 ? entries.map((e) => e[0].slice(0, 16)) : ['No bookings yet'];
  });

  readonly serviceChartDatasets = computed<ChartDatasetInput[]>(() => {
    const counts = new Map<string, number>();
    for (const apt of this.appointments()) {
      const title = apt.serviceTitle || 'Consultation';
      counts.set(title, (counts.get(title) || 0) + 1);
    }
    const entries = [...counts.entries()].sort((a, b) => b[1] - a[1]).slice(0, 5);
    return [
      {
        label: 'Bookings',
        data: entries.length > 0 ? entries.map((e) => e[1]) : [0],
        backgroundColor: ['#0f766e', '#2563eb', '#d97706', '#7c3aed', '#18181b'],
        borderRadius: 6,
      },
    ];
  });

  // Chart 3: Status Breakdown (Doughnut)
  readonly statusLabels = ['Confirmed', 'Pending', 'Completed', 'Declined / Cancelled'];
  readonly statusDatasets = computed<ChartDatasetInput[]>(() => {
    const list = this.appointments();
    const confirmed = list.filter((a) => a.status === 'confirmed').length;
    const pending = list.filter((a) => a.status === 'pending').length;
    const completed = list.filter((a) => a.status === 'completed').length;
    const closed = list.filter((a) => a.status === 'declined' || a.status === 'cancelled').length;
    return [
      {
        label: 'Status',
        data: [confirmed, pending, completed, closed],
        backgroundColor: ['#10b981', '#f59e0b', '#3b82f6', '#e11d48'],
      },
    ];
  });

  readonly publicBookingUrl = computed(() => {
    const profile = this.currentProfile();
    if (!profile) return 'https://profilease.com';
    if (profile.customDomain) return `https://${profile.customDomain}`;
    if (isPlatformBrowser(this.platformId)) {
      return `${window.location.origin}/@${profile.slug}`;
    }
    return `https://profilease.com/@${profile.slug}`;
  });

  readonly qrImageUrl = computed(
    () => `https://api.qrserver.com/v1/create-qr-code/?size=240x240&data=${encodeURIComponent(this.publicBookingUrl())}`
  );

  ngOnInit(): void {
    const profile = this.clientAuth.currentProfile();
    if (profile) {
      this.appointmentService.loadForClient(profile.id).subscribe();
    }
  }

  updateStatus(id: string, status: AppointmentStatus): void {
    this.appointmentService.updateClientAppointmentStatus(id, status).subscribe();
  }

  printQrPoster(): void {
    if (isPlatformBrowser(this.platformId)) {
      window.print();
    }
  }

  formatTime(hhmm: string | null | undefined): string {
    return formatTime24To12(hhmm);
  }

  getStatusBadge(status: AppointmentStatus): BadgeVariant {
    switch (status) {
      case 'confirmed':
        return 'green';
      case 'pending':
        return 'amber';
      case 'declined':
      case 'cancelled':
        return 'red';
      case 'completed':
        return 'indigo';
      default:
        return 'neutral';
    }
  }
}
