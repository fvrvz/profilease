import { Hono } from 'hono';
import { desc, eq } from 'drizzle-orm';
import { drizzle } from 'drizzle-orm/d1';
import * as schema from '../db/schema';
import { appointments, availabilities, galleryItems, profiles, services, supportRequests } from '../db/schema';
import { formatProfileWithRelations } from '../db/profile.mapper';
import { validatePlanUpdate } from '../lib/plan-gating';
import { verifyClientAccess } from '../lib/session-auth';
import { dispatchContactAdminEmail, dispatchContactOtpEmail } from '../services/email.service';
import { resolveWhatsAppTarget, sendWhatsAppNotification } from '../services/whatsapp.service';
import { parseJson, type AppContext, type SocialLinkItem, type TestimonialItem } from '../types';

function generateSixDigitOtp(): string {
  const arr = new Uint32Array(1);
  crypto.getRandomValues(arr);
  return String(100000 + (arr[0] % 900000));
}

export const clientRoutes = new Hono<AppContext>();

clientRoutes.use('/*', async (c, next) => {
  const targetProfileId = c.req.query('profileId') || undefined;
  const session = await verifyClientAccess(c, targetProfileId);
  if (!session) {
    return c.json({ error: 'Unauthorized client access.' }, 401);
  }
  return next();
});

clientRoutes.get('/me', async (c) => {
  const profileId = c.req.query('profileId');
  if (!profileId) {
    return c.json({ error: 'Missing profileId query parameter' }, 400);
  }

  const db = drizzle(c.env.DB, { schema });
  const row = await db.select().from(profiles).where(eq(profiles.id, profileId)).get();
  if (!row) {
    return c.json({ error: 'Client profile not found' }, 404);
  }

  return c.json({ profile: await formatProfileWithRelations(row, db) });
});

clientRoutes.get('/appointments', async (c) => {
  const profileId = c.req.query('profileId');
  if (!profileId) {
    return c.json({ error: 'Missing profileId' }, 400);
  }

  const db = drizzle(c.env.DB, { schema });
  const rows = await db
    .select()
    .from(appointments)
    .where(eq(appointments.profileId, profileId))
    .orderBy(desc(appointments.createdAt))
    .all();

  return c.json(
    rows.map((r) => ({
      id: r.id,
      profileId: r.profileId,
      serviceId: r.serviceId,
      serviceTitle: r.serviceTitle,
      clientName: r.clientName,
      clientEmail: r.clientEmail,
      clientPhone: r.clientPhone,
      appointmentDate: r.appointmentDate,
      appointmentTime: r.appointmentTime,
      notes: r.notes || '',
      status: r.status,
      actionToken: r.actionToken,
      createdAt: r.createdAt,
    }))
  );
});

clientRoutes.patch('/appointments/:id/status', async (c) => {
  const id = c.req.param('id').trim();
  const body = await parseJson<{ status?: string }>(c.req.raw);
  const validStatuses = ['pending', 'confirmed', 'declined', 'cancelled', 'completed'];

  if (!body.status || !validStatuses.includes(body.status)) {
    return c.json(
      { error: `Invalid status. Must be one of: ${validStatuses.join(', ')}` },
      400
    );
  }

  const db = drizzle(c.env.DB, { schema });
  const current = await db.select().from(appointments).where(eq(appointments.id, id)).get();
  if (!current) {
    return c.json({ error: `Appointment '${id}' not found.` }, 404);
  }

  await db.update(appointments).set({ status: body.status }).where(eq(appointments.id, id));
  const updated = await db.select().from(appointments).where(eq(appointments.id, id)).get();

  return c.json({
    id: updated!.id,
    profileId: updated!.profileId,
    serviceId: updated!.serviceId,
    serviceTitle: updated!.serviceTitle,
    clientName: updated!.clientName,
    clientEmail: updated!.clientEmail,
    clientPhone: updated!.clientPhone,
    appointmentDate: updated!.appointmentDate,
    appointmentTime: updated!.appointmentTime,
    notes: updated!.notes || '',
    status: updated!.status,
    actionToken: updated!.actionToken,
    createdAt: updated!.createdAt,
  });
});

