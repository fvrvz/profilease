import { Hono } from 'hono';
import { eq, sql } from 'drizzle-orm';
import { drizzle } from 'drizzle-orm/d1';
import * as schema from '../db/schema';
import { profiles } from '../db/schema';
import { dispatchUpiSubmissionEmail } from '../services/email.service';
import {
  BillingClient,
  verifyWebhookSignature,
  type BillingWebhookEvent,
} from '@fvrvz/billing-sdk';
import { parseJson, type AppContext } from '../types';

export const billingRoutes = new Hono<AppContext>();

billingRoutes.post('/paypal/create-order', async (c) => {
  const body = await parseJson<{
    profileId?: string;
    planId?: string;
    addon?: 'custom_domain';
    billingCycle?: 'yearly' | 'half_yearly';
    amountUsd?: number;
    cancelPath?: string;
  }>(c.req.raw);

  try {
    const sdk = new BillingClient({ baseUrl: c.env.PAY_API_URL });
    const planCode =
      body.addon === 'custom_domain'
        ? 'custom_domain'
        : `${body.planId || 'basic'}_${body.billingCycle || 'yearly'}`;
    const result = await sdk.createPayPalCheckout({
      appId: 'profilease',
      tenantId: body.profileId || 'pending',
      planCode,
      amountUsd: Number(body.amountUsd || 20),
      durationDays: body.billingCycle === 'half_yearly' ? 180 : 365,
      redirectUrl: `${new URL(c.req.url).origin}/billing/paypal/return`,
    });

    return c.json(result);
  } catch (err) {
    const message = err instanceof Error ? err.message : 'Unable to create PayPal order.';
    const status = message.includes('not configured') ? 503 : 502;
    return c.json({ error: message }, status);
  }
});

billingRoutes.post('/paypal/capture-order', async (c) => {
  const body = await parseJson<{
    orderId?: string;
    planId?: string;
    addon?: string;
    profileId?: string;
    email?: string;
  }>(c.req.raw);

  if (!body.orderId) {
    return c.json({ error: 'Missing PayPal orderId.' }, 400);
  }

  try {
    const sdk = new BillingClient({ baseUrl: c.env.PAY_API_URL });
    const capture = await sdk.capturePayPalOrder(body.orderId.trim());

    if (!capture.ok) {
      return c.json(
        { success: false, status: capture.status, orderId: body.orderId, error: 'Payment not completed.' },
        402
      );
    }

    const isAddon = body.addon === 'custom_domain';
    const plan = body.planId === 'mid' || body.planId === 'pro' ? body.planId : 'basic';
    const db = drizzle(c.env.DB, { schema });
    const updateValues = isAddon
      ? { customDomainAddon: 1 }
      : { subscriptionPlan: plan, subscriptionStatus: 'active' };

    if (body.profileId) {
      await db
        .update(profiles)
        .set(updateValues)
        .where(eq(profiles.id, body.profileId.trim()));
    } else if (body.email) {
      const cleanEmail = body.email.trim().toLowerCase();
      await db
        .update(profiles)
        .set(updateValues)
        .where(sql`LOWER(${profiles.email}) = ${cleanEmail}`);
    }

    return c.json({
      success: true,
      orderId: body.orderId.trim(),
      status: capture.status,
      invoiceNumber: capture.invoiceNumber,
      plan,
      addon: isAddon ? 'custom_domain' : undefined,
    });
  } catch (err) {
    console.error('PayPal capture-order error:', err);
    return c.json({ error: 'Failed to capture PayPal order.' }, 502);
  }
});

billingRoutes.post('/upi/create-intent', async (c) => {
  const body = await parseJson<{
    profileId?: string;
    planId?: string;
    addon?: 'custom_domain';
    billingCycle?: 'yearly' | 'half_yearly';
    amountUsd?: number;
  }>(c.req.raw);

  try {
    const sdk = new BillingClient({ baseUrl: c.env.PAY_API_URL });
    const planCode =
      body.addon === 'custom_domain'
        ? 'custom_domain'
        : `${body.planId || 'basic'}_${body.billingCycle || 'yearly'}`;
    const result = await sdk.createUpiIntent({
      appId: 'profilease',
      tenantId: body.profileId || 'pending',
      planCode,
      amountUsd: Number(body.amountUsd || 10),
      durationDays: body.billingCycle === 'half_yearly' ? 180 : 365,
    });
    return c.json(result);
  } catch (err) {
    const message =
      err instanceof Error
        ? err.message
        : 'Direct UPI is not configured on this server yet. Please use PayPal or contact support.';
    return c.json({ configured: false, error: message }, message.includes('not configured') ? 503 : 502);
  }
});

