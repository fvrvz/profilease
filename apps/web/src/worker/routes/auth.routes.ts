import { Hono } from 'hono';
import { desc, eq, sql } from 'drizzle-orm';
import { drizzle } from 'drizzle-orm/d1';
import * as schema from '../db/schema';
import { profiles, supportRequests } from '../db/schema';
import { formatProfileWithRelations } from '../db/profile.mapper';
import { getAdminConfig, upsertPlatformSetting } from '../lib/admin-settings';
import { hashPassword, verifyPassword } from '../lib/crypto';
import {
  ADMIN_COOKIE_NAME,
  buildSessionCookie,
  CLIENT_COOKIE_NAME,
  getCloudflareAccessAdmin,
  isAuthorizedAdminRequest,
  signSessionToken,
  verifyClientAccess,
} from '../lib/session-auth';
import { dispatchPasswordResetEmail } from '../services/email.service';
import { parseJson, type AppContext } from '../types';

export const authRoutes = new Hono<AppContext>();

authRoutes.post('/admin/login', async (c) => {
  const body = await parseJson<{ email?: string; password?: string }>(c.req.raw);
  const db = drizzle(c.env.DB, { schema });
  const cfg = await getAdminConfig(db, c.env);

  const emailMatches = body.email?.toLowerCase().trim() === cfg.adminEmail.toLowerCase();
  const passwordMatches = cfg.passwordHash
    ? await verifyPassword(body.password || '', cfg.passwordHash)
    : body.password === cfg.fallbackPassword;

  if (emailMatches && passwordMatches) {
    const token = await signSessionToken({ sub: cfg.adminEmail, role: 'admin' }, c.env);
    const isHttps = c.req.url.startsWith('https://');
    c.header('Set-Cookie', buildSessionCookie(ADMIN_COOKIE_NAME, token, isHttps));
    return c.json({
      success: true,
      token,
      username: cfg.adminEmail,
    });
  }

  return c.json({ error: 'Invalid admin credentials' }, 401);
});

authRoutes.get('/admin/session', async (c) => {
  const cfAdmin = await getCloudflareAccessAdmin(c);
  if (cfAdmin) {
    const db = drizzle(c.env.DB, { schema });
    const cfg = await getAdminConfig(db, c.env);
    const username = cfAdmin.email || cfg.adminEmail;
    const token = await signSessionToken({ sub: username, role: 'admin' }, c.env);
    const isHttps = c.req.url.startsWith('https://');
    c.header('Set-Cookie', buildSessionCookie(ADMIN_COOKIE_NAME, token, isHttps));
    return c.json({
      authenticated: true,
      username,
      token,
      authMode: 'cloudflare-access',
    });
  }

  if (!(await isAuthorizedAdminRequest(c))) {
    return c.json({ authenticated: false }, 401);
  }
  const db = drizzle(c.env.DB, { schema });
  const cfg = await getAdminConfig(db, c.env);
  return c.json({ authenticated: true, username: cfg.adminEmail, authMode: 'session' });
});

authRoutes.post('/admin/logout', (c) => {
  const isHttps = c.req.url.startsWith('https://');
  c.header('Set-Cookie', buildSessionCookie(ADMIN_COOKIE_NAME, null, isHttps));
  return c.json({ success: true });
});

authRoutes.get('/admin/settings', async (c) => {
  if (!(await isAuthorizedAdminRequest(c))) {
    return c.json({ error: 'Unauthorized admin access.' }, 401);
  }
  const db = drizzle(c.env.DB, { schema });
  const cfg = await getAdminConfig(db, c.env);
  return c.json({
    adminEmail: cfg.adminEmail,
    notificationEmail: cfg.notificationEmail,
    hasCustomPassword: Boolean(cfg.passwordHash),
  });
});

