import { Component, inject, OnInit, signal } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { firstValueFrom } from 'rxjs';
import { AdminAuthService } from '@service/admin-auth.service';
import { ToastService } from '@service/toast.service';
import { SharpButtonComponent } from '@shared/components/sharp-button.component';
import { SharpSelectComponent, SharpSelectOption } from '@shared/components/sharp-select.component';

interface AdminSettingsResponse {
  adminEmail: string;
  notificationEmail: string;
  hasCustomPassword: boolean;
}

interface SupportRequestItem {
  id: string;
  profileName: string;
  profileEmail: string;
  profilePhone: string | null;
  topic: string;
  preferredContact: string;
  domainIdeas: string | null;
  message: string | null;
  status: string;
  createdAt: string | null;
}

@Component({
  selector: 'app-admin-settings',
  standalone: true,
  imports: [SharpButtonComponent, SharpSelectComponent],
  template: `
    <div class="max-w-3xl mx-auto space-y-8 font-sans">
      <div class="border-b border-slate-200 pb-4">
        <span class="text-xs font-medium text-slate-500 block">
          Platform Administration
        </span>
        <h1 class="text-2xl font-bold tracking-tight text-slate-900">
          Admin Email &amp; Security Settings
        </h1>
        <p class="text-xs text-slate-600 mt-1">
          Changes here take effect immediately for admin sign-in and billing alerts.
        </p>
      </div>

      <!-- Admin Email & Notification Email -->
      <div class="bg-white rounded-2xl border border-slate-200 p-6 shadow-xs rounded-xl space-y-5">
        <div class="border-b border-slate-200 pb-3">
          <h2 class="text-base font-black uppercase text-slate-900">Admin &amp; Alert Emails</h2>
        </div>

        <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
          <div>
            <label class="block text-xs font-semibold text-slate-800 mb-1">
              Admin Login Email *
            </label>
            <input
              type="email"
              [value]="adminEmail()"
              (input)="adminEmail.set($any($event.target).value)"
              placeholder="admin@profilease.io"
              class="w-full px-3.5 py-2.5 rounded-lg border border-slate-200 bg-white text-sm text-slate-900 shadow-2xs focus:border-zinc-900 focus:outline-none focus:ring-2 focus:ring-zinc-900/15"
            />
          </div>

          <div>
            <label class="block text-xs font-semibold text-slate-800 mb-1">
              Alert / UPI Notification Email
            </label>
            <input
              type="email"
              [value]="notificationEmail()"
              (input)="notificationEmail.set($any($event.target).value)"
              placeholder="alerts@profilease.io"
              class="w-full px-3.5 py-2.5 rounded-lg border border-slate-200 bg-white text-sm text-slate-900 shadow-2xs focus:border-zinc-900 focus:outline-none focus:ring-2 focus:ring-zinc-900/15"
            />
            <p class="text-[11px] text-slate-500 mt-1">
              Receives UPI UTR submissions and system billing notifications.
            </p>
          </div>
        </div>

        <div class="flex justify-end pt-2 border-t border-slate-200">
          <app-sharp-button type="button" variant="primary" (btnClick)="saveEmails()">
            Save Admin Emails
          </app-sharp-button>
        </div>
      </div>

      <!-- Change Admin Password -->
      <div class="bg-white rounded-2xl border border-slate-200 p-6 shadow-xs rounded-xl space-y-5">
        <div class="border-b border-slate-200 pb-3 flex items-center justify-between">
          <h2 class="text-base font-black uppercase text-slate-900">Change Admin Password</h2>
          <span class="px-2 py-0.5 bg-slate-50 rounded-lg border border-slate-200 text-[10px] font-semibold">
            {{ hasCustomPassword() ? 'DB Custom Password Active' : 'Using Env Default' }}
          </span>
        </div>

        <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
          <div>
            <label class="block text-xs font-semibold text-slate-800 mb-1">
              Current Password
            </label>
            <input
              type="password"
              [value]="currentPassword()"
              (input)="currentPassword.set($any($event.target).value)"
              class="w-full px-3.5 py-2.5 rounded-lg border border-slate-200 bg-white text-sm text-slate-900 shadow-2xs focus:border-zinc-900 focus:outline-none focus:ring-2 focus:ring-zinc-900/15"
            />
          </div>

          <div>
            <label class="block text-xs font-semibold text-slate-800 mb-1">
              New Password (min 8 chars)
            </label>
            <input
              type="password"
              [value]="newPassword()"
              (input)="newPassword.set($any($event.target).value)"
              class="w-full px-3.5 py-2.5 rounded-lg border border-slate-200 bg-white text-sm text-slate-900 shadow-2xs focus:border-zinc-900 focus:outline-none focus:ring-2 focus:ring-zinc-900/15"
            />
          </div>
        </div>

        <div class="flex justify-end pt-2 border-t border-slate-200">
          <app-sharp-button type="button" variant="primary" (btnClick)="savePassword()">
            Update Admin Password
          </app-sharp-button>
        </div>
      </div>

      <!-- Practitioner Domain & Support Inquiries -->
      <div class="bg-white rounded-2xl border border-slate-200 p-6 shadow-xs rounded-xl space-y-4">
        <div class="border-b border-slate-200 pb-3 flex items-center justify-between">
          <h2 class="text-base font-black uppercase text-slate-900">
            Domain &amp; Support Requests ({{ supportRequests().length }})
          </h2>
        </div>

        @if (supportRequests().length === 0) {
          <p class="text-xs text-slate-500">No practitioner inquiries yet.</p>
        } @else {
          <div class="space-y-3">
            @for (req of supportRequests(); track req.id) {
              <div class="p-4 rounded-xl border border-slate-200 bg-slate-50/70 space-y-2 text-xs">
                <div class="flex flex-wrap items-center justify-between gap-2">
                  <div>
                    <strong class="text-slate-900 uppercase">{{ req.profileName }}</strong>
                    <span class="text-slate-500 ml-2">{{ req.profileEmail }}</span>
                    @if (req.profilePhone) {
                      <span class="text-slate-500 ml-2">&bull; {{ req.profilePhone }}</span>
                    }
                  </div>
                  <div class="flex items-center gap-2">
                    <span class="px-2.5 py-0.5 rounded-full bg-blue-600 text-white text-[10px] font-semibold">
                      {{ req.preferredContact }}
                    </span>
                    <div class="min-w-[120px]">
                      <app-sharp-select
                        [options]="supportStatusOptions"
                        [value]="req.status"
                        [searchable]="false"
                        (selectionChange)="updateSupportStatus(req.id, $event)"
                      />
                    </div>
                  </div>
                </div>
                <div class="text-slate-800">
                  <strong>{{ req.topic }}</strong>
                  @if (req.domainIdeas) {
                    <span class="ml-2 text-emerald-800">&bull; Domains: {{ req.domainIdeas }}</span>
                  }
                </div>
                @if (req.message) {
                  <p class="text-slate-600">{{ req.message }}</p>
                }
              </div>
            }
          </div>
        }
      </div>
    </div>
  `,
})
export class AdminSettingsComponent implements OnInit {
  readonly supportStatusOptions: readonly SharpSelectOption[] = [
    { value: 'open', label: 'Open' },
    { value: 'contacted', label: 'Contacted' },
    { value: 'resolved', label: 'Resolved' },
  ];
  private readonly http = inject(HttpClient);
  private readonly adminAuth = inject(AdminAuthService);
  private readonly toast = inject(ToastService);