clientRoutes.put('/profile', async (c) => {
  const body = await parseJson<{
    id?: string;
    name?: string;
    title?: string;
    profession?: string;
    bio?: string;
    aboutDetailed?: string;
    avatarUrl?: string;
    phone?: string;
    customDomain?: string | null;
    location?: string;
    city?: string;
    clinicOrSchoolName?: string;
    country?: string;
    currency?: string;
    timezone?: string;
    timingsNote?: string;
    serviceMode?: string;
    googleReviewsUrl?: string | null;
    theme?: string;
    layoutVariant?: string;
    viewMode?: string;
    borderStyle?: string;
    themeOverrides?: Record<string, string> | null;
    customCss?: string | null;
    hidePlatformBranding?: boolean;
    credentials?: string[];
    socialLinks?: SocialLinkItem[];
    testimonials?: TestimonialItem[];
    services?: Array<{
      id?: string;
      name?: string;
      title?: string;
      description?: string;
      durationMinutes?: number;
      price?: number;
      category?: string;
      tags?: string[];
      isActive?: boolean;
    }>;
    availability?: Array<{
      id?: string;
      day?: string;
      dayOfWeek?: string;
      enabled: boolean;
      startTime?: string;
      endTime?: string;
      slotDurationMinutes?: number;
    }>;
    blockedDates?: string[];
    gallery?: Array<{
      id?: string;
      imageUrl: string;
      storageKey?: string;
      title?: string;
      caption?: string;
      category?: string;
      sortOrder?: number;
    }>;
    emergencyNotice?: string | null;
  }>(c.req.raw);

  if (!body.id) {
    return c.json({ error: 'Missing profile ID in update body.' }, 400);
  }

  const db = drizzle(c.env.DB, { schema });
  const current = await db.select().from(profiles).where(eq(profiles.id, body.id)).get();
  if (!current) {
    return c.json({ error: `Profile '${body.id}' not found.` }, 404);
  }

  const gatingError = validatePlanUpdate(current, body);
  if (gatingError) {
    return c.json({ error: gatingError }, 403);
  }

  await db
    .update(profiles)
    .set({
      name: body.name ?? current.name,
      title: body.title ?? current.title,
      profession: body.profession ?? current.profession,
      bio: body.bio ?? current.bio,
      aboutDetailed:
        body.aboutDetailed !== undefined
          ? body.aboutDetailed
          : (current.aboutDetailed ?? current.bio),
      avatarUrl: body.avatarUrl ?? current.avatarUrl,
      phone: body.phone ?? current.phone,
      customDomain:
        body.customDomain !== undefined ? body.customDomain?.trim() || null : current.customDomain,
      location: body.location !== undefined ? body.location : (current.location ?? ''),
      clinicOrSchoolName:
        body.clinicOrSchoolName !== undefined
          ? body.clinicOrSchoolName
          : (current.clinicOrSchoolName ?? ''),
      country: body.country ?? current.country,
      city: body.city !== undefined ? body.city.trim() : (current.city ?? ''),
      currency: body.currency ?? current.currency,
      timezone: body.timezone ?? current.timezone,
      timingsNote:
        body.timingsNote !== undefined ? body.timingsNote : (current.timingsNote ?? ''),
      serviceMode: body.serviceMode ?? current.serviceMode ?? 'clinic',
      theme: body.theme ?? current.theme,
      layoutVariant: body.layoutVariant ?? (current.layoutVariant || 'classic'),
      viewMode: body.viewMode ?? (current.viewMode || 'portfolio'),
      borderStyle:
        body.borderStyle === 'rounded' || body.borderStyle === 'sharp'
          ? body.borderStyle
          : (current.borderStyle || 'sharp'),
      themeOverridesJson:
        body.themeOverrides !== undefined
          ? JSON.stringify(body.themeOverrides)
          : (current.themeOverridesJson || null),
      customCss:
        body.customCss !== undefined ? body.customCss || null : (current.customCss || null),
      hidePlatformBranding:
        body.hidePlatformBranding !== undefined
          ? body.hidePlatformBranding
            ? 1
            : 0
          : (current.hidePlatformBranding || 0),
      emergencyNotice:
        body.emergencyNotice !== undefined
          ? body.emergencyNotice || null
          : (current.emergencyNotice ?? null),
      googleReviewsUrl:
        body.googleReviewsUrl !== undefined
          ? body.googleReviewsUrl?.trim() || null
          : (current.googleReviewsUrl ?? null),
      credentials: body.credentials ? JSON.stringify(body.credentials) : current.credentials,
      socialLinks: body.socialLinks
        ? JSON.stringify(body.socialLinks)
        : (current.socialLinks || null),
      testimonialsJson:
        body.testimonials !== undefined
          ? JSON.stringify(body.testimonials)
          : (current.testimonialsJson || null),
      blockedDatesJson:
        body.blockedDates !== undefined
          ? JSON.stringify(body.blockedDates)
          : (current.blockedDatesJson || null),
    })
    .where(eq(profiles.id, body.id));

  if (Array.isArray(body.services)) {
    await db.delete(services).where(eq(services.profileId, body.id));
    if (body.services.length > 0) {
      await db.insert(services).values(
        body.services.map((s) => ({
          id: s.id || `srv-${Date.now()}-${Math.random().toString(36).substring(2, 6)}`,
          profileId: body.id!,
          name: s.title || s.name || 'Consultation',
          description: s.description || '',
          durationMinutes: s.durationMinutes || 30,
          price: s.price || 0,
          category: s.category || 'Consultation',
          tagsJson: JSON.stringify(s.tags || []),
          isActive: s.isActive !== false ? 1 : 0,
        }))
      );
    }
  }

  if (Array.isArray(body.availability)) {
    await db.delete(availabilities).where(eq(availabilities.profileId, body.id));
    if (body.availability.length > 0) {
      await db.insert(availabilities).values(
        body.availability.map((a) => {
          const rawDay = a.day || a.dayOfWeek || 'Monday';
          const dayStr = rawDay.charAt(0).toUpperCase() + rawDay.slice(1).toLowerCase();
          return {
            id: a.id || `avail-${Date.now()}-${Math.random().toString(36).substring(2, 6)}`,
            profileId: body.id!,
            dayOfWeek: dayStr,
            enabled: a.enabled ? 1 : 0,
            startTime: a.startTime || '09:00',
            endTime: a.endTime || '17:00',
            slotDurationMinutes: a.slotDurationMinutes || 30,
          };
        })
      );
    }
  }

  if (Array.isArray(body.gallery)) {
    await db.delete(galleryItems).where(eq(galleryItems.profileId, body.id));
    if (body.gallery.length > 0) {
      await db.insert(galleryItems).values(
        body.gallery.map((g, idx) => ({
          id: g.id || `gal-${Date.now()}-${Math.random().toString(36).substring(2, 6)}`,
          profileId: body.id!,
          imageUrl: g.imageUrl,
          storageKey: g.storageKey || '',
          title: g.title || '',
          caption: g.caption || '',
          category: g.category || 'Showcase',
          sortOrder: g.sortOrder ?? idx,
        }))
      );
    }
  }

  const updatedRow = await db.select().from(profiles).where(eq(profiles.id, body.id)).get();
  if (!updatedRow) {
    return c.json({ error: 'Failed to retrieve updated profile' }, 500);
  }

  return c.json(await formatProfileWithRelations(updatedRow, db));
});

