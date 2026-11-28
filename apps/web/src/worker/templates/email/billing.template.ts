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
      bodyHtml: `
        <p><strong>Practitioner:</strong> ${escapeHtml(params.profileName)} (${escapeHtml(params.profileEmail)})</p>
        <p><strong>Profile ID:</strong> ${escapeHtml(params.profileId)}</p>
        <p><strong>Requested:</strong> ${escapeHtml(requested)}</p>
        <p><strong>Reference ID:</strong> ${escapeHtml(params.referenceId)}</p>
        <p><strong>UTR / Txn Ref:</strong> ${escapeHtml(params.utrNumber)}</p>
      `,
      footerNote: 'Verify this UTR in your UPI app/bank statement and activate the plan or add-on in /admin.',
    }),
  };
}
