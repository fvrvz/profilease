import { escapeHtml, renderEmailLayout } from './layout.template';

export function renderContactAdminEmail(params: {
  readonly profileName: string;
  readonly profileEmail: string;
  readonly profilePhone: string;
  readonly topic: string;
  readonly preferredContact: string;
  readonly domainIdeas?: string;
  readonly message?: string;
}): { subject: string; html: string } {
  const domainRow = params.domainIdeas
    ? `<p><strong>Requested Domain(s):</strong> ${escapeHtml(params.domainIdeas)}</p>`
    : '';
  const messageRow = params.message
    ? `<div style="background: #f4f4f5; border: 1px solid #d4d4d8; padding: 12px; margin-top: 12px;"><strong>Message:</strong><br/>${escapeHtml(params.message)}</div>`
    : '';

  return {
    subject: `[Profilease Inquiry] ${params.topic} — ${params.profileName}`,
    html: renderEmailLayout({
      title: 'Practitioner Support / Domain Request',
      bodyHtml: `
        <p><strong>Practitioner:</strong> ${escapeHtml(params.profileName)}</p>
        <p><strong>Email:</strong> ${escapeHtml(params.profileEmail)}</p>
        <p><strong>Phone:</strong> ${escapeHtml(params.profilePhone || 'Not provided')}</p>
        <p><strong>Topic:</strong> ${escapeHtml(params.topic)}</p>
        <p><strong>Preferred Callback:</strong> ${escapeHtml(params.preferredContact.toUpperCase())}</p>
        ${domainRow}
        ${messageRow}
      `,
      footerNote: 'Reply directly to this email or call the practitioner, then update status in /admin/settings.',
    }),
  };
}
