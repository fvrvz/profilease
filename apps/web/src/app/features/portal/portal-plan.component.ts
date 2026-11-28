import { Component, computed, inject, PLATFORM_ID, signal } from '@angular/core';
import { isPlatformBrowser } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { RouterLink } from '@angular/router';
import { TranslocoPipe } from '@jsverse/transloco';
import {
  CUSTOM_DOMAIN_ADDON_YEARLY_USD,
  PLAN_CAPABILITIES,
  SubscriptionPlan,
  getPlanCapabilities,
} from '@profilease/types';
import { ClientAuthService } from '@service/client-auth.service';
import { CurrencyService } from '@service/currency.service';
import { SupportModalService } from '@service/support-modal.service';
import { ToastService } from '@service/toast.service';
import { SharpButtonComponent } from '@shared/components/sharp-button.component';

interface PlanCard {
  readonly id: SubscriptionPlan;
  readonly name: string;
  readonly tagline: string;
  readonly features: readonly string[];
}

interface UpiIntentState {
  readonly referenceId: string;
  readonly upiId: string;
  readonly upiName: string;
  readonly amountInr: number;
  readonly amountUsd: number;
  readonly upiUri: string;
  readonly planId: SubscriptionPlan;
  readonly addon?: 'custom_domain';
}

