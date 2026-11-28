import { Resend } from 'resend';
import { drizzle } from 'drizzle-orm/d1';
import * as schema from '../db/schema';
import { getAdminConfig } from '../lib/admin-settings';
import type { Env } from '../types';
import { resolveWhatsAppTarget, sendWhatsAppNotification } from './whatsapp.service';
import {
  renderBookingReceivedClientEmail,
  renderBookingRequestProfessionalEmail,
  renderContactAdminEmail,
  renderContactOtpEmail,
  renderOnboardingEmail,
  renderPasswordResetEmail,
  renderUpiSubmissionAdminEmail,
} from '../templates/email';

function getFromAddress(env: Env, label: string, overrideEmail?: string): string {
  const fromEmail = overrideEmail?.trim() || env.RESEND_FROM_EMAIL?.trim() || 'noreply@profilease.byfaraaz.com';
  return `${label} <${fromEmail}>`;
}

export async function dispatchOnboardingNotifications(params: {
  env: Env;
  origin: string;
  name: string;
  email: string;
  phone: string;
  slug: string;
  customDomain: string | null;
  tempPassword: string;
}): Promise<void> {
  const previewUrl = params.customDomain
    ? `https://${params.customDomain}`
    : `${params.origin}/@${params.slug}`;
  const portalUrl = `${params.origin}/portal/login`;

  const whatsappText = `Onboarding done! Welcome to Profilease, ${params.name}. Live preview: ${previewUrl}. Check your registered email (${params.email}) for your Practitioner Portal credentials.`;
  if (params.phone) {
    const waTarget = resolveWhatsAppTarget(null, params.env);
    if (waTarget) {
      await sendWhatsAppNotification({
        target: waTarget,
        toPhone: params.phone,
        textBody: whatsappText,
      });
    } else {
      console.log(`[WHATSAPP ONBOARDING] To: ${params.phone} | ${whatsappText}`);
    }
  }

  const apiKey = params.env.RESEND_API_KEY;
  if (!apiKey || !params.email) return;

  const resend = new Resend(apiKey);
  const rendered = renderOnboardingEmail({
    name: params.name,
    email: params.email,
    previewUrl,
    portalUrl,
    tempPassword: params.tempPassword,
  });

  const { data, error } = await resend.emails.send(
    {
      from: getFromAddress(params.env, 'Profilease'),
      to: [params.email],
      subject: rendered.subject,
      html: rendered.html,
    },
    { idempotencyKey: `onboarding/${params.slug}-${Date.now()}` }
  );

  if (error) {
    console.error('Resend onboarding email error:', error);
  } else {
    console.log('Resend onboarding email sent:', data?.id);
  }
}

export async function dispatchBookingEmails(params: {
  env: Env;
  professionalEmail: string;
  professionalName: string;
  clientEmail: string;
  clientName: string;
  serviceTitle: string;
  appointmentDate: string;
  appointmentTime: string;
  acceptUrl: string;
  declineUrl: string;
}): Promise<void> {
  const apiKey = params.env.RESEND_API_KEY;
  if (!apiKey) return;

  const resend = new Resend(apiKey);
  const proEmail = renderBookingRequestProfessionalEmail(params);
  const clientEmail = renderBookingReceivedClientEmail(params);

  const proRes = await resend.emails.send({
    from: getFromAddress(params.env, 'Profilease'),
    to: [params.professionalEmail],
    subject: proEmail.subject,
    html: proEmail.html,
  });
  if (proRes.error) {
    console.error('Resend dispatch error (professional):', proRes.error);
  }

  const clientRes = await resend.emails.send({
    from: getFromAddress(params.env, 'Profilease'),
    to: [params.clientEmail],
    subject: clientEmail.subject,
    html: clientEmail.html,
  });
  if (clientRes.error) {
    console.error('Resend dispatch error (client):', clientRes.error);
  }
}