clientRoutes.post('/request-email-change', async (c) => {
  const body = await parseJson<{ profileId?: string; newEmail?: string }>(c.req.raw);
  const profileId = body.profileId?.trim();
  const newEmail = body.newEmail?.trim().toLowerCase();

  if (!profileId || !newEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(newEmail)) {
    return c.json({ error: 'Please enter a valid email address.' }, 400);
  }

  const db = drizzle(c.env.DB, { schema });
  const current = await db.select().from(profiles).where(eq(profiles.id, profileId)).get();
  if (!current) {
    return c.json({ error: 'Profile not found.' }, 404);
  }
  if (current.email.trim().toLowerCase() === newEmail) {
    return c.json({ error: 'New email matches your current registered email.' }, 400);
  }

  const existing = await db.select({ id: profiles.id }).from(profiles).where(eq(profiles.email, newEmail)).get();
  if (existing && existing.id !== profileId) {
    return c.json({ error: 'This email is already registered to another profile.' }, 409);
  }

  const otp = generateSixDigitOtp();
  const expiresAt = new Date(Date.now() + 15 * 60 * 1000).toISOString();

  await db
    .update(profiles)
    .set({ pendingEmail: newEmail, emailOtpCode: otp, emailOtpExpiresAt: expiresAt })
    .where(eq(profiles.id, profileId));

  const emailRes = await dispatchContactOtpEmail({
    env: c.env,
    toEmail: newEmail,
    name: current.name,
    otp,
    purpose: 'email_change',
    targetValue: newEmail,
  });

  if (!emailRes.sent) {
    return c.json(
      {
        sent: false,
        error: emailRes.error || 'Failed to send verification email.',
      },
      502
    );
  }

  return c.json({
    success: true,
    sent: true,
    message: `Verification code sent to ${newEmail}.`,
  });
});

