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
    ? `<tr><td style="padding: 5px 0; color: #64748b;">Requested Domain(s)</td><td style="padding: 5px 0; font-weight: 600; color: #0f172a;">${escapeHtml(params.domainIdeas)}</td></tr>`
    : '';
  const messageBlock = params.message
    ? `<div style="background-color: #f8fafc; border-left: 3px solid #0d9488; border-radius: 8px; padding: 14px 16px; margin-top: 16px; font-size: 13px; color: #334155;">
         <div style="font-size: 11px; font-weight: 700; text-transform: uppercase; color: #64748b; margin-bottom: 6px;">Message</div>
         ${escapeHtml(params.message)}
       </div>`
    : '';

  return {
    subject: `[Profilease Inquiry] ${params.topic} — ${params.profileName}`,
    html: renderEmailLayout({
      title: 'Support & Domain Request',
      badge: 'SUPPORT',
      subtitle: `New inquiry from ${params.profileName}`,
      bodyHtml: `
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="background-color: #f8fafc; border: 1px solid #e2e8f0; border-radius: 12px;">
          <tr>
            <td style="padding: 16px 18px;">
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="font-size: 13px;">
                <tr>
                  <td style="padding: 5px 0; color: #64748b; width: 150px;">Practitioner</td>
                  <td style="padding: 5px 0; font-weight: 700; color: #0f172a;">${escapeHtml(params.profileName)}</td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">Email</td>
                  <td style="padding: 5px 0;"><a href="mailto:${escapeHtml(params.profileEmail)}" style="color: #0d9488; text-decoration: none; font-weight: 600;">${escapeHtml(params.profileEmail)}</a></td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">Phone</td>
                  <td style="padding: 5px 0; color: #0f172a;">${escapeHtml(params.profilePhone || 'Not provided')}</td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">Topic</td>
                  <td style="padding: 5px 0; font-weight: 600; color: #0f172a;">${escapeHtml(params.topic)}</td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">Preferred Callback</td>
                  <td style="padding: 5px 0; font-weight: 700; color: #0d9488;">${escapeHtml(params.preferredContact.toUpperCase())}</td>
                </tr>
                ${domainRow}
              </table>
            </td>
          </tr>
        </table>
        ${messageBlock}
      `,
      footerNote: 'Reply directly to this email or call the practitioner, then update status in /admin/settings.',
    }),
  };
}