export async function dispatchPasswordResetEmail(params: {
  env: Env;
  email: string;
  name: string;
  resetUrl: string;
}): Promise<void> {
  if (!params.env.RESEND_API_KEY) return;
  const resend = new Resend(params.env.RESEND_API_KEY);
  const rendered = renderPasswordResetEmail({ name: params.name, resetUrl: params.resetUrl });

  const { error } = await resend.emails.send({
    from: getFromAddress(params.env, 'Profilease Security'),
    to: [params.email],
    subject: rendered.subject,
    html: rendered.html,
  });
  if (error) {
    console.error('Resend password reset email error:', error);
  }
}

export async function dispatchContactOtpEmail(params: {
  env: Env;
  toEmail: string;
  name: string;
  otp: string;
  purpose: 'email_change' | 'phone_change_fallback';
  targetValue: string;
}): Promise<{ sent: boolean; error?: string }> {
  if (!params.env.RESEND_API_KEY) {
    console.log(`[CONTACT OTP] To: ${params.toEmail} | Target: ${params.targetValue} | Code: ${params.otp}`);
    return { sent: false, error: 'RESEND_API_KEY is not configured on the server.' };
  }

  const resend = new Resend(params.env.RESEND_API_KEY);
  const rendered = renderContactOtpEmail({
    name: params.name,
    otp: params.otp,
    targetValue: params.targetValue,
  });

  const { data, error } = await resend.emails.send({
    from: getFromAddress(params.env, 'Profilease Security'),
    to: [params.toEmail],
    subject: rendered.subject,
    html: rendered.html,
  });

  if (error) {
    console.error('Resend contact OTP email error:', error);
    return { sent: false, error: error.message };
  }
  console.log('Resend contact OTP email sent:', data?.id);
  return { sent: true };
}

export async function dispatchUpiSubmissionEmail(params: {
  env: Env;
  profileId: string;
  profileName: string;
  profileEmail: string;
  referenceId: string;
  utrNumber: string;
  planId: string;
  addon?: string;
}): Promise<void> {
  const db = drizzle(params.env.DB, { schema });
  const adminCfg = await getAdminConfig(db, params.env);
  const adminEmail = adminCfg.notificationEmail || params.env.ADMIN_EMAIL;

  if (!params.env.RESEND_API_KEY || !adminEmail) {
    console.log('[UPI SUBMISSION]', JSON.stringify(params));
    return;
  }

  const resend = new Resend(params.env.RESEND_API_KEY);
  const rendered = renderUpiSubmissionAdminEmail(params);

  const { error } = await resend.emails.send(
    {
      from: getFromAddress(params.env, 'Profilease Billing'),
      to: [adminEmail],
      subject: rendered.subject,
      html: rendered.html,
    },
    { idempotencyKey: `upi-utr/${params.referenceId}` }
  );
  if (error) {
    console.error('Resend UPI submission email error:', error);
  }
}

export async function dispatchContactAdminEmail(params: {
  env: Env;
  profileName: string;
  profileEmail: string;
  profilePhone: string;
  topic: string;
  preferredContact: string;
  domainIdeas?: string;
  message?: string;
}): Promise<void> {
  const db = drizzle(params.env.DB, { schema });
  const adminCfg = await getAdminConfig(db, params.env);
  const adminEmail = adminCfg.notificationEmail || params.env.ADMIN_EMAIL;

  if (!params.env.RESEND_API_KEY || !adminEmail) {
    console.log('[CONTACT ADMIN]', JSON.stringify(params));
    return;
  }

  const resend = new Resend(params.env.RESEND_API_KEY);
  const rendered = renderContactAdminEmail(params);

  const { error } = await resend.emails.send({
    from: getFromAddress(params.env, 'Profilease Support', params.env.RESEND_SUPPORT_EMAIL || 'contact@profilease.byfaraaz.com'),
    to: [adminEmail],
    replyTo: params.profileEmail,
    subject: rendered.subject,
    html: rendered.html,
  });
  if (error) {
    console.error('Resend contact admin email error:', error);
  }
}
