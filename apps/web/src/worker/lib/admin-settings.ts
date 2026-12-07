import { eq } from 'drizzle-orm';
import type { DrizzleD1Database } from 'drizzle-orm/d1';
import type * as schema from '../db/schema';
import { platformSettings } from '../db/schema';
import type { Env } from '../types';

export interface AdminConfig {
  readonly adminEmail: string;
  readonly notificationEmail: string;
  readonly passwordHash: string | null;
  readonly fallbackPassword: string;
}

export async function getAdminConfig(
  db: DrizzleD1Database<typeof schema>,
  env: Env
): Promise<AdminConfig> {
  let rows: Array<{ key: string; value: string }> = [];
  try {
    rows = await db.select().from(platformSettings).all();
  } catch {
    // Table may not exist yet in unit-test or unmigrated local envs; fall back cleanly to env vars.
  }

  const map = new Map(rows.map((r) => [r.key, r.value]));
  const adminEmail = (map.get('admin_email') || env.ADMIN_EMAIL || 'admin@profilease.io').trim();
  const notificationEmail = (map.get('admin_notification_email') || adminEmail).trim();
  const passwordHash = map.get('admin_password_hash') || null;
  const isDevOrTest = env.NODE_ENV === 'development' || env.NODE_ENV === 'test';
  const fallbackPassword = env.ADMIN_PASSWORD || (isDevOrTest ? 'admin123' : '');

  return { adminEmail, notificationEmail, passwordHash, fallbackPassword };
}

export async function upsertPlatformSetting(
  db: DrizzleD1Database<typeof schema>,
  key: string,
  value: string
): Promise<void> {
  const existing = await db.select().from(platformSettings).where(eq(platformSettings.key, key)).get();
  if (existing) {
    await db
      .update(platformSettings)
      .set({ value, updatedAt: new Date().toISOString() })
      .where(eq(platformSettings.key, key));
  } else {
    await db.insert(platformSettings).values({
      key,
      value,
      updatedAt: new Date().toISOString(),
    });
  }
}
