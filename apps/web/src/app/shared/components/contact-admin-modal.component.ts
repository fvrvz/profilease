import { Component, inject, signal } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { firstValueFrom } from 'rxjs';
import { ClientAuthService } from '@service/client-auth.service';
import { SupportModalService, SupportTopic } from '@service/support-modal.service';
import { ToastService } from '@service/toast.service';
import { SharpButtonComponent } from '@shared/components/sharp-button.component';

const TOPICS: readonly SupportTopic[] = [
  'Domain Options & Pricing',
  'Custom Setup / Managed WhatsApp',
  'Billing / UPI Verification',
  'General Support',
];

@Component({
  selector: 'app-contact-admin-modal',
  standalone: true,
  imports: [SharpButtonComponent],
  template: `
    @if (supportModal.isOpen()) {
      <div
        class="fixed inset-0 z-50 bg-neutral-950/60 flex items-center justify-center p-3 sm:p-4 font-sans"
        (click)="supportModal.close()"
      >
        <div
          class="w-full max-w-lg max-h-[90dvh] overflow-y-auto bg-white border-2 border-neutral-900 shadow-[8px_8px_0px_0px_rgba(0,0,0,1)] p-4 sm:p-6 space-y-5"
          (click)="$event.stopPropagation()"
        >
          <div class="flex items-start justify-between gap-4 border-b-2 border-neutral-900 pb-3">
            <div>
              <span class="text-[10px] font-mono font-bold uppercase tracking-widest text-neutral-500 block">
                Direct Admin Support
              </span>
              <h2 class="text-lg font-black uppercase tracking-tight text-neutral-900">
                Contact Admin / Request Domain
              </h2>
            </div>
            <button
              type="button"
              (click)="supportModal.close()"
              class="px-2.5 py-1 border border-neutral-900 text-xs font-mono font-bold uppercase hover:bg-neutral-900 hover:text-white cursor-pointer"
            >
              &times;
            </button>
          </div>

          <div class="space-y-4">
            <!-- Topic -->
            <div>
              <label class="block text-xs font-bold uppercase tracking-wider text-neutral-800 mb-1">
                Inquiry Topic
              </label>
              <select
                [value]="supportModal.topic()"
                (change)="supportModal.topic.set($any($event.target).value)"
                class="w-full px-3 py-2 border-2 border-neutral-900 bg-white text-xs font-mono focus:outline-none"
              >
                @for (t of topics; track t) {
                  <option [value]="t">{{ t }}</option>
                }
              </select>
            </div>

            <!-- Domain Ideas (for domain inquiries) -->
            @if (supportModal.topic() === 'Domain Options & Pricing') {
              <div>
                <label class="block text-xs font-bold uppercase tracking-wider text-neutral-800 mb-1">
                  Preferred Domain Name(s)
                </label>
                <input
                  type="text"
                  [value]="domainIdeas()"
                  (input)="domainIdeas.set($any($event.target).value)"
                  placeholder="e.g. drsharma.com, sharmaclinic.in"
                  class="w-full px-3 py-2 border-2 border-neutral-900 bg-white text-xs font-mono focus:outline-none"
                />
                <p class="text-[11px] font-mono text-neutral-500 mt-1">
                  Already own a domain? You can unlock routing directly in Plan &amp; Billing for a minimal yearly fee.
                </p>
              </div>
            }

            <!-- Preferred Callback Method -->
            <div>
              <label class="block text-xs font-bold uppercase tracking-wider text-neutral-800 mb-1.5">
                How Should Admin Reply?
              </label>
              <div class="grid grid-cols-3 gap-2 font-mono text-[11px] font-bold uppercase">
                <button
                  type="button"
                  (click)="preferredContact.set('email')"
                  class="py-2 border-2 border-neutral-900 cursor-pointer transition-colors"
                  [class.bg-neutral-900]="preferredContact() === 'email'"
                  [class.text-white]="preferredContact() === 'email'"
                >
                  Email
                </button>
                <button
                  type="button"
                  (click)="preferredContact.set('phone')"
                  class="py-2 border-2 border-neutral-900 cursor-pointer transition-colors"
                  [class.bg-neutral-900]="preferredContact() === 'phone'"
                  [class.text-white]="preferredContact() === 'phone'"
                >
                  Phone Call
                </button>
                <button
                  type="button"
                  (click)="preferredContact.set('both')"
                  class="py-2 border-2 border-neutral-900 cursor-pointer transition-colors"
                  [class.bg-neutral-900]="preferredContact() === 'both'"
                  [class.text-white]="preferredContact() === 'both'"
                >
                  Both
                </button>
              </div>
              <p class="text-[11px] font-mono text-neutral-500 mt-1.5">
                Reply target: <strong>{{ clientAuth.currentProfile()?.email }}</strong>
                @if (clientAuth.currentProfile()?.phone) {
                  &bull; <strong>{{ clientAuth.currentProfile()?.phone }}</strong>
                }
              </p>
            </div>

            <!-- Message -->
            <div>
              <label class="block text-xs font-bold uppercase tracking-wider text-neutral-800 mb-1">
                Message / Notes
              </label>
              <textarea
                rows="3"
                [value]="message()"
                (input)="message.set($any($event.target).value)"
                placeholder="Tell us what domain TLD (.com/.in) or setup help you need..."
                class="w-full px-3 py-2 border-2 border-neutral-900 bg-white text-xs font-mono focus:outline-none"
              ></textarea>
            </div>
          </div>

            <div class="flex flex-wrap items-center justify-end gap-3 pt-2 border-t border-neutral-200">
              <span class="mr-auto text-xs font-mono text-neutral-500 break-all">
                Or email <a href="mailto:contact@profilease.byfaraaz.com" class="underline text-neutral-800">contact&#64;profilease.byfaraaz.com</a>
              </span>
              <button
                type="button"
                (click)="supportModal.close()"
                class="px-4 py-2 border-2 border-neutral-900 text-xs font-mono font-bold uppercase hover:bg-neutral-100 cursor-pointer"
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
