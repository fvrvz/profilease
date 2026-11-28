import { escapeHtml, renderEmailLayout } from './layout.template';

export function renderPasswordResetEmail(params: {
  readonly name: string;
  readonly resetUrl: string;
}): { subject: string; html: string } {
  return {
    subject: 'Reset Your Profilease Practitioner Password',
    html: renderEmailLayout({
      title: 'Password Reset Request',
      bodyHtml: `
        <p>Hello ${escapeHtml(params.name)},</p>
        <p>We received a request to reset your Practitioner Portal password. Click the button below within 1 hour to set a new password:</p>
        <p style="margin: 24px 0;">
          <a href="${escapeHtml(params.resetUrl)}" style="display: inline-block; padding: 12px 20px; background: #0a0a0a; color: #fff; text-decoration: none; font-weight: bold; text-transform: uppercase;">
            Reset Password &rarr;
          </a>
        </p>
      `,
      footerNote: 'If you did not request this, you can safely ignore this email.',
    }),
  };
}

export function renderContactOtpEmail(params: {
  readonly name: string;
  readonly otp: string;
  readonly targetValue: string;
}): { subject: string; html: string } {
  return {
    subject: `Verify your new Profilease email: ${params.otp}`,
    html: renderEmailLayout({
      title: 'Verify New Email Address',
      bodyHtml: `
        <p>Hello ${escapeHtml(params.name)},</p>
        <p>Use the 6-digit verification code below to confirm <strong>${escapeHtml(params.targetValue)}</strong>. This code expires in 15 minutes.</p>
        <div style="font-size: 28px; font-weight: bold; letter-spacing: 6px; padding: 14px 18px; background: #f4f4f5; border: 2px solid #0a0a0a; display: inline-block; margin: 16px 0;">
          ${escapeHtml(params.otp)}
        </div>
      `,
      footerNote: 'If you did not request this change, ignore this message.',
    }),
  };
}
