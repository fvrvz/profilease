import { Component, ElementRef, HostListener, inject, signal } from '@angular/core';
import { RouterOutlet, RouterLink, RouterLinkActive } from '@angular/router';
import { TranslocoPipe } from '@jsverse/transloco';
import { ClientAuthService } from '@service/client-auth.service';
import { SupportModalService } from '@service/support-modal.service';
import { ContactAdminModalComponent } from '@shared/components/contact-admin-modal.component';
import { LangSwitcherComponent } from '@shared/components/lang-switcher.component';
import { SharpIconComponent } from '@shared/components/sharp-icon.component';

@Component({
  selector: 'app-portal-layout',
  imports: [
    RouterOutlet,
    RouterLink,
    RouterLinkActive,
    TranslocoPipe,
    LangSwitcherComponent,
    SharpIconComponent,
    ContactAdminModalComponent,
  ],
  templateUrl: './portal-layout.component.html',
})
export class PortalLayoutComponent {
  readonly authService = inject(ClientAuthService);
  readonly supportModal = inject(SupportModalService);
  private readonly hostRef = inject(ElementRef<HTMLElement>);

  readonly menuOpen = signal<boolean>(false);
  readonly currentPassword = signal<string>('');
  readonly newPassword = signal<string>('');
  readonly confirmPassword = signal<string>('');
  readonly passwordError = signal<string | null>(null);
  readonly isUpdatingPassword = signal<boolean>(false);

  toggleMenu(event: Event): void {
    event.stopPropagation();
    this.menuOpen.update((v) => !v);
  }

  closeMenu(): void {
    this.menuOpen.set(false);
  }

  @HostListener('document:click', ['$event'])
  onDocumentClick(event: Event): void {
    if (!this.menuOpen()) return;
    const target = event.target as HTMLElement | null;
    if (target && !target.closest('[data-portal-account-menu]')) {
      this.menuOpen.set(false);
    }
  }

  onFieldInput(field: 'curr' | 'new' | 'conf', event: Event): void {
    const val = (event.target as HTMLInputElement).value;
    if (field === 'curr') this.currentPassword.set(val);
    else if (field === 'new') this.newPassword.set(val);
    else this.confirmPassword.set(val);
  }

  onChangePassword(event: Event): void {
    event.preventDefault();
    this.passwordError.set(null);

    const curr = this.currentPassword().trim();
    const next = this.newPassword().trim();
    const conf = this.confirmPassword().trim();

    if (!curr || next.length < 8) {
      this.passwordError.set('Enter your temporary password and a new password (min 8 characters).');
      return;
    }
    if (next !== conf) {
      this.passwordError.set('New password and confirmation do not match.');
      return;
    }

    this.isUpdatingPassword.set(true);
    this.authService.changePassword(curr, next).subscribe({
      next: () => {
        this.isUpdatingPassword.set(false);
        this.currentPassword.set('');
        this.newPassword.set('');
        this.confirmPassword.set('');
      },
      error: (err: unknown) => {
        this.isUpdatingPassword.set(false);
        const msg =
          (err as { error?: { error?: string } })?.error?.error || 'Could not update password.';
        this.passwordError.set(msg);
      },
    });
  }

  logout(): void {
    this.authService.logout();
  }
}