@Component({
  selector: 'app-portal-plan',
  standalone: true,
  imports: [RouterLink, SharpButtonComponent, TranslocoPipe],
  template: `
    <div class="space-y-8 font-sans">
      <!-- Page Header -->
      <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4 border-b-2 border-neutral-900 pb-4">
        <div>
          <span class="text-xs font-mono uppercase tracking-widest text-neutral-500 block">
            {{ 'portal.subscription' | transloco }}
          </span>
          <h1 class="text-2xl font-black uppercase tracking-tight text-neutral-900">
            {{ 'portal.changePlan' | transloco }}
          </h1>
        </div>

        <div class="flex flex-wrap items-center gap-3 self-start sm:self-auto">
          <div class="flex items-center gap-1 font-mono text-xs border-2 border-neutral-900 bg-white p-1">
            <button
              type="button"
              (click)="paymentMethod.set('paypal'); upiIntent.set(null)"
              class="px-2.5 py-1.5 font-bold uppercase cursor-pointer transition-colors"
              [class.bg-neutral-900]="paymentMethod() === 'paypal'"
              [class.text-white]="paymentMethod() === 'paypal'"
            >
              PayPal (USD)
            </button>
            <button
              type="button"
              (click)="paymentMethod.set('upi')"
              class="px-2.5 py-1.5 font-bold uppercase cursor-pointer transition-colors"
              [class.bg-emerald-700]="paymentMethod() === 'upi'"
              [class.text-white]="paymentMethod() === 'upi'"
            >
              UPI &bull; 0% Fee
            </button>
          </div>

          <div class="flex items-center gap-2 font-mono text-xs border-2 border-neutral-900 bg-white p-1">
            <button
              type="button"
              (click)="billingCycle.set('yearly')"
              class="px-3 py-1.5 font-bold uppercase cursor-pointer transition-colors"
              [class.bg-neutral-900]="billingCycle() === 'yearly'"
              [class.text-white]="billingCycle() === 'yearly'"
            >
              {{ 'portal.yearly' | transloco }}
            </button>
            <button
              type="button"
              (click)="billingCycle.set('half_yearly')"
              class="px-3 py-1.5 font-bold uppercase cursor-pointer transition-colors"
              [class.bg-neutral-900]="billingCycle() === 'half_yearly'"
              [class.text-white]="billingCycle() === 'half_yearly'"
            >
              {{ 'portal.sixMonths' | transloco }}
            </button>
          </div>
        </div>
      </div>

      <!-- Current Plan Status Banner -->
      <div class="bg-white border-2 border-neutral-900 p-6 shadow-[6px_6px_0px_0px_rgba(0,0,0,1)] flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <span class="text-[11px] font-mono font-bold uppercase tracking-widest text-neutral-500 block">
            {{ 'portal.activePlan' | transloco }}
          </span>
          <div class="flex items-center gap-3 mt-1">
            <span class="text-xl font-black uppercase text-neutral-900">
              {{ currentCapabilities().label }} Plan
            </span>
            <span class="px-2 py-0.5 bg-emerald-100 border border-emerald-400 text-emerald-900 font-mono text-[10px] font-bold uppercase">
              {{ currentProfile()?.subscriptionStatus || 'active' }}
            </span>
          </div>
          <p class="text-xs font-mono text-neutral-600 mt-1">
            {{ 'portal.serviceLimit' | transloco }}: {{ currentCapabilities().baseServiceLimit + (currentProfile()?.extraServiceSlots || 0) }} {{ 'portal.services' | transloco }}
            &bull; {{ 'portal.customDomain' | transloco }}: {{ currentProfile()?.customDomainAddon ? ('portal.enabled' | transloco) : ('portal.notActive' | transloco) }}
          </p>
        </div>
        <a
          routerLink="/portal/appearance"
          class="px-4 py-2 bg-neutral-100 hover:bg-neutral-900 hover:text-white text-neutral-900 border-2 border-neutral-900 text-xs font-mono font-bold uppercase transition-colors self-start sm:self-auto"
        >
          {{ 'portal.customizeAppearance' | transloco }} &rarr;
        </a>
      </div>

      <!-- Basic Plan Custom Domain Add-on Card -->
      @if (currentPlan() === 'basic' && !currentProfile()?.customDomainAddon) {
        @let addonPrice = getPrice(customDomainAddonPrice);
        <div class="bg-amber-50 border-2 border-neutral-900 p-6 shadow-[6px_6px_0px_0px_rgba(0,0,0,1)] flex flex-col md:flex-row md:items-center justify-between gap-4">
          <div>
            <span class="px-2 py-0.5 bg-neutral-900 text-white font-mono text-[10px] font-bold uppercase">
              Basic Plan Add-on &bull; Already Own a Domain
            </span>
            <h2 class="text-lg font-black uppercase text-neutral-900 mt-2">
              Unlock Custom Domain ({{ currencyService.formatPrice(addonPrice, 'USD') }} / {{ billingCycle() === 'yearly' ? 'year' : '6 mos' }})
            </h2>
            <p class="text-xs font-mono text-neutral-700 mt-1">
              Already own a domain? Connect it to your Basic plan for a minimal fee — or contact Admin if you need us to source &amp; configure one.
            </p>
          </div>
          <div class="flex flex-wrap items-center gap-2 shrink-0">
            <button
              type="button"
              (click)="supportModal.open('Domain Options & Pricing')"
              class="px-4 py-2.5 bg-white hover:bg-neutral-100 text-neutral-900 border-2 border-neutral-900 text-xs font-mono font-bold uppercase cursor-pointer"
            >
              Need a Domain? Contact Admin
            </button>
            <app-sharp-button
              type="button"
              variant="primary"
              (btnClick)="startCheckout('basic', addonPrice, 'custom_domain')"
            >
              {{ paymentMethod() === 'upi' ? 'Pay via UPI (0% Fee)' : 'Add Domain (' + currencyService.formatPrice(addonPrice, 'USD') + ')' }} &rarr;
            </app-sharp-button>
          </div>
        </div>
      }

      <!-- Active UPI Payment Box -->
      @if (upiIntent(); as upi) {
        <div class="bg-white border-2 border-emerald-700 p-6 shadow-[6px_6px_0px_0px_rgba(0,0,0,1)] space-y-4">
          <div class="flex items-start justify-between gap-4 border-b border-neutral-200 pb-3">
            <div>
              <span class="px-2 py-0.5 bg-emerald-100 border border-emerald-400 text-emerald-900 font-mono text-[10px] font-bold uppercase">
                Zero-Fee Direct UPI
              </span>
              <h2 class="text-lg font-black uppercase text-neutral-900 mt-1">
                Pay &#8377;{{ upi.amountInr }} via any UPI App
              </h2>
              <p class="text-xs font-mono text-neutral-600">
                Reference: <strong>{{ upi.referenceId }}</strong> &bull; UPI ID: <strong>{{ upi.upiId }}</strong>
              </p>
            </div>
            <button
              type="button"
              (click)="upiIntent.set(null)"
              class="px-2.5 py-1 border border-neutral-900 text-xs font-mono font-bold uppercase cursor-pointer"
            >
              Close
            </button>
          </div>

          <div class="grid grid-cols-1 sm:grid-cols-12 gap-6 items-center">
            <div class="sm:col-span-4 flex flex-col items-center p-4 bg-neutral-50 border border-neutral-300">
              <img
                [src]="getUpiQrUrl(upi.upiUri)"
                alt="UPI Payment QR"
                width="170"
                height="170"
                class="border border-neutral-900 bg-white p-1"
              />
              <a
                [href]="upi.upiUri"
                class="mt-3 w-full text-center px-3 py-2 bg-emerald-700 hover:bg-emerald-800 text-white text-xs font-mono font-bold uppercase"
              >
                Open UPI App &rarr;
              </a>
            </div>

            <div class="sm:col-span-8 space-y-3">
              <p class="text-xs font-mono text-neutral-700">
                Scan the QR code with GPay, PhonePe, Paytm, or BHIM (0% gateway fee). After paying, enter your 12-digit UPI Transaction ID / UTR below to activate:
              </p>
              <div class="flex flex-col sm:flex-row gap-2">
                <input
                  type="text"
                  [value]="utrInput()"
                  (input)="utrInput.set($any($event.target).value)"
                  placeholder="Enter 12-digit UTR / Ref Number"
                  class="flex-1 px-3 py-2 border-2 border-neutral-900 bg-white text-xs font-mono focus:outline-none"
                />
                <app-sharp-button type="button" variant="primary" (btnClick)="submitUpiUtr()">
                  Submit UTR &rarr;
                </app-sharp-button>
              </div>
            </div>
          </div>
        </div>
      }

      <!-- Plan Comparison Grid -->
      <div class="grid grid-cols-1 md:grid-cols-3 gap-6">
        @for (card of planCards; track card.id) {
          @let cap = planCapabilities[card.id];
          @let price = getPrice(cap.yearlyPriceUsd);
          @let isCurrent = currentPlan() === card.id;

          <div
            class="bg-white border-2 p-6 flex flex-col justify-between transition-all"
            [class.border-neutral-900]="true"
            [class.shadow-[8px_8px_0px_0px_rgba(0,0,0,1)]]="card.id === 'pro' || isCurrent"
            [class.shadow-[4px_4px_0px_0px_rgba(0,0,0,1)]]="card.id !== 'pro' && !isCurrent"
          >
            <div>
              <div class="flex items-center justify-between gap-2 mb-3">
                <span class="text-xs font-mono font-black uppercase tracking-widest text-neutral-900">
                  {{ card.name }}
                </span>
                @if (isCurrent) {
                  <span class="px-2 py-0.5 bg-neutral-900 text-white font-mono text-[10px] font-bold uppercase">
                    Current Plan
                  </span>
                } @else if (card.id === 'pro') {
                  <span class="px-2 py-0.5 bg-amber-100 border border-amber-400 text-amber-900 font-mono text-[10px] font-bold uppercase">
                    Recommended
                  </span>
                }
              </div>

              <div class="flex items-baseline gap-1 mb-2">
                <span class="text-3xl font-black font-mono text-neutral-900">{{ currencyService.formatPrice(price, 'USD') }}</span>
                <span class="text-xs font-mono text-neutral-500">
                  / {{ billingCycle() === 'yearly' ? 'year' : '6 mos' }}
                </span>
              </div>

              <p class="text-xs text-neutral-600 mb-5">{{ card.tagline }}</p>

              <ul class="space-y-2 text-xs font-mono text-neutral-800 border-t border-neutral-200 pt-4 mb-6">
                @for (feat of card.features; track feat) {
                  <li class="flex items-start gap-2">
                    <span class="text-emerald-700 font-bold">&#10003;</span>
                    <span>{{ feat }}</span>
                  </li>
                }
              </ul>
            </div>

            @if (isCurrent) {
              <button
                type="button"
                disabled
                class="w-full py-2.5 bg-neutral-100 text-neutral-500 border-2 border-neutral-300 text-xs font-mono font-bold uppercase cursor-not-allowed"
              >
                Active Plan
              </button>
            } @else {
              <app-sharp-button
                type="button"
                variant="primary"
                (btnClick)="selectPlan(card.id, price)"
              >
                Switch to {{ card.name }} ({{ currencyService.formatPrice(price, 'USD') }}) &rarr;
              </app-sharp-button>
            }
          </div>
        }
      </div>
    </div>
  `,
})
export class PortalPlanComponent {
  private readonly http = inject(HttpClient);
  private readonly clientAuth = inject(ClientAuthService);
  protected readonly currencyService = inject(CurrencyService);
  protected readonly supportModal = inject(SupportModalService);
  private readonly toast = inject(ToastService);
  private readonly platformId = inject(PLATFORM_ID);

