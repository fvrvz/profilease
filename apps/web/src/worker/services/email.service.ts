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
  const fromEmail = params.env.RESEND_FROM_EMAIL || 'onboarding@resend.dev';
  const rendered = renderOnboardingEmail({
    name: params.name,
    email: params.email,
    previewUrl,
    portalUrl,
    tempPassword: params.tempPassword,
  });

  try {
    await resend.emails.send({
      from: `Profilease <${fromEmail}>`,
      to: [params.email],
      subject: rendered.subject,
      html: rendered.html,
    });
  } catch (err) {
    console.error('Resend onboarding email error:', err);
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
  const fromEmail = params.env.RESEND_FROM_EMAIL || 'onboarding@resend.dev';
  const proEmail = renderBookingRequestProfessionalEmail(params);
  const clientEmail = renderBookingReceivedClientEmail(params);

  try {
    await resend.emails.send({
      from: `Profilease <${fromEmail}>`,
      to: [params.professionalEmail],
      subject: proEmail.subject,
      html: proEmail.html,
    });
  } catch (err) {
    console.error('Resend dispatch error (professional):', err);
  }

  try {
    await resend.emails.send({
      from: `Profilease <${fromEmail}>`,
      to: [params.clientEmail],
      subject: clientEmail.subject,
      html: clientEmail.html,
    });
  } catch (err) {
    console.error('Resend dispatch error (client):', err);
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
  const fromEmail = params.env.RESEND_FROM_EMAIL || 'onboarding@resend.dev';
  const rendered = renderPasswordResetEmail({ name: params.name, resetUrl: params.resetUrl });

  try {
    await resend.emails.send({
      from: `Profilease Security <${fromEmail}>`,
      to: [params.email],
      subject: rendered.subject,
      html: rendered.html,
    });
  } catch (err) {
    console.error('Resend password reset email error:', err);
  }
}

export async function dispatchContactOtpEmail(params: {
  env: Env;
  toEmail: string;
  name: string;
  otp: string;
  purpose: 'email_change' | 'phone_change_fallback';
  targetValue: string;
}): Promise<boolean> {
  if (!params.env.RESEND_API_KEY) {
    console.log(`[CONTACT OTP] To: ${params.toEmail} | Target: ${params.targetValue} | Code: ${params.otp}`);
    return false;
  }
  const resend = new Resend(params.env.RESEND_API_KEY);
  const fromEmail = params.env.RESEND_FROM_EMAIL || 'onboarding@resend.dev';
  const rendered = renderContactOtpEmail({
    name: params.name,
    otp: params.otp,
    targetValue: params.targetValue,
  });

  try {
    await resend.emails.send({
      from: `Profilease Security <${fromEmail}>`,
      to: [params.toEmail],
      subject: rendered.subject,
      html: rendered.html,
    });
    return true;
  } catch (err) {
    console.error('Resend contact OTP email error:', err);
    return false;
  }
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
  const fromEmail = params.env.RESEND_FROM_EMAIL || 'onboarding@resend.dev';
  const rendered = renderUpiSubmissionAdminEmail(params);

  try {
    await resend.emails.send({
      from: `Profilease Billing <${fromEmail}>`,
      to: [adminEmail],
      subject: rendered.subject,
      html: rendered.html,
    });
  } catch (err) {
    console.error('Resend UPI submission email error:', err);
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
  const fromEmail = params.env.RESEND_FROM_EMAIL || 'onboarding@resend.dev';
  const rendered = renderContactAdminEmail(params);

  try {
    await resend.emails.send({
      from: `Profilease Support <${fromEmail}>`,
      to: [adminEmail],
      replyTo: params.profileEmail,
      subject: rendered.subject,
      html: rendered.html,
    });
  } catch (err) {
    console.error('Resend contact admin email error:', err);
  }
}