  readonly adminEmail = signal<string>('');
  readonly notificationEmail = signal<string>('');
  readonly hasCustomPassword = signal<boolean>(false);
  readonly currentPassword = signal<string>('');
  readonly newPassword = signal<string>('');
  readonly supportRequests = signal<SupportRequestItem[]>([]);

  private authHeaders(): Record<string, string> {
    const token = this.adminAuth.getToken();
    return token ? { Authorization: `Bearer ${token}` } : {};
  }

  async ngOnInit(): Promise<void> {
    try {
      const [settingsRes, reqRes] = await Promise.all([
        firstValueFrom(this.http.get<AdminSettingsResponse>('/api/admin/settings', { headers: this.authHeaders() })),
        firstValueFrom(
          this.http.get<{ requests: SupportRequestItem[] }>('/api/admin/support-requests', {
            headers: this.authHeaders(),
          })
        ),
      ]);
      this.adminEmail.set(settingsRes.adminEmail);
      this.notificationEmail.set(settingsRes.notificationEmail);
      this.hasCustomPassword.set(settingsRes.hasCustomPassword);
      this.supportRequests.set(reqRes.requests || []);
    } catch {
      this.toast.showError('Failed to load admin settings.');
    }
  }

  async updateSupportStatus(id: string, status: string): Promise<void> {
    try {
      await firstValueFrom(
        this.http.patch(
          `/api/admin/support-requests/${id}`,
          { status },
          { headers: this.authHeaders() }
        )
      );
      this.supportRequests.update((list) =>
        list.map((item) => (item.id === id ? { ...item, status } : item))
      );
      this.toast.showSuccess('Inquiry status updated.');
    } catch {
      this.toast.showError('Failed to update status.');
    }
  }

  async saveEmails(): Promise<void> {
    this.toast.startLoading('Saving admin emails...');
    try {
      const res = await firstValueFrom(
        this.http.put<AdminSettingsResponse & { success: boolean }>(
          '/api/admin/settings',
          {
            adminEmail: this.adminEmail().trim(),
            notificationEmail: this.notificationEmail().trim(),
          },
          { headers: this.authHeaders() }
        )
      );
      this.adminEmail.set(res.adminEmail);
      this.notificationEmail.set(res.notificationEmail);
      this.adminAuth.adminUser.set(res.adminEmail);
      if (typeof sessionStorage !== 'undefined') {
        sessionStorage.setItem('profilease_admin_user', res.adminEmail);
      }
      this.toast.showSuccess('Admin emails updated!');
    } catch (err: unknown) {
      const msg = (err as { error?: { error?: string } })?.error?.error || 'Failed to update admin emails.';
      this.toast.showError(msg);
    } finally {
      this.toast.stopLoading();
    }
  }

  async savePassword(): Promise<void> {
    if (this.newPassword().trim().length < 8) {
      this.toast.showError('New password must be at least 8 characters.');
      return;
    }
    this.toast.startLoading('Updating admin password...');
    try {
      const res = await firstValueFrom(
        this.http.put<AdminSettingsResponse & { success: boolean }>(
          '/api/admin/settings',
          {
            currentPassword: this.currentPassword(),
            newPassword: this.newPassword().trim(),
          },
          { headers: this.authHeaders() }
        )
      );
      this.hasCustomPassword.set(res.hasCustomPassword);
      this.currentPassword.set('');
      this.newPassword.set('');
      this.toast.showSuccess('Admin password updated!');
    } catch (err: unknown) {
      const msg = (err as { error?: { error?: string } })?.error?.error || 'Failed to update password.';
      this.toast.showError(msg);
    } finally {
      this.toast.stopLoading();
    }
  }
}