authRoutes.put('/admin/settings', async (c) => {
  if (!(await isAuthorizedAdminRequest(c))) {
    return c.json({ error: 'Unauthorized admin access.' }, 401);
  }
  const body = await parseJson<{
    adminEmail?: string;
    notificationEmail?: string;
    currentPassword?: string;
    newPassword?: string;
  }>(c.req.raw);

  const db = drizzle(c.env.DB, { schema });
  const cfg = await getAdminConfig(db, c.env);

  const nextAdminEmail = body.adminEmail?.trim().toLowerCase();
  const nextNotificationEmail = body.notificationEmail?.trim().toLowerCase();

  if (nextAdminEmail && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(nextAdminEmail)) {
    return c.json({ error: 'Invalid admin email address.' }, 400);
  }
  if (nextNotificationEmail && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(nextNotificationEmail)) {
    return c.json({ error: 'Invalid notification email address.' }, 400);
  }

  if (body.newPassword) {
    if (body.newPassword.trim().length < 8) {
      return c.json({ error: 'New admin password must be at least 8 characters.' }, 400);
    }
    const currMatches = cfg.passwordHash
      ? await verifyPassword(body.currentPassword || '', cfg.passwordHash)
      : body.currentPassword === cfg.fallbackPassword;
    if (!currMatches) {
      return c.json({ error: 'Current password is incorrect.' }, 401);
    }
    const newHash = await hashPassword(body.newPassword.trim());
    await upsertPlatformSetting(db, 'admin_password_hash', newHash);
  }

  if (nextAdminEmail) {
    await upsertPlatformSetting(db, 'admin_email', nextAdminEmail);
  }
  if (nextNotificationEmail !== undefined) {
    await upsertPlatformSetting(db, 'admin_notification_email', nextNotificationEmail || nextAdminEmail || cfg.adminEmail);
  }

  const updated = await getAdminConfig(db, c.env);
  return c.json({
    success: true,
    adminEmail: updated.adminEmail,
    notificationEmail: updated.notificationEmail,
    hasCustomPassword: Boolean(updated.passwordHash),
  });
});

authRoutes.get('/admin/support-requests', async (c) => {
  if (!(await isAuthorizedAdminRequest(c))) {
    return c.json({ error: 'Unauthorized admin access.' }, 401);
  }
  const db = drizzle(c.env.DB, { schema });
  const rows = await db.select().from(supportRequests).orderBy(desc(supportRequests.createdAt)).all();
  return c.json({ requests: rows });
});

authRoutes.patch('/admin/support-requests/:id', async (c) => {
  if (!(await isAuthorizedAdminRequest(c))) {
    return c.json({ error: 'Unauthorized admin access.' }, 401);
  }
  const id = c.req.param('id').trim();
  const body = await parseJson<{ status?: string }>(c.req.raw);
  const valid = ['open', 'contacted', 'resolved'];
  if (!body.status || !valid.includes(body.status)) {
    return c.json({ error: 'Invalid status.' }, 400);
  }
  const db = drizzle(c.env.DB, { schema });
  await db.update(supportRequests).set({ status: body.status }).where(eq(supportRequests.id, id));
  return c.json({ success: true });
});

authRoutes.post('/client/login', async (c) => {
  const body = await parseJson<{ email?: string; accessKey?: string }>(c.req.raw);
  if (!body.email || !body.accessKey) {
    return c.json({ error: 'Missing client email or access key' }, 400);
  }

  const cleanEmail = body.email.trim().toLowerCase();
  const key = body.accessKey.trim();
  const db = drizzle(c.env.DB, { schema });

  const row = await db
    .select()
    .from(profiles)
    .where(sql`LOWER(${profiles.email}) = ${cleanEmail}`)
    .get();

  if (!row) {
    return c.json({ error: 'Invalid client credentials or unauthorized profile.' }, 401);
  }
  if (row.subscriptionStatus === 'suspended' || row.subscriptionStatus === 'expired') {
    return c.json(
      { error: 'Your workspace subscription is suspended or expired. Please contact support to renew.' },
      403
    );
  }

  const isLegacyDemoAlias =
    (cleanEmail === 'contact@drelenavance.com' && (key === 'vance2026' || key === 'elena2026')) ||
    (cleanEmail === 'marcus@chenphysics.edu' && (key === 'chen2026' || key === 'marcus2026'));

  const validPassword = isLegacyDemoAlias || (await verifyPassword(key, row.clientAccessKey));
  if (!validPassword) {
    return c.json({ error: 'Invalid client credentials or unauthorized profile.' }, 401);
  }

  if (!row.clientAccessKey.startsWith('sha256$') && !isLegacyDemoAlias) {
    const upgradedHash = await hashPassword(key);
    await db
      .update(profiles)
      .set({ clientAccessKey: upgradedHash })
      .where(eq(profiles.id, row.id));
  }

  const profile = await formatProfileWithRelations(row, db);
  const token = await signSessionToken(
    { sub: profile.email, role: 'client', profileId: profile.id },
    c.env
  );
  const isHttps = c.req.url.startsWith('https://');
  c.header('Set-Cookie', buildSessionCookie(CLIENT_COOKIE_NAME, token, isHttps));
  return c.json({
    success: true,
    token,
    profile,
  });
});

