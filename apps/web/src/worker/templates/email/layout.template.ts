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
  readonly badge?: string;
  readonly accentColor?: string;
  readonly subtitle?: string;
  readonly bodyHtml: string;
  readonly footerNote?: string;
  readonly baseUrl?: string;
}

/** Shared rich, responsive Profilease email frame used by all transactional emails. */
export function renderEmailLayout(params: EmailLayoutParams): string {
  const baseUrl = (params.baseUrl || 'https://profilease.byfaraaz.com').replace(/\/+$/, '');
  const accent = params.accentColor || '#0d9488';
  const badge = params.badge ? escapeHtml(params.badge) : 'NOTIFICATION';
  const subtitleHtml = params.subtitle
    ? `<p style="margin: 6px 0 0 0; font-size: 13px; color: #94a3b8; line-height: 1.5;">${escapeHtml(params.subtitle)}</p>`
    : '';
  const footerNoteHtml = params.footerNote
    ? `<p style="margin: 0 0 12px 0; font-size: 12px; color: #64748b; line-height: 1.6;">${escapeHtml(params.footerNote)}</p>`
    : '';

  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>${escapeHtml(params.title)}</title>
</head>
<body style="margin: 0; padding: 0; background-color: #f1f5f9; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; color: #0f172a; -webkit-font-smoothing: antialiased;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="background-color: #f1f5f9; padding: 32px 16px;">
    <tr>
      <td align="center">
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0" style="max-width: 600px; background-color: #ffffff; border-radius: 16px; overflow: hidden; border: 1px solid #e2e8f0; box-shadow: 0 10px 25px rgba(15, 23, 42, 0.06);">
          <!-- Branded Animated Header -->
          <tr>
            <td style="background: linear-gradient(135deg, #0f172a 0%, #1e293b 100%); background-color: #0f172a; padding: 24px 28px;">
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0">
                <tr>
                  <td valign="middle">
                    <table role="presentation" cellspacing="0" cellpadding="0" border="0">
                      <tr>
                        <td style="padding-right: 12px;" valign="middle">
                          <img src="${baseUrl}/profilease-brand.gif" width="42" height="42" alt="Profilease" style="display: block; border-radius: 10px; border: 1px solid rgba(255,255,255,0.15);" />
                        </td>
                        <td valign="middle">
                          <div style="font-size: 16px; font-weight: 800; letter-spacing: 0.04em; color: #ffffff;">PROFILEASE</div>
                          <div style="font-size: 11px; color: #94a3b8; margin-top: 2px;">by FaySo Labs</div>
                        </td>
                      </tr>
                    </table>
                  </td>
                  <td align="right" valign="middle">
                    <span style="display: inline-block; padding: 5px 10px; border-radius: 999px; background-color: rgba(20, 184, 166, 0.18); border: 1px solid ${accent}; color: #5eead4; font-size: 10px; font-weight: 700; letter-spacing: 0.08em; text-transform: uppercase;">
                      ${badge}
                    </span>
                  </td>
                </tr>
              </table>
              <div style="margin-top: 20px; border-top: 1px solid rgba(255,255,255,0.1); padding-top: 18px;">
                <h1 style="margin: 0; font-size: 22px; font-weight: 700; color: #ffffff; letter-spacing: -0.02em; line-height: 1.3;">
                  ${escapeHtml(params.title)}
                </h1>
                ${subtitleHtml}
              </div>
            </td>
          </tr>

          <!-- Main Body -->
          <tr>
            <td style="padding: 28px; font-size: 14px; line-height: 1.65; color: #334155;">
              ${params.bodyHtml}
            </td>
          </tr>

          <!-- Footer -->
          <tr>
            <td style="background-color: #f8fafc; border-top: 1px solid #e2e8f0; padding: 20px 28px;">
              ${footerNoteHtml}
              <table role="presentation" width="100%" cellspacing="0" cellpadding="0" border="0">
                <tr>
                  <td valign="middle" style="font-size: 11px; color: #94a3b8;">
                    <a href="${baseUrl}" style="color: #0d9488; text-decoration: none; font-weight: 600;">profilease.byfaraaz.com</a>
                    &nbsp;&middot;&nbsp; Automated transactional notice
                  </td>
                  <td align="right" valign="middle" style="font-size: 11px; color: #94a3b8;">
                    FaySo Labs
                  </td>
                </tr>
              </table>
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>`.trim();
}