clientRoutes.post('/verify-email-change', async (c) => {
  const body = await parseJson<{ profileId?: string; otp?: string }>(c.req.raw);
  const profileId = body.profileId?.trim();
  const otp = body.otp?.trim();

  if (!profileId || !otp) {
    return c.json({ error: 'Profile ID and verification code are required.' }, 400);
  }

  const db = drizzle(c.env.DB, { schema });
  const current = await db.select().from(profiles).where(eq(profiles.id, profileId)).get();
  if (!current || !current.pendingEmail || !current.emailOtpCode) {
    return c.json({ error: 'No pending email change request found.' }, 400);
  }

  if (!current.emailOtpExpiresAt || new Date(current.emailOtpExpiresAt).getTime() < Date.now()) {
    return c.json({ error: 'Verification code has expired. Please request a new one.' }, 400);
  }

  if (current.emailOtpCode !== otp) {
    return c.json({ error: 'Invalid verification code.' }, 400);
  }

  await db
    .update(profiles)
    .set({
      email: current.pendingEmail,
      pendingEmail: null,
      emailOtpCode: null,
      emailOtpExpiresAt: null,
    })
    .where(eq(profiles.id, profileId));

  const updated = await db.select().from(profiles).where(eq(profiles.id, profileId)).get();
  return c.json({ success: true, profile: await formatProfileWithRelations(updated!, db) });
});

clientRoutes.post('/request-phone-change', async (c) => {
  const body = await parseJson<{ profileId?: string; newPhone?: string }>(c.req.raw);
  const profileId = body.profileId?.trim();
  const newPhone = body.newPhone?.trim();

  if (!profileId || !newPhone || newPhone.replace(/\D/g, '').length < 7) {
    return c.json({ error: 'Please enter a valid mobile number (at least 7 digits).' }, 400);
  }

  const db = drizzle(c.env.DB, { schema });
  const current = await db.select().from(profiles).where(eq(profiles.id, profileId)).get();
  if (!current) {
    return c.json({ error: 'Profile not found.' }, 404);
  }

  const waTarget = resolveWhatsAppTarget(current, c.env);
  if (!waTarget) {
    return c.json(
      {
        configured: false,
        error: 'WhatsApp is not configured. Use Email Verification or configure Meta WhatsApp Cloud API below.',
      },
      400
    );
  }

  const otp = generateSixDigitOtp();
  const expiresAt = new Date(Date.now() + 15 * 60 * 1000).toISOString();

  await db
    .update(profiles)
    .set({ pendingPhone: newPhone, phoneOtpCode: otp, phoneOtpExpiresAt: expiresAt })
    .where(eq(profiles.id, profileId));

  const waRes = await sendWhatsAppNotification({
    target: waTarget,
    toPhone: newPhone,
    textBody: `Profilease verification OTP: ${otp} (valid for 15 minutes).`,
    templateParams: [otp],
  });

  if (!waRes.ok) {
    return c.json(
      { error: waRes.error || 'Failed to send WhatsApp OTP. Check your Meta WhatsApp credentials.' },
      502
    );
  }

  return c.json({
    success: true,
    channel: 'whatsapp',
    message: `OTP sent via WhatsApp to ${newPhone}.`,
  });
});

clientRoutes.post('/whatsapp-settings', async (c) => {
  const body = await parseJson<{
    profileId?: string;
    whatsappPhoneNumberId?: string;
    whatsappAccessToken?: string;
    whatsappTemplateName?: string;
    whatsappManagedBilling?: boolean;
    clearToken?: boolean;
  }>(c.req.raw);

  const profileId = body.profileId?.trim();
  if (!profileId) {
    return c.json({ error: 'Missing profileId.' }, 400);
  }

  const db = drizzle(c.env.DB, { schema });
  const current = await db.select().from(profiles).where(eq(profiles.id, profileId)).get();
  if (!current) {
    return c.json({ error: 'Profile not found.' }, 404);
  }

  const nextToken = body.clearToken
    ? null
    : body.whatsappAccessToken?.trim()
      ? body.whatsappAccessToken.trim()
      : current.whatsappAccessToken;

  await db
    .update(profiles)
    .set({
      whatsappPhoneNumberId: body.whatsappPhoneNumberId?.trim() || null,
      whatsappAccessToken: nextToken,
      whatsappTemplateName: body.whatsappTemplateName?.trim() || null,
      whatsappManagedBilling: body.whatsappManagedBilling ? 1 : 0,
    })
    .where(eq(profiles.id, profileId));

  const updated = await db.select().from(profiles).where(eq(profiles.id, profileId)).get();
  return c.json({ success: true, profile: await formatProfileWithRelations(updated!, db) });
});

