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
      title: `Welcome, ${params.name}`,
      badge: 'WELCOME',
      subtitle: 'Your live portfolio and practitioner scheduling workspace are ready.',
      bodyHtml: `
        <p style="margin: 0 0 16px 0;">Hi <strong>${safeName}</strong>, your Profilease workspace has been provisioned. Share your live portfolio link with clients or sign in to customize your services and schedule.</p>

        <div style="margin: 20px 0;">
          <a href="${safePreview}" style="display: inline-block; background-color: #0d9488; color: #ffffff; padding: 12px 22px; border-radius: 10px; text-decoration: none; font-weight: 700; font-size: 13px; margin-right: 10px;">
            View Live Portfolio &rarr;
          </a>
          <a href="${safePortal}" style="display: inline-block; background-color: #0f172a; color: #ffffff; padding: 12px 22px; border-radius: 10px; text-decoration: none; font-weight: 700; font-size: 13px;">
            Open Portal Login
          </a>
        </div>

        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="background-color: #f8fafc; border: 1px solid #e2e8f0; border-radius: 12px; margin-top: 18px;">
          <tr>
            <td style="padding: 16px 18px;">
              <div style="font-size: 11px; font-weight: 700; text-transform: uppercase; letter-spacing: 0.06em; color: #64748b; margin-bottom: 10px;">
                Practitioner Portal Credentials
              </div>
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="font-size: 13px;">
                <tr>
                  <td style="padding: 5px 0; color: #64748b; width: 150px;">Portal URL</td>
                  <td style="padding: 5px 0;"><a href="${safePortal}" style="color: #0d9488; font-weight: 600; text-decoration: none;">${safePortal}</a></td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">Username (Email)</td>
                  <td style="padding: 5px 0; font-weight: 600; color: #0f172a;">${safeEmail}</td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">Temporary Password</td>
                  <td style="padding: 5px 0; font-family: ui-monospace, SFMono-Regular, Menlo, monospace; font-weight: 700; color: #0f172a;">${safePass}</td>
                </tr>
              </table>
            </td>
          </tr>
        </table>
      `,
      footerNote: 'For your security, you will be prompted to set a new password immediately after your first sign-in.',
    }),
  };
}
