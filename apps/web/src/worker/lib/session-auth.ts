import { readBillingSecret } from '@fvrvz/billing-sdk';
import type { Context } from 'hono';
import type { AppContext, Env } from '../types';
import { verifyCloudflareAccessJwt } from './cf-access';

const TOKEN_TTL_SECONDS = 12 * 60 * 60; // 12 hours
export const ADMIN_COOKIE_NAME = 'profilease_admin_session';
export const CLIENT_COOKIE_NAME = 'profilease_client_session';

export interface SessionTokenPayload {
  sub: string;
  role: 'admin' | 'client';
  profileId?: string;
  iat: number;
  exp: number;
}

function toBase64Url(bytes: Uint8Array): string {
  let binary = '';
  for (let i = 0; i < bytes.length; i += 1) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/g, '');
}

function fromBase64Url(input: string): Uint8Array<ArrayBuffer> | null {
  try {
    const padded = input.replace(/-/g, '+').replace(/_/g, '/') + '==='.slice((input.length + 3) % 4);
    const binary = atob(padded);
    const bytes = new Uint8Array(new ArrayBuffer(binary.length));
    for (let i = 0; i < binary.length; i += 1) {
      bytes[i] = binary.charCodeAt(i);
    }
    return bytes;
  } catch {
    return null;
  }
}

async function importHmacKey(secret: string): Promise<CryptoKey> {
  return crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(secret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign', 'verify']
  );
}

export async function getSessionSigningSecret(env: Env): Promise<string> {
  const billingKey = await readBillingSecret(env.BILLING_ADMIN_KEY);
  const secret =
    env.AUTH_SECRET ||
    env.BILLING_WEBHOOK_SECRET ||
    env.ADMIN_PASSWORD ||
    billingKey ||
    env.RESEND_API_KEY ||
    '';
  if (!secret) {
    throw new Error('Missing session signing secret (configure AUTH_SECRET or BILLING_WEBHOOK_SECRET)');
  }
  return secret;
}

export function readCookie(cookieHeader: string | undefined, name: string): string | null {
  if (!cookieHeader) return null;
  for (const part of cookieHeader.split(';')) {
    const idx = part.indexOf('=');
    if (idx === -1) continue;
    if (part.slice(0, idx).trim() === name) {
      return decodeURIComponent(part.slice(idx + 1).trim());
    }
  }
  return null;
}

export function buildSessionCookie(name: string, token: string | null, isHttps: boolean): string {
  const maxAge = token ? TOKEN_TTL_SECONDS : 0;
  const val = token ? encodeURIComponent(token) : '';
  const secure = isHttps ? '; Secure' : '';
  return `${name}=${val}; Path=/api; HttpOnly; SameSite=Strict${secure}; Max-Age=${maxAge}`;
}

export async function signSessionToken(
  payload: Omit<SessionTokenPayload, 'iat' | 'exp'>,
  env: Env
): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const fullPayload: SessionTokenPayload = {
    ...payload,
    iat: now,
    exp: now + TOKEN_TTL_SECONDS,
  };
  const payloadB64 = toBase64Url(new TextEncoder().encode(JSON.stringify(fullPayload)));
  const secret = await getSessionSigningSecret(env);
  const key = await importHmacKey(secret);
  const sig = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(payloadB64));
  return `${payloadB64}.${toBase64Url(new Uint8Array(sig))}`;
}

export async function verifyRawToken(
  token: string | undefined,
  env: Env
): Promise<SessionTokenPayload | null> {
  if (!token) return null;
  const parts = token.trim().split('.');
  if (parts.length !== 2) return null;

  const [payloadB64, sigB64] = parts;
  const sigBytes = fromBase64Url(sigB64);
  const payloadBytes = fromBase64Url(payloadB64);
  if (!sigBytes || !payloadBytes) return null;

  let secret: string;
  try {
    secret = await getSessionSigningSecret(env);
  } catch {
    return null;
  }
  const key = await importHmacKey(secret);
  const valid = await crypto.subtle.verify('HMAC', key, sigBytes, new TextEncoder().encode(payloadB64));
  if (!valid) return null;

  try {
    const parsed = JSON.parse(new TextDecoder().decode(payloadBytes)) as SessionTokenPayload;
    if (
      (parsed.role !== 'admin' && parsed.role !== 'client') ||
      typeof parsed.sub !== 'string' ||
      typeof parsed.exp !== 'number'
    ) {
      return null;
    }
    if (parsed.exp <= Math.floor(Date.now() / 1000)) {
      return null;
    }
    return parsed;
  } catch {
    return null;
  }
}

export async function verifySessionToken(
  authHeader: string | undefined,
  env: Env
): Promise<SessionTokenPayload | null> {
  if (!authHeader) return null;
  const trimmed = authHeader.trim();
  if (!trimmed.startsWith('Bearer ')) return null;
  return verifyRawToken(trimmed.slice(7), env);
}

export async function getCloudflareAccessAdmin(
  c: Context<AppContext>
): Promise<{ email: string } | null> {
  if (!c.env.CF_ACCESS_TEAM_DOMAIN || !c.env.CF_ACCESS_AUD) {
    return null;
  }
  const cfAccess = await verifyCloudflareAccessJwt(
    c.req.header('Cf-Access-Jwt-Assertion'),
    c.env.CF_ACCESS_TEAM_DOMAIN,
    c.env.CF_ACCESS_AUD
  );
  if (!cfAccess) return null;
  return { email: cfAccess.email || 'admin' };
}

export async function isAuthorizedAdminRequest(c: Context<AppContext>): Promise<boolean> {
  if (c.req.path.startsWith('/api/admin') && c.env.CF_ACCESS_TEAM_DOMAIN && c.env.CF_ACCESS_AUD) {
    const cfAccess = await getCloudflareAccessAdmin(c);
    if (!cfAccess) return false;
    // Valid Cloudflare Access JWT on /api/admin/* is sufficient for admin session bootstrap
    if (c.req.path === '/api/admin/session') return true;
  }

  const cookieToken = readCookie(c.req.header('Cookie'), ADMIN_COOKIE_NAME);
  const fromCookie = await verifyRawToken(cookieToken || undefined, c.env);
  if (fromCookie?.role === 'admin') return true;

  const payload = await verifySessionToken(c.req.header('Authorization'), c.env);
  return payload?.role === 'admin';
}

export async function verifyClientAccess(
  c: Context<AppContext>,
  targetProfileId?: string
): Promise<SessionTokenPayload | null> {
  const clientCookie = readCookie(c.req.header('Cookie'), CLIENT_COOKIE_NAME);
  const adminCookie = readCookie(c.req.header('Cookie'), ADMIN_COOKIE_NAME);
  const payload =
    (await verifyRawToken(clientCookie || undefined, c.env)) ||
    (await verifyRawToken(adminCookie || undefined, c.env)) ||
    (await verifySessionToken(c.req.header('Authorization'), c.env));
  if (!payload) return null;
  if (payload.role === 'admin') return payload;
  if (payload.role !== 'client' || !payload.profileId) return null;
  if (targetProfileId && payload.profileId !== targetProfileId) return null;
  return payload;
}
