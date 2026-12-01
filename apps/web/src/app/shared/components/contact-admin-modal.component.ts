import { Component, inject, signal } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { firstValueFrom } from 'rxjs';
import { ClientAuthService } from '@service/client-auth.service';
import { SupportModalService, SupportTopic } from '@service/support-modal.service';
import { ToastService } from '@service/toast.service';
import { SharpButtonComponent } from '@shared/components/sharp-button.component';
import { SharpSelectComponent, SharpSelectOption } from '@shared/components/sharp-select.component';

const TOPICS: readonly SupportTopic[] = [
  'Domain Options & Pricing',
  'Custom Setup / Managed WhatsApp',
  'Billing / UPI Verification',
  'General Support',
];

@Component({
  selector: 'app-contact-admin-modal',
  standalone: true,
  imports: [SharpButtonComponent, SharpSelectComponent],
  template: `
    @if (supportModal.isOpen()) {
      <div
        class="fixed inset-0 z-50 bg-neutral-950/60 flex items-center justify-center p-3 sm:p-4 font-sans"
        (click)="supportModal.close()"
      >
        <div
          class="w-full max-w-lg max-h-[90dvh] overflow-y-auto bg-white border border-slate-200 shadow-sm rounded-xl p-4 sm:p-6 space-y-5"
          (click)="$event.stopPropagation()"
        >
          <div class="flex items-start justify-between gap-4 border-b border-slate-200 pb-3">
            <div>
              <span class="text-[10px] font-semibold text-slate-500 block">
                Direct Admin Support
              </span>
              <h2 class="text-lg font-bold tracking-tight text-slate-900">
                Contact Admin / Request Domain
              </h2>
            </div>
            <button
              type="button"
              (click)="supportModal.close()"
              class="px-2.5 py-1 rounded-lg border border-slate-200 text-xs font-semibold hover:bg-zinc-900 hover:text-white cursor-pointer"
            >
              &times;
            </button>
          </div>

          <div class="space-y-4">
            <!-- Topic -->
            <div>
              <app-sharp-select
                label="Inquiry Topic"
                [options]="topicOptions"
                [value]="supportModal.topic()"
                [searchable]="false"
                (selectionChange)="supportModal.topic.set($any($event))"
              />
            </div>

            <!-- Domain Ideas (for domain inquiries) -->
            @if (supportModal.topic() === 'Domain Options & Pricing') {
              <div>
                <label class="block text-xs font-semibold text-slate-800 mb-1">
                  Preferred Domain Name(s)
                </label>
                <input
                  type="text"
                  [value]="domainIdeas()"
                  (input)="domainIdeas.set($any($event.target).value)"
                  placeholder="e.g. drsharma.com, sharmaclinic.in"
                  class="w-full px-3.5 py-2.5 rounded-lg border border-slate-200 bg-white text-xs focus:outline-none"
                />
                <p class="text-[11px] text-slate-500 mt-1">
                  Already own a domain? You can unlock routing directly in Plan &amp; Billing for a minimal yearly fee.
                </p>
              </div>
            }

            <!-- Preferred Callback Method -->
            <div>
              <label class="block text-xs font-semibold text-slate-800 mb-1.5">
                How Should Admin Reply?
              </label>
              <div class="grid grid-cols-3 gap-2 text-[11px] font-semibold">
                <button
                  type="button"
                  (click)="preferredContact.set('email')"
                  class="py-2 rounded-lg border border-slate-200 cursor-pointer transition-colors"
                  [class.bg-zinc-900]="preferredContact() === 'email'"
                  [class.text-white]="preferredContact() === 'email'"
                >
                  Email
                </button>
                <button
                  type="button"
                  (click)="preferredContact.set('phone')"
                  class="py-2 rounded-lg border border-slate-200 cursor-pointer transition-colors"
                  [class.bg-zinc-900]="preferredContact() === 'phone'"
                  [class.text-white]="preferredContact() === 'phone'"
                >
                  Phone Call
                </button>
                <button
                  type="button"
                  (click)="preferredContact.set('both')"
                  class="py-2 rounded-lg border border-slate-200 cursor-pointer transition-colors"
                  [class.bg-zinc-900]="preferredContact() === 'both'"
                  [class.text-white]="preferredContact() === 'both'"
                >
                  Both
                </button>
              </div>
              <p class="text-[11px] text-slate-500 mt-1.5">
                Reply target: <strong>{{ clientAuth.currentProfile()?.email }}</strong>
                @if (clientAuth.currentProfile()?.phone) {
                  &bull; <strong>{{ clientAuth.currentProfile()?.phone }}</strong>
                }
              </p>
            </div>

            <!-- Message -->
            <div>
              <label class="block text-xs font-semibold text-slate-800 mb-1">
                Message / Notes
              </label>
              <textarea
                rows="3"
                [value]="message()"
                (input)="message.set($any($event.target).value)"
                placeholder="Tell us what domain TLD (.com/.in) or setup help you need..."
                class="w-full px-3.5 py-2.5 rounded-lg border border-slate-200 bg-white text-xs focus:outline-none"
              ></textarea>
            </div>
          </div>

            <div class="flex flex-wrap items-center justify-end gap-3 pt-2 border-t border-slate-200">
              <span class="mr-auto text-xs text-slate-500 break-all">
                Or email <a href="mailto:contact@profilease.byfaraaz.com" class="underline text-slate-800">contact&#64;profilease.byfaraaz.com</a>
              </span>
              <button
                type="button"
                (click)="supportModal.close()"
                class="px-4 py-2 rounded-lg border border-slate-200 text-xs font-semibold hover:bg-slate-50 cursor-pointer"
              >
                Cancel
              </button>
              <app-sharp-button type="button" variant="primary" (btnClick)="submitRequest()">
                Send Request &rarr;
              </app-sharp-button>
            </div>
        </div>
      </div>
    }
  `,
})
export class ContactAdminModalComponent {
  readonly supportModal = inject(SupportModalService);
  readonly clientAuth = inject(ClientAuthService);
  private readonly http = inject(HttpClient);
  private readonly toast = inject(ToastService);

  readonly topics = TOPICS;
  readonly topicOptions: readonly SharpSelectOption[] = TOPICS.map((t) => ({ value: t, label: t }));
  readonly preferredContact = signal<'email' | 'phone' | 'both'>('email');
  readonly domainIdeas = signal<string>('');
  readonly message = signal<string>('');

  async submitRequest(): Promise<void> {
    const profile = this.clientAuth.currentProfile();
    if (!profile) return;

    if (!this.domainIdeas().trim() && !this.message().trim()) {
      this.toast.showError('Please enter domain ideas or a message.');
      return;
    }

    this.toast.startLoading('Sending request to admin...');
    try {
      const res = await firstValueFrom(
        this.http.post<{ success: boolean; message: string }>('/api/client/contact-admin', {
          profileId: profile.id,
          topic: this.supportModal.topic(),
          preferredContact: this.preferredContact(),
          domainIdeas: this.domainIdeas().trim(),
          message: this.message().trim(),
        })
      );
      this.domainIdeas.set('');
      this.message.set('');
      this.supportModal.close();
      this.toast.showSuccess(res.message);
    } catch (err: unknown) {
      const msg = (err as { error?: { error?: string } })?.error?.error || 'Failed to send request.';
      this.toast.showError(msg);
    } finally {
      this.toast.stopLoading();
    }
  }
}
