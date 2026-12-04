import { Component, inject, OnInit, computed, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { SubscriptionPlan, UserProfile } from '@profilease/types';
import { ProfileService } from '@service/profile.service';
import { SharpBadgeComponent, BadgeVariant } from '@shared/components/sharp-badge.component';
import { SharpIconComponent } from '@shared/components/sharp-icon.component';
import { SharpSelectComponent, SharpSelectOption } from '@shared/components/sharp-select.component';
import { ChartCardComponent, ChartDatasetInput } from '@shared/components/chart-card.component';

@Component({
  selector: 'app-admin-dashboard',
  imports: [
    FormsModule,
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

  readonly searchQuery = signal('');
  readonly statusFilter = signal<'all' | 'active' | 'suspended' | 'expired'>('all');
  readonly planFilter = signal<'all' | 'basic' | 'mid' | 'pro'>('all');

  readonly managedClient = signal<UserProfile | null>(null);
  readonly managePlan = signal<SubscriptionPlan>('basic');
  readonly manageStatus = signal<string>('active');
  readonly manageDomainAddon = signal(false);
  readonly manageHideBranding = signal(false);
  readonly renewDays = signal(365);
  readonly feeAmount = signal(0);
  readonly billingNotes = signal('');
  readonly savingClient = signal(false);

  readonly filteredProfiles = computed(() => {
    const q = this.searchQuery().trim().toLowerCase();
    const st = this.statusFilter();
    const pl = this.planFilter();
    return this.profileService.profiles().filter((p) => {
      const matchesQ =
        !q ||
        p.name.toLowerCase().includes(q) ||
        p.email.toLowerCase().includes(q) ||
        p.slug.toLowerCase().includes(q) ||
        (p.customDomain || '').toLowerCase().includes(q);
      if (!matchesQ) return false;
      const pStatus = p.subscriptionStatus || 'active';
      if (st !== 'all' && pStatus !== st) return false;
      const pPlan = p.subscriptionPlan || 'basic';
      if (pl !== 'all' && pPlan !== pl) return false;
      return true;
    });
  });

  readonly activeClientsCount = computed(() => {
    return this.profileService.profiles().filter((p) => (p.subscriptionStatus || 'active') === 'active').length;
  });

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

  openManageModal(prof: UserProfile): void {
    this.managedClient.set(prof);
    this.managePlan.set(prof.subscriptionPlan || 'basic');
    this.manageStatus.set(prof.subscriptionStatus || 'active');
    this.manageDomainAddon.set(Boolean(prof.customDomainAddon));
    this.manageHideBranding.set(Boolean(prof.hidePlatformBranding));
    this.renewDays.set(365);
    this.feeAmount.set(prof.subscriptionPlan === 'pro' ? 99 : prof.subscriptionPlan === 'mid' ? 49 : 20);
    this.billingNotes.set(prof.billingNotes || '');
  }

  closeManageModal(): void {
    this.managedClient.set(null);
  }

  saveManagedClient(renewSubscription = false): void {
    const client = this.managedClient();
    if (!client || this.savingClient()) return;

    this.savingClient.set(true);
    let nextEndsAt = client.subscriptionEndsAt;
    let nextLastPayAt = client.lastPaymentAt;
    let nextLastPayAmt = client.lastPaymentAmount;
    let nextStatus = this.manageStatus();

    if (renewSubscription) {
      const now = Date.now();
      const existingEnd = client.subscriptionEndsAt ? Date.parse(client.subscriptionEndsAt) : 0;
      const baseMs = Number.isFinite(existingEnd) && existingEnd > now ? existingEnd : now;
      nextEndsAt = new Date(baseMs + this.renewDays() * 86_400_000).toISOString();
      nextLastPayAt = new Date().toISOString();
      nextLastPayAmt = Number(this.feeAmount()) || 0;
      nextStatus = 'active';
      this.manageStatus.set('active');
    }

    this.profileService
      .update({
        id: client.id,
        subscriptionPlan: this.managePlan(),
        subscriptionStatus: nextStatus,
        subscriptionEndsAt: nextEndsAt,
        lastPaymentAt: nextLastPayAt,
        lastPaymentAmount: nextLastPayAmt,
        billingNotes: this.billingNotes().trim() || undefined,
        customDomainAddon: this.manageDomainAddon(),
        hidePlatformBranding: this.manageHideBranding(),
      })
      .subscribe({
        next: (updated) => {
          this.savingClient.set(false);
          this.managedClient.set(updated);
        },
        error: () => {
          this.savingClient.set(false);
        },
      });
  }

  toggleClientStatus(prof: UserProfile): void {
    const nextStatus = (prof.subscriptionStatus || 'active') === 'active' ? 'suspended' : 'active';
    this.profileService.update({ id: prof.id, subscriptionStatus: nextStatus }).subscribe((updated) => {
      if (this.managedClient()?.id === prof.id) {
        this.managedClient.set(updated);
        this.manageStatus.set(nextStatus);
      }
    });
  }

  deleteProfile(id: string): void {
    if (confirm('Are you sure you want to delete this client profile?')) {
      this.profileService.delete(id).subscribe();
    }
  }
}