clientRoutes.post('/whatsapp-test', async (c) => {
  const body = await parseJson<{ profileId?: string; toPhone?: string }>(c.req.raw);
  const profileId = body.profileId?.trim();
  if (!profileId) {
    return c.json({ error: 'Missing profileId.' }, 400);
  }

  const db = drizzle(c.env.DB, { schema });
  const current = await db.select().from(profiles).where(eq(profiles.id, profileId)).get();
  if (!current) {
    return c.json({ error: 'Profile not found.' }, 404);
  }

  const waTarget = resolveWhatsAppTarget(current, c.env);
  if (!waTarget) {
    return c.json(
      { error: 'WhatsApp is not configured. Save your Meta Phone Number ID & Access Token first.' },
      400
    );
  }

  const targetPhone = body.toPhone?.trim() || current.phone;
  const res = await sendWhatsAppNotification({
    target: waTarget,
    toPhone: targetPhone,
    textBody: `Profilease test: Meta WhatsApp Cloud API is connected for ${current.name}.`,
  });

  if (!res.ok) {
    return c.json({ success: false, error: res.error || 'Meta WhatsApp test failed.' }, 502);
  }
  return c.json({ success: true, message: `Test WhatsApp message sent to ${targetPhone}.` });
});

clientRoutes.post('/contact-admin', async (c) => {
  const body = await parseJson<{
    profileId?: string;
    topic?: string;
    preferredContact?: 'email' | 'phone' | 'both';
    domainIdeas?: string;
    message?: string;
  }>(c.req.raw);

  const profileId = body.profileId?.trim();
  const topic = body.topic?.trim() || 'Domain Options & Pricing';
  const preferredContact = body.preferredContact || 'email';
  const domainIdeas = body.domainIdeas?.trim() || '';
  const message = body.message?.trim() || '';

  if (!profileId) {
    return c.json({ error: 'Missing profileId.' }, 400);
  }
  if (!domainIdeas && !message) {
    return c.json({ error: 'Please enter preferred domain ideas or a message for the admin.' }, 400);
  }

  const db = drizzle(c.env.DB, { schema });
  const current = await db.select().from(profiles).where(eq(profiles.id, profileId)).get();
  if (!current) {
    return c.json({ error: 'Profile not found.' }, 404);
  }

  const requestId = `sup-${Date.now()}-${Math.random().toString(36).slice(2, 6)}`;
  await db.insert(supportRequests).values({
    id: requestId,
    profileId: current.id,
    profileName: current.name,
    profileEmail: current.email,
    profilePhone: current.phone || '',
    topic,
    preferredContact,
    domainIdeas,
    message,
    status: 'open',
  });

  c.executionCtx.waitUntil(
    dispatchContactAdminEmail({
      env: c.env,
      profileName: current.name,
      profileEmail: current.email,
      profilePhone: current.phone || '',
      topic,
      preferredContact,
      domainIdeas,
      message,
    })
  );

  return c.json({
    success: true,
    id: requestId,
    message: 'Request sent! Our admin will reply on your email or call you shortly.',
  });
});

clientRoutes.post('/verify-phone-change', async (c) => {
  const body = await parseJson<{ profileId?: string; otp?: string }>(c.req.raw);
  const profileId = body.profileId?.trim();
  const otp = body.otp?.trim();

  if (!profileId || !otp) {
    return c.json({ error: 'Profile ID and OTP are required.' }, 400);
  }

  const db = drizzle(c.env.DB, { schema });
  const current = await db.select().from(profiles).where(eq(profiles.id, profileId)).get();
  if (!current || !current.pendingPhone || !current.phoneOtpCode) {
    return c.json({ error: 'No pending mobile verification found.' }, 400);
  }

  if (!current.phoneOtpExpiresAt || new Date(current.phoneOtpExpiresAt).getTime() < Date.now()) {
    return c.json({ error: 'OTP has expired. Please request a new one.' }, 400);
  }

  if (current.phoneOtpCode !== otp) {
    return c.json({ error: 'Invalid OTP code.' }, 400);
  }

  await db
    .update(profiles)
    .set({
      phone: current.pendingPhone,
      pendingPhone: null,
      phoneOtpCode: null,
      phoneOtpExpiresAt: null,
    })
    .where(eq(profiles.id, profileId));

  const updated = await db.select().from(profiles).where(eq(profiles.id, profileId)).get();
  return c.json({ success: true, profile: await formatProfileWithRelations(updated!, db) });
});
