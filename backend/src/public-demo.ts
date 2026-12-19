const DEMO_SESSION_ROUTES = new Set([
  '/api/auth/login',
  '/api/auth/refresh',
  '/api/auth/logout',
]);

/** Allow read-only requests plus session operations in the temporary public demo. */
export function isPublicDemoRequestAllowed(method: string, requestUrl: string): boolean {
  const normalizedMethod = method.toUpperCase();
  if (['GET', 'HEAD', 'OPTIONS'].includes(normalizedMethod)) return true;
  if (normalizedMethod !== 'POST') return false;

  const pathname = new URL(requestUrl, 'http://cirrus.local').pathname.replace(/\/$/, '');
  return DEMO_SESSION_ROUTES.has(pathname);
}