  readonly currentProfile = this.clientAuth.currentProfile;
  readonly currentPlan = computed<SubscriptionPlan>(() => this.currentProfile()?.subscriptionPlan || 'basic');
  readonly currentCapabilities = computed(() => getPlanCapabilities(this.currentPlan()));
  readonly billingCycle = signal<'yearly' | 'half_yearly'>('yearly');
  readonly paymentMethod = signal<'paypal' | 'upi'>('paypal');
  readonly upiIntent = signal<UpiIntentState | null>(null);
  readonly utrInput = signal<string>('');
  readonly planCapabilities = PLAN_CAPABILITIES;
  readonly customDomainAddonPrice = CUSTOM_DOMAIN_ADDON_YEARLY_USD;

  readonly planCards: readonly PlanCard[] = [
    {
      id: 'basic',
      name: 'Basic',
      tagline: 'Everything needed for a solo practitioner portfolio and online booking.',
      features: [
        'Up to 3 service offerings',
        'All 6 curated color palettes',
        'Sharp or Rounded corners',
        'Light / Dark / System mode',
        'Email & WhatsApp booking alerts',
      ],
    },
    {
      id: 'mid',
      name: 'Mid',
      tagline: 'Flexible layouts and bio-link view for growing practices.',
      features: [
        'Up to 8 service offerings',
        'Split Sticky & Compact Grid layouts',
        'Link-Card Bio presentation view',
        'All Basic theme & corner options',
        'Priority booking notifications',
      ],
    },
    {
      id: 'pro',
      name: 'Pro',
      tagline: 'Full brand ownership, custom CSS, and white-label presentation.',
      features: [
        'Up to 25 service offerings',
        'Editorial Magazine & Executive Dark views',
        'Custom accent, background & typography',
        'Scoped Custom CSS editor',
        'White-label branding removal',
      ],
    },
  ];

