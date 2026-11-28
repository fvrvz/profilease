import type { Env } from '../types';

export interface ResolvedWhatsAppTarget {
  readonly mode: 'meta_byo' | 'meta_managed' | 'webhook';
  readonly phoneNumberId?: string;
  readonly accessToken?: string;
  readonly templateName?: string;
  readonly webhookUrl?: string;
  readonly apiVersion: string;
}

/**
 * Resolves how WhatsApp notifications should be sent for a practitioner:
 * 1. Practitioner's own Meta WhatsApp Cloud API credentials (practitioner pays Meta directly).
 * 2. Platform-managed Meta credentials (when practitioner opted into managed monthly billing).
 * 3. Legacy/custom WHATSAPP_WEBHOOK_URL if configured on the worker.
 */
export function resolveWhatsAppTarget(
  profile: {
    whatsappPhoneNumberId?: string | null;
    whatsappAccessToken?: string | null;
    whatsappTemplateName?: string | null;
    whatsappManagedBilling?: number | null;
  } | null,
  env: Env
): ResolvedWhatsAppTarget | null {
  const apiVersion = env.META_WA_API_VERSION?.trim() || 'v27.0';

  if (profile?.whatsappPhoneNumberId?.trim() && profile?.whatsappAccessToken?.trim()) {
    return {
      mode: 'meta_byo',
      phoneNumberId: profile.whatsappPhoneNumberId.trim(),
      accessToken: profile.whatsappAccessToken.trim(),
      templateName: profile.whatsappTemplateName?.trim() || undefined,
      apiVersion,
    };
  }

  if (
    profile?.whatsappManagedBilling === 1 &&
    env.META_WA_PHONE_NUMBER_ID?.trim() &&
    env.META_WA_ACCESS_TOKEN?.trim()
  ) {
    return {
      mode: 'meta_managed',
      phoneNumberId: env.META_WA_PHONE_NUMBER_ID.trim(),
      accessToken: env.META_WA_ACCESS_TOKEN.trim(),
      templateName: profile.whatsappTemplateName?.trim() || undefined,
      apiVersion,
    };
  }

  if (env.WHATSAPP_WEBHOOK_URL?.trim()) {
    return {
      mode: 'webhook',
      webhookUrl: env.WHATSAPP_WEBHOOK_URL.trim(),
      apiVersion,
    };
  }

  return null;
}

function normalizeWhatsAppRecipient(phone: string): string {
  return phone.replace(/[^\d]/g, '');
}

/**
 * Sends a WhatsApp message using Meta's official Cloud API (v27.0) or configured webhook.
 * See: https://developers.facebook.com/docs/whatsapp/cloud-api/reference/messages
 */
export async function sendWhatsAppNotification(params: {
  target: ResolvedWhatsAppTarget;
  toPhone: string;
  textBody: string;
  templateParams?: readonly string[];
}): Promise<{ ok: boolean; error?: string }> {
  const to = normalizeWhatsAppRecipient(params.toPhone);
  if (to.length < 7) {
    return { ok: false, error: 'Invalid recipient phone number.' };
  }

  if (params.target.mode === 'webhook' && params.target.webhookUrl) {
    try {
      const res = await fetch(params.target.webhookUrl, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ to: params.toPhone, message: params.textBody }),
      });
      return res.ok ? { ok: true } : { ok: false, error: `Webhook status ${res.status}` };
    } catch (err) {
      return { ok: false, error: err instanceof Error ? err.message : 'Webhook request failed' };
    }
  }

  if (!params.target.phoneNumberId || !params.target.accessToken) {
    return { ok: false, error: 'Missing Meta WhatsApp Phone Number ID or Access Token.' };
  }

  const endpoint = `https://graph.facebook.com/${params.target.apiVersion}/${params.target.phoneNumberId}/messages`;
  const payload = params.target.templateName
    ? {
        messaging_product: 'whatsapp',
        recipient_type: 'individual',
        to,
        type: 'template',
        template: {
          name: params.target.templateName,
          language: { code: 'en_US' },
          ...(params.templateParams && params.templateParams.length > 0
            ? {
                components: [
                  {
                    type: 'body',
                    parameters: params.templateParams.map((text) => ({ type: 'text', text })),
                  },
                ],
              }
            : {}),
        },
      }
    : {
        messaging_product: 'whatsapp',
        recipient_type: 'individual',
        to,
        type: 'text',
        text: {
          preview_url: true,
          body: params.textBody,
        },
      };

  try {
    const res = await fetch(endpoint, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${params.target.accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(payload),
    });

    if (!res.ok) {
      const errBody = await res.text().catch(() => '');
      return { ok: false, error: `Meta Graph API (${res.status}): ${errBody.slice(0, 220)}` };
    }
    return { ok: true };
  } catch (err) {
    return { ok: false, error: err instanceof Error ? err.message : 'Meta Graph API request failed' };
  }
}
