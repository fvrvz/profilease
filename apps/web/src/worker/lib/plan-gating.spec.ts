import { describe, it, expect } from 'vitest';
import { validatePlanUpdate } from './plan-gating';
import type { ProfileRecord } from '../db/schema';

const baseProfile: ProfileRecord = {
  id: 'prof-1',
  slug: 'dr-test',
  name: 'Dr. Test',
  profession: 'doctor',
  title: 'MD',
  bio: 'Bio',
  avatarUrl: 'https://example.com/a.jpg',
  theme: 'medical-teal',
  customDomain: null,
  clientAccessKey: 'hash',
  mustChangePassword: 0,
  email: 'test@example.com',
  phone: '123',
  city: 'New York',
  country: 'US',
  currency: 'USD',
  timezone: 'UTC',
  credentials: '[]',
  socialLinks: '[]',
  location: 'NYC',
  clinicOrSchoolName: 'Clinic',
  aboutDetailed: 'Bio',
  timingsNote: '',
  emergencyNotice: null,
  serviceMode: 'clinic',
  testimonialsJson: '[]',
  googleReviewsUrl: null,
  subscriptionPlan: 'basic',
  subscriptionStatus: 'active',
  subscriptionEndsAt: null,
  billingNotes: null,
  lastPaymentAt: null,
  lastPaymentAmount: 0,
  layoutVariant: 'classic',
  viewMode: 'portfolio',
  borderStyle: 'sharp',
  themeOverridesJson: null,
  customCss: null,
  hidePlatformBranding: 0,
  customDomainAddon: 0,
  extraServiceSlots: 0,
  passwordResetToken: null,
  passwordResetExpiresAt: null,
  pendingEmail: null,
  emailOtpCode: null,
  emailOtpExpiresAt: null,
  pendingPhone: null,
  phoneOtpCode: null,
  phoneOtpExpiresAt: null,
  whatsappPhoneNumberId: null,
  whatsappAccessToken: null,
  whatsappTemplateName: null,
  whatsappManagedBilling: 0,
  blockedDatesJson: null,
  profileViews: 0,
  createdAt: '2026-01-01',
};

describe('worker plan gating', () => {
  it('blocks layout switching on basic plan while allowing Google Reviews', () => {
    expect(validatePlanUpdate(baseProfile, { layoutVariant: 'split-sidebar' })).toContain('Mid or Pro');
    expect(validatePlanUpdate(baseProfile, { googleReviewsUrl: 'https://g.page/test' })).toBeNull();
  });

  it('enforces gallery photo limits per plan', () => {
    const sevenPhotos = Array.from({ length: 7 }, (_, i) => ({ id: `g-${i}` }));
    expect(validatePlanUpdate(baseProfile, { gallery: sevenPhotos })).toContain('gallery limit');
    expect(validatePlanUpdate({ ...baseProfile, subscriptionPlan: 'mid' }, { gallery: sevenPhotos })).toBeNull();
  });

  it('allows custom domain on basic only when customDomainAddon is enabled', () => {
    expect(validatePlanUpdate(baseProfile, { customDomain: 'abc.com' })).toContain('add-on');
    expect(validatePlanUpdate({ ...baseProfile, customDomainAddon: 1 }, { customDomain: 'abc.com' })).toBeNull();
  });

  it('allows custom CSS and 4 views on pro plan', () => {
    const proProfile: ProfileRecord = { ...baseProfile, subscriptionPlan: 'pro' };
    expect(
      validatePlanUpdate(proProfile, {
        layoutVariant: 'split-sidebar',
        viewMode: 'executive-dark',
        customCss: '.portfolio-root { color: red; }',
        hidePlatformBranding: true,
      })
    ).toBeNull();
  });
});
