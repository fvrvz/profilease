import { Component, inject, OnInit, computed } from '@angular/core';
import { RouterLink } from '@angular/router';
import { SubscriptionPlan } from '@profilease/types';
import { ProfileService } from '@service/profile.service';
import { SharpBadgeComponent, BadgeVariant } from '@shared/components/sharp-badge.component';
import { SharpIconComponent } from '@shared/components/sharp-icon.component';
import { SharpSelectComponent, SharpSelectOption } from '@shared/components/sharp-select.component';
import { ChartCardComponent, ChartDatasetInput } from '@shared/components/chart-card.component';

@Component({
  selector: 'app-admin-dashboard',
  imports: [
    RouterLink,
    SharpBadgeComponent,
    SharpIconComponent,
    SharpSelectComponent,
    ChartCardComponent,
  ],
  templateUrl: './admin-dashboard.component.html',
})
export class AdminDashboardComponent implements OnInit {
  readonly profileService = inject(ProfileService);

  readonly customDomainsCount = computed(() => {
    return this.profileService.profiles().filter((p) => !!p.customDomain).length;
  });

  readonly totalServicesCount = computed(() => {
    return this.profileService
      .profiles()
      .reduce((sum, p) => sum + (p.services ? p.services.length : 0), 0);
  });

  readonly planLabels = ['Basic', 'Mid / Growth', 'Pro White-Label'];
  readonly planDatasets = computed<ChartDatasetInput[]>(() => {
    const list = this.profileService.profiles();
    const basic = list.filter((p) => !p.subscriptionPlan || p.subscriptionPlan === 'basic').length;
    const mid = list.filter((p) => p.subscriptionPlan === 'mid').length;
    const pro = list.filter((p) => p.subscriptionPlan === 'pro').length;
    return [
      {
        label: 'Tenants',
        data: [basic, mid, pro],
        backgroundColor: ['#64748b', '#2563eb', '#0d9488'],
      },
    ];
  });

  readonly industryLabels = computed(() => {
    const counts = new Map<string, number>();
    for (const p of this.profileService.profiles()) {
      const key = p.profession || 'other';
      counts.set(key, (counts.get(key) || 0) + 1);
    }
    const entries = [...counts.entries()].sort((a, b) => b[1] - a[1]).slice(0, 6);
    return entries.length > 0 ? entries.map((e) => e[0]) : ['none'];
  });

  readonly industryDatasets = computed<ChartDatasetInput[]>(() => {
    const counts = new Map<string, number>();
    for (const p of this.profileService.profiles()) {
      const key = p.profession || 'other';
      counts.set(key, (counts.get(key) || 0) + 1);
    }
    const entries = [...counts.entries()].sort((a, b) => b[1] - a[1]).slice(0, 6);
    return [
      {
        label: 'Businesses',
        data: entries.length > 0 ? entries.map((e) => e[1]) : [0],
        backgroundColor: ['#2563eb', '#0d9488', '#7c3aed', '#d97706', '#e11d48', '#0891b2'],
        borderRadius: 8,
      },
    ];
  });

  ngOnInit(): void {
    this.profileService.loadAll().subscribe();
  }

  getProfessionBadge(profession: string): BadgeVariant {
    switch (profession) {
      case 'doctor':
        return 'teal';
      case 'teacher':
        return 'indigo';
      default:
        return 'neutral';
    }
  }

  readonly planOptions: readonly SharpSelectOption[] = [
    { value: 'basic', label: 'Basic' },
    { value: 'mid', label: 'Mid' },
    { value: 'pro', label: 'Pro' },
  ];

  updatePlan(id: string, event: Event): void {
    const plan = (event.target as HTMLSelectElement).value as SubscriptionPlan;
    this.profileService.update({ id, subscriptionPlan: plan }).subscribe();
  }

  updatePlanValue(id: string, plan: string): void {
    this.profileService.update({ id, subscriptionPlan: plan as SubscriptionPlan }).subscribe();
  }

  deleteProfile(id: string): void {
    if (confirm('Are you sure you want to delete this client profile?')) {
      this.profileService.delete(id).subscribe();
    }
  }
}
