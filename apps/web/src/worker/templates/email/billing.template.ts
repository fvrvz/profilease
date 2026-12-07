import { escapeHtml, renderEmailLayout } from './layout.template';

export function renderUpiSubmissionAdminEmail(params: {
  readonly profileId: string;
  readonly profileName: string;
  readonly profileEmail: string;
  readonly referenceId: string;
  readonly utrNumber: string;
  readonly planId: string;
  readonly addon?: string;
}): { subject: string; html: string } {
  const requested =
    params.addon === 'custom_domain'
      ? 'Custom Domain Add-on'
      : `${params.planId.toUpperCase()} Plan`;

  return {
    subject: `UPI Payment Submitted: ${params.profileName} (UTR ${params.utrNumber})`,
    html: renderEmailLayout({
      title: 'UPI Payment Verification Needed',
      badge: 'BILLING',
      accentColor: '#f59e0b',
      subtitle: `${params.profileName} submitted a UTR for approval.`,
      bodyHtml: `
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="background-color: #f8fafc; border: 1px solid #e2e8f0; border-radius: 12px; margin-bottom: 20px;">
          <tr>
            <td style="padding: 16px 18px;">
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="font-size: 13px;">
                <tr>
                  <td style="padding: 5px 0; color: #64748b; width: 135px;">Practitioner</td>
                  <td style="padding: 5px 0; font-weight: 700; color: #0f172a;">${escapeHtml(params.profileName)} (${escapeHtml(params.profileEmail)})</td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">Profile ID</td>
                  <td style="padding: 5px 0; font-family: ui-monospace, SFMono-Regular, Menlo, monospace; color: #0f172a;">${escapeHtml(params.profileId)}</td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">Requested</td>
                  <td style="padding: 5px 0; font-weight: 700; color: #0d9488;">${escapeHtml(requested)}</td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">Reference ID</td>
                  <td style="padding: 5px 0; font-family: ui-monospace, SFMono-Regular, Menlo, monospace; color: #0f172a;">${escapeHtml(params.referenceId)}</td>
                </tr>
                <tr>
                  <td style="padding: 5px 0; color: #64748b;">UTR / Txn Ref</td>
                  <td style="padding: 5px 0; font-family: ui-monospace, SFMono-Regular, Menlo, monospace; font-weight: 700; color: #0f172a;">${escapeHtml(params.utrNumber)}</td>
                </tr>
              </table>
            </td>
          </tr>
        </table>
        <a href="https://profilease.byfaraaz.com/admin" style="display: inline-block; background-color: #0f172a; color: #ffffff; padding: 11px 20px; border-radius: 10px; text-decoration: none; font-weight: 700; font-size: 13px;">
          Review in Admin Console &rarr;
        </a>
      `,
      footerNote: 'Verify this UTR in your UPI app/bank statement and activate the plan or add-on in /admin.',
    }),
  };
}
