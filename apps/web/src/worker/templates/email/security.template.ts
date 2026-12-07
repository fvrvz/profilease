import { escapeHtml, renderEmailLayout } from './layout.template';

export function renderPasswordResetEmail(params: {
  readonly name: string;
  readonly resetUrl: string;
}): { subject: string; html: string } {
  return {
    subject: 'Reset Your Profilease Practitioner Password',
    html: renderEmailLayout({
      title: 'Password Reset Request',
      badge: 'SECURITY',
      accentColor: '#6366f1',
      subtitle: 'This link expires in 60 minutes.',
      bodyHtml: `
        <p style="margin: 0 0 14px 0;">Hello <strong>${escapeHtml(params.name)}</strong>,</p>
        <p style="margin: 0 0 22px 0;">We received a request to reset your Practitioner Portal password. Click the button below to choose a new password:</p>
        <div style="margin: 22px 0;">
          <a href="${escapeHtml(params.resetUrl)}" style="display: inline-block; padding: 13px 24px; background-color: #0f172a; color: #ffffff; border-radius: 10px; text-decoration: none; font-weight: 700; font-size: 13px;">
            Reset Password &rarr;
          </a>
        </div>
      `,
      footerNote: 'If you did not request this password reset, you can safely ignore this email — your account remains secure.',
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
      title: 'Verification Code',
      badge: 'VERIFICATION',
      accentColor: '#6366f1',
      subtitle: 'Valid for 15 minutes.',
      bodyHtml: `
        <p style="margin: 0 0 14px 0;">Hello <strong>${escapeHtml(params.name)}</strong>,</p>
        <p style="margin: 0 0 18px 0;">Enter the 6-digit verification code below to confirm <strong>${escapeHtml(params.targetValue)}</strong>:</p>
        <div style="background-color: #f8fafc; border: 1px solid #cbd5e1; border-radius: 12px; padding: 18px 24px; text-align: center; margin: 18px 0;">
          <span style="font-family: ui-monospace, SFMono-Regular, Menlo, monospace; font-size: 32px; font-weight: 800; letter-spacing: 8px; color: #0f172a;">
            ${escapeHtml(params.otp)}
          </span>
        </div>
      `,
      footerNote: 'Do not share this code with anyone. If you did not request this change, ignore this message.',
    }),
  };
}