authRoutes.get('/client/session', async (c) => {
  const session = await verifyClientAccess(c);
  if (!session || session.role !== 'client' || !session.profileId) {
    return c.json({ authenticated: false }, 401);
  }
  return c.json({ authenticated: true, profileId: session.profileId, email: session.sub });
});

authRoutes.post('/client/logout', (c) => {
  const isHttps = c.req.url.startsWith('https://');
  c.header('Set-Cookie', buildSessionCookie(CLIENT_COOKIE_NAME, null, isHttps));
  return c.json({ success: true });
});

authRoutes.post('/client/change-password', async (c) => {
  const body = await parseJson<{
    profileId?: string;
    currentPassword?: string;
    newPassword?: string;
  }>(c.req.raw);

  if (!body.profileId || !body.currentPassword || !body.newPassword) {
    return c.json({ error: 'Missing required password fields.' }, 400);
  }
  if (!(await verifyClientAccess(c, body.profileId))) {
    return c.json({ error: 'Unauthorized client access.' }, 401);
  }
  if (body.newPassword.trim().length < 8) {
    return c.json({ error: 'New password must be at least 8 characters.' }, 400);
  }

  const db = drizzle(c.env.DB, { schema });
  const row = await db.select().from(profiles).where(eq(profiles.id, body.profileId)).get();

  if (!row || !(await verifyPassword(body.currentPassword.trim(), row.clientAccessKey))) {
    return c.json({ error: 'Current temporary password is incorrect.' }, 401);
  }

  const newHash = await hashPassword(body.newPassword.trim());
  await db
    .update(profiles)
    .set({ clientAccessKey: newHash, mustChangePassword: 0 })
    .where(eq(profiles.id, body.profileId));

  const updated = await db.select().from(profiles).where(eq(profiles.id, body.profileId)).get();
  if (!updated) {
    return c.json({ error: 'Profile not found after update.' }, 404);
  }

  return c.json({ success: true, profile: await formatProfileWithRelations(updated, db) });
});

authRoutes.post('/client/forgot-password', async (c) => {
  const body = await parseJson<{ email?: string }>(c.req.raw);
  if (!body.email) {
    return c.json({ error: 'Email address is required.' }, 400);
  }

  const cleanEmail = body.email.trim().toLowerCase();
  const db = drizzle(c.env.DB, { schema });
  const row = await db
    .select({ id: profiles.id, name: profiles.name, email: profiles.email })
    .from(profiles)
    .where(sql`LOWER(${profiles.email}) = ${cleanEmail}`)
    .get();

  if (row) {
    const resetToken = `rst-${crypto.randomUUID().replace(/-/g, '')}`;
    const expiresAt = new Date(Date.now() + 60 * 60 * 1000).toISOString();
    await db
      .update(profiles)
      .set({ passwordResetToken: resetToken, passwordResetExpiresAt: expiresAt })
      .where(eq(profiles.id, row.id));

    const resetUrl = `${new URL(c.req.url).origin}/portal/reset-password?token=${resetToken}`;
    c.executionCtx.waitUntil(
      dispatchPasswordResetEmail({
        env: c.env,
        email: row.email,
        name: row.name,
        resetUrl,
      })
    );
  }

  return c.json({
    success: true,
    message: 'If an account matches that email, a password reset link has been sent.',
  });
});

authRoutes.post('/client/reset-password', async (c) => {
  const body = await parseJson<{ token?: string; newPassword?: string }>(c.req.raw);
  if (!body.token || !body.newPassword) {
    return c.json({ error: 'Missing reset token or new password.' }, 400);
  }
  if (body.newPassword.trim().length < 8) {
    return c.json({ error: 'New password must be at least 8 characters.' }, 400);
  }

  const db = drizzle(c.env.DB, { schema });
  const row = await db
    .select()
    .from(profiles)
    .where(eq(profiles.passwordResetToken, body.token.trim()))
    .get();

  if (
    !row ||
    !row.passwordResetExpiresAt ||
    new Date(row.passwordResetExpiresAt).getTime() < Date.now()
  ) {
    return c.json({ error: 'Invalid or expired password reset link.' }, 400);
  }

  const newHash = await hashPassword(body.newPassword.trim());
  await db
    .update(profiles)
    .set({
      clientAccessKey: newHash,
      mustChangePassword: 0,
      passwordResetToken: null,
      passwordResetExpiresAt: null,
    })
    .where(eq(profiles.id, row.id));

  return c.json({
    success: true,
    message: 'Password has been reset successfully. You can now log in.',
  });
});
