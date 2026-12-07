import { Service, inject, signal, PLATFORM_ID } from '@angular/core';
import { isPlatformBrowser } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { Router } from '@angular/router';
import { Observable, tap, catchError, throwError } from 'rxjs';
import { ClientLoginDto, ClientAuthResponse, UserProfile, UpdateProfileDto } from '@profilease/types';

@Service()
export class ClientAuthService {
  private readonly http = inject(HttpClient);
  private readonly router = inject(Router);
  private readonly platformId = inject(PLATFORM_ID);

  private readonly TOKEN_KEY = 'profilease_client_token';
  private readonly PROFILE_KEY = 'profilease_client_profile';

  readonly isAuthenticated = signal<boolean>(false);
  readonly currentProfile = signal<UserProfile | null>(null);

  constructor() {
    if (isPlatformBrowser(this.platformId)) {
      const token = sessionStorage.getItem(this.TOKEN_KEY);
      const profileJson = sessionStorage.getItem(this.PROFILE_KEY);
      if (token && profileJson) {
        try {
          const profile = JSON.parse(profileJson) as UserProfile;
          this.isAuthenticated.set(true);
          this.currentProfile.set(profile);
        } catch {
          this.logout();
        }
      }
    }
  }

  login(dto: ClientLoginDto): Observable<ClientAuthResponse> {
    return this.http.post<ClientAuthResponse>('/api/client/login', dto).pipe(
      tap((res) => {
        if (res.success && res.profile) {
          this.isAuthenticated.set(true);
          this.currentProfile.set(res.profile);
          if (isPlatformBrowser(this.platformId)) {
            sessionStorage.setItem(this.TOKEN_KEY, res.token);
            sessionStorage.setItem(this.PROFILE_KEY, JSON.stringify(res.profile));
          }
        }
      }),
      catchError((err: unknown) => throwError(() => err))
    );
  }

  updateProfile(dto: Partial<UpdateProfileDto>): Observable<UserProfile> {
    const profile = this.currentProfile();
    const fullDto: UpdateProfileDto = {
      ...dto,
      id: profile ? profile.id : (dto.id || ''),
    };

    return this.http.put<UserProfile>('/api/client/profile', fullDto).pipe(
      tap((updated) => {
        this.currentProfile.set(updated);
        if (isPlatformBrowser(this.platformId)) {
          sessionStorage.setItem(this.PROFILE_KEY, JSON.stringify(updated));
        }
      })
    );
  }

  changePassword(currentPassword: string, newPassword: string): Observable<{ success: boolean; profile: UserProfile }> {
    const profile = this.currentProfile();
    return this.http
      .post<{ success: boolean; profile: UserProfile }>('/api/client/change-password', {
        profileId: profile?.id || '',
        currentPassword,
        newPassword,
      })
      .pipe(
        tap((res) => {
          if (res.success && res.profile) {
            this.currentProfile.set(res.profile);
            if (isPlatformBrowser(this.platformId)) {
              sessionStorage.setItem(this.PROFILE_KEY, JSON.stringify(res.profile));
            }
          }
        })
      );
  }

  requestPasswordReset(email: string): Observable<{ success: boolean; message: string }> {
    return this.http.post<{ success: boolean; message: string }>('/api/client/forgot-password', { email });
  }

  resetPassword(token: string, newPassword: string): Observable<{ success: boolean; message: string }> {
    return this.http.post<{ success: boolean; message: string }>('/api/client/reset-password', {
      token,
      newPassword,
    });
  }

  refreshProfile(): Observable<{ profile: UserProfile }> {
    const profileId = this.currentProfile()?.id || '';
    return this.http.get<{ profile: UserProfile }>(`/api/client/me?profileId=${encodeURIComponent(profileId)}`).pipe(
      tap((res) => {
        if (res.profile) {
          this.setStoredProfile(res.profile);
        }
      })
    );
  }

  requestEmailChange(newEmail: string): Observable<{ success: boolean; sent: boolean; message: string }> {
    return this.http.post<{ success: boolean; sent: boolean; message: string }>('/api/client/request-email-change', {
      profileId: this.currentProfile()?.id || '',
      newEmail,
    });
  }

  verifyEmailChange(otp: string): Observable<{ success: boolean; profile: UserProfile }> {
    return this.http
      .post<{ success: boolean; profile: UserProfile }>('/api/client/verify-email-change', {
        profileId: this.currentProfile()?.id || '',
        otp,
      })
      .pipe(
        tap((res) => {
          if (res.success && res.profile) {
            this.setStoredProfile(res.profile);
          }
        })
      );
  }

  requestPhoneChange(newPhone: string): Observable<{ success: boolean; channel: string; message: string }> {
    return this.http.post<{ success: boolean; channel: string; message: string }>('/api/client/request-phone-change', {
      profileId: this.currentProfile()?.id || '',
      newPhone,
    });
  }

  verifyPhoneChange(otp: string): Observable<{ success: boolean; profile: UserProfile }> {
    return this.http
      .post<{ success: boolean; profile: UserProfile }>('/api/client/verify-phone-change', {
        profileId: this.currentProfile()?.id || '',
        otp,
      })
      .pipe(
        tap((res) => {
          if (res.success && res.profile) {
            this.setStoredProfile(res.profile);
          }
        })
      );
  }

  saveWhatsAppSettings(payload: {
    whatsappPhoneNumberId?: string;
    whatsappAccessToken?: string;
    whatsappTemplateName?: string;
    whatsappManagedBilling?: boolean;
    clearToken?: boolean;
  }): Observable<{ success: boolean; profile: UserProfile }> {
    return this.http
      .post<{ success: boolean; profile: UserProfile }>('/api/client/whatsapp-settings', {
        profileId: this.currentProfile()?.id || '',
        ...payload,
      })
      .pipe(
        tap((res) => {
          if (res.success && res.profile) {
            this.setStoredProfile(res.profile);
          }
        })
      );
  }

  testWhatsApp(toPhone?: string): Observable<{ success: boolean; message?: string; error?: string }> {
    return this.http.post<{ success: boolean; message?: string; error?: string }>('/api/client/whatsapp-test', {
      profileId: this.currentProfile()?.id || '',
      toPhone,
    });
  }

  private setStoredProfile(profile: UserProfile): void {
    this.currentProfile.set(profile);
    if (isPlatformBrowser(this.platformId)) {
      sessionStorage.setItem(this.PROFILE_KEY, JSON.stringify(profile));
    }
  }

  logout(): void {
    this.isAuthenticated.set(false);
    this.currentProfile.set(null);
    if (isPlatformBrowser(this.platformId)) {
      sessionStorage.removeItem(this.TOKEN_KEY);
      sessionStorage.removeItem(this.PROFILE_KEY);
      this.http.post('/api/client/logout', {}).subscribe({ error: () => {} });
    }
    this.router.navigate(['/portal/login']);
  }
}