billingRoutes.post('/upi/submit-utr', async (c) => {
  const body = await parseJson<{
    profileId?: string;
    referenceId?: string;
    utrNumber?: string;
    planId?: string;
    addon?: string;
  }>(c.req.raw);

  const utr = body.utrNumber?.trim() || '';
  if (!body.profileId || !body.referenceId || utr.length < 8) {
    return c.json({ error: 'Please enter a valid UPI Transaction ID / UTR (min 8 characters).' }, 400);
  }

  const db = drizzle(c.env.DB, { schema });
  const profile = await db.select().from(profiles).where(eq(profiles.id, body.profileId.trim())).get();
  if (!profile) {
    return c.json({ error: 'Profile not found.' }, 404);
  }

  const sdk = new BillingClient({ baseUrl: c.env.PAY_API_URL });
  await sdk.submitUpiUtr(body.referenceId.trim(), utr).catch(() => {});

  await dispatchUpiSubmissionEmail({
    env: c.env,
    profileId: profile.id,
    profileName: profile.name,
    profileEmail: profile.email,
    referenceId: body.referenceId.trim(),
    utrNumber: utr,
    planId: body.planId || 'basic',
    addon: body.addon,
  });

  return c.json({
    success: true,
    message: `UTR ${utr} submitted! Your payment is queued for instant verification with 0% gateway fee.`,
  });
});

billingRoutes.get('/plans', async (c) => {
  try {
    const sdk = new BillingClient({ baseUrl: c.env.PAY_API_URL });
    return c.json(await sdk.listPlans('profilease'));
  } catch (err) {
    const message = err instanceof Error ? err.message : 'Unable to fetch live plans';
    return c.json({ error: message }, 502);
  }
});

billingRoutes.get('/hosted-url/:profileId', (c) => {
  const profileId = c.req.param('profileId');
  const sdk = new BillingClient({
    baseUrl: c.env.PAY_API_URL,
    hostedCheckoutBaseUrl: c.env.PAY_APP_URL,
  });
  return c.json({
    url: sdk.getHostedCheckoutUrl('profilease', profileId),
  });
});

billingRoutes.post('/webhook', async (c) => {
  const rawBody = await c.req.text();
  if (c.env.BILLING_WEBHOOK_SECRET) {
    const valid = await verifyWebhookSignature(
      rawBody,
      c.req.header('X-Billing-Signature'),
      c.env.BILLING_WEBHOOK_SECRET,
    );
    if (!valid) {
      return c.json({ error: 'Invalid webhook signature' }, 401);
    }
  }

  let payload: BillingWebhookEvent;
  try {
    payload = JSON.parse(rawBody) as BillingWebhookEvent;
  } catch {
    return c.json({ error: 'Invalid JSON payload' }, 400);
  }

  if (payload.appId !== 'profilease' || !payload.tenantId) {
    return c.json({ ok: true, ignored: true });
  }

  const db = drizzle(c.env.DB, { schema });
  if (
    payload.event === 'payment.completed' ||
    payload.event === 'subscription.renewed' ||
    payload.event === 'subscription.updated'
  ) {
    await db
      .update(profiles)
      .set({
        subscriptionStatus: payload.status === 'suspended' ? 'suspended' : 'active',
        ...(payload.planCode ? { subscriptionPlan: payload.planCode } : {}),
        ...(payload.endsAt ? { subscriptionEndsAt: payload.endsAt } : {}),
        ...(payload.event === 'payment.completed' ? { lastPaymentAt: new Date().toISOString() } : {}),
      })
      .where(eq(profiles.id, payload.tenantId))
      .run();
  } else if (payload.event === 'subscription.expired') {
    await db
      .update(profiles)
      .set({ subscriptionStatus: 'expired' })
      .where(eq(profiles.id, payload.tenantId))
      .run();
  }

  return c.json({ ok: true });
});
