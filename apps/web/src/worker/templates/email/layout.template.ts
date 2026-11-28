/** Escapes HTML special characters to prevent injection inside email templates. */
export function escapeHtml(value: string): string {
  return String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

export interface EmailLayoutParams {
  readonly title: string;
  readonly bodyHtml: string;
  readonly footerNote?: string;
}

/** Shared Profilease brutalist email frame used by all transactional emails. */
export function renderEmailLayout(params: EmailLayoutParams): string {
  const footer = params.footerNote
    ? `<p style="font-size: 11px; color: #737373; margin-top: 20px; border-top: 1px solid #e4e4e7; padding-top: 12px;">${params.footerNote}</p>`
    : '';

  return `
    <div style="font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace; padding: 24px; border: 2px solid #0a0a0a; max-width: 540px; background: #ffffff; color: #171717;">
      <h2 style="text-transform: uppercase; margin-top: 0; letter-spacing: -0.02em;">${escapeHtml(params.title)}</h2>
      ${params.bodyHtml}
      ${footer}
    </div>
  `.trim();
}
