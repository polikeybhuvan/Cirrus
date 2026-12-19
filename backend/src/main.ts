import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';
import * as express from 'express';
import cookieParser from 'cookie-parser';
import { isPublicDemoRequestAllowed } from './public-demo';

// ---------------------------------------------------------------------------
// Allowed CORS origins — configured dynamically via BASE_DOMAIN.
// Allows system subdomains (cloud, auth, cdn, admin, storage), apex domain,
// and user project subdomains (*.<BASE_DOMAIN>).
// In local development (NODE_ENV !== 'production'), localhost origins are also permitted.
// ---------------------------------------------------------------------------
const baseDomain = process.env.BASE_DOMAIN || 'yourdomain.com';

const PRODUCTION_ORIGINS = [
  `https://cloud.${baseDomain}`,
  `https://auth.${baseDomain}`,
  `https://cdn.${baseDomain}`,
  `https://admin.${baseDomain}`,
  `https://storage.${baseDomain}`,
  `https://${baseDomain}`,
];

const DEV_ORIGINS = [
  'http://localhost:3000',
  'http://localhost:3001',
  'http://localhost:5173',
  'http://127.0.0.1:3000',
  'http://localhost:5000',
];

const allowedOrigins =
  process.env.NODE_ENV === 'production'
    ? PRODUCTION_ORIGINS
    : [...PRODUCTION_ORIGINS, ...DEV_ORIGINS];

// ---------------------------------------------------------------------------
// Routes that legitimately receive large file payloads (10 MB limit).
// Everything else uses a strict 1 MB limit to prevent payload-flood attacks.
// ---------------------------------------------------------------------------
const LARGE_BODY_ROUTES = ['/api/storage/', '/api/upload'];

function isLargeBodyRoute(url: string): boolean {
  return LARGE_BODY_ROUTES.some((prefix) => url.startsWith(prefix));
}

async function bootstrap() {
  if (process.env.NODE_ENV === 'production') {
    const requiredSecrets = [
      'JWT_SECRET',
      'ADMIN_API_KEY',
      'ADMIN_PASSWORD',
      'BACKUP_ENCRYPTION_KEY',
      'POSTGRES_PASSWORD',
      'MYSQL_ROOT_PASSWORD',
      'MYSQL_PASSWORD',
      'MONGO_PASSWORD',
      'MINIO_ROOT_PASSWORD',
      'STORAGE_SECRET_KEY',
    ];
    const weakSecret = /cirrus(password|rootpassword)|change.?me|placeholder|generate.?a.?strong/i;
    const invalidSecrets = requiredSecrets.filter((name) => {
      const value = process.env[name] || '';
      return value.length < 32 || weakSecret.test(value);
    });
    if (invalidSecrets.length > 0) {
      throw new Error(
        `Refusing production startup: set strong (at least 32 characters) secrets for ${invalidSecrets.join(', ')}.`,
      );
    }
    if (!process.env.PLATFORM_ADMIN_EMAIL?.trim()) {
      throw new Error('Refusing production startup: PLATFORM_ADMIN_EMAIL must identify the first platform administrator.');
    }
  }

  const app = await NestFactory.create(AppModule, { bodyParser: false });

  // The temporary public-demo Compose overlay exposes the dashboard for
  // portfolio review. Keep its API read-only except for session operations.
  if (process.env.CIRRUS_PUBLIC_DEMO_READ_ONLY === 'true') {
    app.use((req: express.Request, res: express.Response, next: express.NextFunction) => {
      if (isPublicDemoRequestAllowed(req.method, req.originalUrl)) return next();
      return res.status(403).json({ message: 'This public Cirrus demo is read-only.' });
    });
  }

  // -------------------------------------------------------------------------
  // Cookie parser — required for JwtAuthGuard to read HttpOnly session cookies
  // -------------------------------------------------------------------------
  app.use(cookieParser());

  // -------------------------------------------------------------------------
  // Trust the first proxy (Traefik) so req.ip resolves to the real client IP
  // and X-Forwarded-For is honoured by the DDoS guard.
  // -------------------------------------------------------------------------
  const expressInstance = app.getHttpAdapter().getInstance() as express.Express;
  expressInstance.set('trust proxy', 1);
  expressInstance.disable('x-powered-by');

  // -------------------------------------------------------------------------
  // Security headers — applied to every response before any route handler.
  // -------------------------------------------------------------------------
  app.use((_req: express.Request, res: express.Response, next: express.NextFunction) => {
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('X-Frame-Options', 'DENY');
    res.setHeader('X-XSS-Protection', '1; mode=block');
    res.setHeader('Referrer-Policy', 'strict-origin-when-cross-origin');
    res.setHeader(
      'Permissions-Policy',
      'camera=(), microphone=(), geolocation=()',
    );
    res.setHeader(
      'Strict-Transport-Security',
      'max-age=31536000; includeSubDomains; preload',
    );
    next();
  });

  // -------------------------------------------------------------------------
  // Body parsing — route-aware limits:
  //   • Storage / upload routes  → 10 MB  (large files expected)
  //   • All other routes         →  1 MB  (strict, prevents payload floods)
  //
  // Raw body is captured for GitHub webhook HMAC verification.
  // -------------------------------------------------------------------------
  app.use((req: any, res: express.Response, next: express.NextFunction) => {
    const limit = isLargeBodyRoute(req.url) ? '10mb' : '1mb';
    express.json({
      limit,
      verify: (r: any, _res, buf) => {
        r.rawBody = buf;
      },
    })(req, res, next);
  });

  app.use(express.urlencoded({ extended: true, limit: '1mb' }));

  // -------------------------------------------------------------------------
  // CORS — locked to configured BASE_DOMAIN ecosystem (+ localhost in dev)
  // -------------------------------------------------------------------------
  app.enableCors({
    origin: (origin: string | undefined, callback: (err: Error | null, allow?: boolean) => void) => {
      // Allow requests with no origin (mobile apps, curl, server-to-server)
      if (!origin) return callback(null, true);

      try {
        const url = new URL(origin);
        const host = url.hostname;

        // Allow localhost and 127.0.0.1 strictly in non-production environments
        if (process.env.NODE_ENV !== 'production' && (host === 'localhost' || host === '127.0.0.1')) {
          return callback(null, true);
        }

        // Check explicit allowedOrigins list

        // Check explicit allowedOrigins list
        if (allowedOrigins.includes(origin)) {
          return callback(null, true);
        }
      } catch {
        // Invalid origin URL format
      }

      callback(null, false);
    },
    allowedHeaders: [
      'Content-Type',
      'Authorization',
      'x-admin-key',
      'x-user-id',
      'x-team-id',
      'apikey',
      'x-api-key',
      'x-github-event',
      'x-hub-signature-256',
    ],
    credentials: true,
  });

  await app.listen(process.env.PORT ?? 5000);
  console.log(
    `🚀 Cirrus Backend API listening on http://localhost:${process.env.PORT ?? 5000}`,
  );
  console.log(
    `🛡️  DDoS protection active | Allowed origins: ${allowedOrigins.join(', ')}`,
  );
}

bootstrap();