  getPrice(yearlyUsd: number): number {
    return this.billingCycle() === 'yearly' ? yearlyUsd : Math.round(yearlyUsd * 0.6);
  }

  getUpiQrUrl(upiUri: string): string {
    return `https://api.qrserver.com/v1/create-qr-code/?size=180x180&data=${encodeURIComponent(upiUri)}`;
  }

  selectPlan(planId: SubscriptionPlan, amountUsd: number): void {
    this.startCheckout(planId, amountUsd);
  }

  startCheckout(planId: SubscriptionPlan, amountUsd: number, addon?: 'custom_domain'): void {
    if (this.paymentMethod() === 'upi') {
      this.startUpiCheckout(planId, amountUsd, addon);
      return;
    }

    const profile = this.currentProfile();
    const label = addon === 'custom_domain' ? 'Custom Domain Add-on' : `${planId.toUpperCase()} plan`;
    this.toast.startLoading(`Starting PayPal checkout for ${label}...`);

    if (isPlatformBrowser(this.platformId) && profile) {
      sessionStorage.setItem('profilease_pending_plan', planId);
      sessionStorage.setItem('profilease_pending_profile_id', profile.id);
    }

    this.http
      .post<{ approveUrl?: string; error?: string }>('/api/billing/paypal/create-order', {
        planId,
        addon,
        billingCycle: this.billingCycle(),
        amountUsd,
        cancelPath: '/portal/plan',
      })
      .subscribe({
        next: (res) => {
          this.toast.stopLoading();
          if (res.approveUrl && isPlatformBrowser(this.platformId)) {
            window.location.href = res.approveUrl;
            return;
          }
          this.toast.showError(res.error || 'PayPal checkout URL was not returned.');
        },
        error: (err: unknown) => {
          this.toast.stopLoading();
          const msg =
            (err as { error?: { error?: string } })?.error?.error ||
            'Failed to initialize PayPal checkout.';
          this.toast.showError(msg);
        },
      });
  }

