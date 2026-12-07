import { isPlatformBrowser } from '@angular/common';
import { HttpInterceptorFn } from '@angular/common/http';
import { inject, PLATFORM_ID } from '@angular/core';

const ADMIN_TOKEN_KEY = 'profilease_admin_token';
const CLIENT_TOKEN_KEY = 'profilease_client_token';

function isPublicClientAuthEndpoint(url: string): boolean {
  return (
    url.includes('/api/client/login') ||
    url.includes('/api/client/forgot-password') ||
    url.includes('/api/client/reset-password')
  );
}

function isProtectedAdminProfilesEndpoint(url: string, method: string): boolean {
  if (!url.includes('/api/profiles')) return false;
  if (method === 'GET') {
    return /\/api\/profiles\/?(?:\?|$)/.test(url);
  }
  return method === 'POST' || method === 'PUT' || method === 'DELETE';
}

export const authInterceptor: HttpInterceptorFn = (req, next) => {
  const platformId = inject(PLATFORM_ID);
  if (!isPlatformBrowser(platformId) || req.headers.has('Authorization')) {
    return next(req);
  }

  let token: string | null = null;
  if (req.url.includes('/api/admin/') || isProtectedAdminProfilesEndpoint(req.url, req.method)) {
    token = sessionStorage.getItem(ADMIN_TOKEN_KEY);
  } else if (req.url.includes('/api/client/') && !isPublicClientAuthEndpoint(req.url)) {
    token = sessionStorage.getItem(CLIENT_TOKEN_KEY);
  }

  if (!token) {
    return next(req);
  }

  return next(
    req.clone({
      setHeaders: { Authorization: `Bearer ${token}` },
    })
  );
};
