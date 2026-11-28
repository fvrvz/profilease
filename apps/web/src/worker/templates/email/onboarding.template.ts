import { escapeHtml, renderEmailLayout } from './layout.template';

export interface OnboardingEmailTemplateParams {
  readonly name: string;
  readonly email: string;
  readonly previewUrl: string;
  readonly portalUrl: string;
  readonly tempPassword: string;
}

export function renderOnboardingEmail(params: OnboardingEmailTemplateParams): {
  subject: string;
  html: string;
} {
  const safeName = escapeHtml(params.name);
  const safeEmail = escapeHtml(params.email);
  const safePreview = escapeHtml(params.previewUrl);
  const safePortal = escapeHtml(params.portalUrl);
  const safePass = escapeHtml(params.tempPassword);

  return {
    subject: `Welcome to Profilease, ${params.name} — Your Portal Credentials`,
    html: renderEmailLayout({
      title: 'Welcome to Profilease',
      bodyHtml: `
        <p>Hi <strong>${safeName}</strong>, your onboarding is complete and your live portfolio is ready:</p>
        <p><a href="${safePreview}" style="color: #0a0a0a; font-weight: bold;">${safePreview}</a></p>
        <div style="background: #f4f4f5; border: 1px solid #d4d4d8; padding: 14px; margin: 18px 0;">
          <div><strong>Portal URL:</strong> <a href="${safePortal}" style="color: #0a0a0a;">${safePortal}</a></div>
          <div><strong>Username (Email):</strong> ${safeEmail}</div>
          <div><strong>Temporary Password:</strong> ${safePass}</div>
        </div>
      `,
      footerNote: 'For your security, you will be asked to set a new password immediately after logging in.',
    }),
  };
}