  private startUpiCheckout(planId: SubscriptionPlan, amountUsd: number, addon?: 'custom_domain'): void {
    this.toast.startLoading('Generating 0% fee UPI payment QR...');
    this.http
      .post<{
        configured: boolean;
        referenceId?: string;
        upiId?: string;
        upiName?: string;
        amountInr?: number;
        amountUsd?: number;
        upiUri?: string;
        error?: string;
      }>('/api/billing/upi/create-intent', {
        planId,
        addon,
        billingCycle: this.billingCycle(),
        amountUsd,
      })
      .subscribe({
        next: (res) => {
          this.toast.stopLoading();
          if (res.configured && res.upiUri && res.referenceId && res.upiId && res.amountInr) {
            this.upiIntent.set({
              referenceId: res.referenceId,
              upiId: res.upiId,
              upiName: res.upiName || 'Profilease',
              amountInr: res.amountInr,
              amountUsd: res.amountUsd || amountUsd,
              upiUri: res.upiUri,
              planId,
              addon,
            });
            return;
          }
          this.toast.showError(res.error || 'UPI payment could not be initialized.');
        },
        error: (err: unknown) => {
          this.toast.stopLoading();
          const msg =
            (err as { error?: { error?: string } })?.error?.error ||
            'Direct UPI is not configured on this server.';
          this.toast.showError(msg);
        },
      });
  }

  submitUpiUtr(): void {
    const upi = this.upiIntent();
    const profile = this.currentProfile();
    const utrNumber = this.utrInput().trim();
    if (!upi || !profile || utrNumber.length < 8) {
      this.toast.showError('Enter a valid UPI Transaction ID / UTR (min 8 characters).');
      return;
    }

    this.toast.startLoading('Submitting UPI transaction reference...');
    this.http
      .post<{ success: boolean; message: string }>('/api/billing/upi/submit-utr', {
        profileId: profile.id,
        referenceId: upi.referenceId,
        utrNumber,
        planId: upi.planId,
        addon: upi.addon,
      })
      .subscribe({
        next: (res) => {
          this.toast.stopLoading();
          this.upiIntent.set(null);
          this.utrInput.set('');
          this.toast.showSuccess(res.message);
        },
        error: (err: unknown) => {
          this.toast.stopLoading();
          const msg =
            (err as { error?: { error?: string } })?.error?.error ||
            'Failed to submit UTR.';
          this.toast.showError(msg);
        },
      });
  }
}
