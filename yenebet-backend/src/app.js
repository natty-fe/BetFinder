import cors from 'cors';
import express from 'express';
import rateLimit from 'express-rate-limit';
import helmet from 'helmet';

import { env } from './config/env.js';
import { authenticate } from './middleware/authenticate.js';
import { errorBody, errorHandler } from './middleware/errorHandler.js';
import { contractsRouter } from './routes/contracts.js';
import { propertiesRouter } from './routes/properties.js';
import { yenebetRouter } from './routes/yenebet.js';
import { adminRouter } from './routes/admin.js';
import { requireRole } from './middleware/requireRole.js';
import { aiConfigured } from './services/ai.js';
import { NotFoundError } from './utils/AppError.js';

/* Admins can do everything in the console. Moderators handle problems between owners and
   renters: issues, reports, support messages, hiding or restoring a listing, and passing
   anything bigger to an admin (escalations). They never see system health. They cannot manage people, verification, policies or announcements. */
const MODERATOR_ALLOWED = [
  ['GET', /^\/(overview|issues|reports|support|listings|contact|escalations)(\/|$|\?)/],
  ['POST', /^\/escalations$/],
  ['POST', /^\/contact\/[^/]+$/],
  ['POST', /^\/ai$/],
  ['POST', /^\/reports\/[^/]+$/],
  ['POST', /^\/support\/[^/]+$/],
  ['POST', /^\/listings\/\d+$/],
];
function staffOnly(req, res, next) {
  const staff = req.user?.staff;
  if (staff === 'admin') return next();
  if (staff === 'moderator') {
    const path = req.path || '/';
    const ok = MODERATOR_ALLOWED.some(([m, re]) => m === req.method && re.test(path));
    // moderators may hide or restore a listing, never delete it
    if (ok && req.method === 'POST' && /^\/listings\//.test(path) && !['hide', 'restore'].includes(req.body?.action)) return res.status(403).json(errorBody(403, 'Only a full admin can delete listings.'));
    if (ok) return next();
    return res.status(403).json(errorBody(403, 'Only a full admin can do that.'));
  }
  return res.status(403).json(errorBody(403, 'You do not have permission to do that.'));
}

export function createApp() {
  const app = express();
  // Vercel terminates the public connection and forwards the original client IP.
  // Trust only that immediate proxy so rate limiting uses the visitor IP instead
  // of rejecting valid requests that include X-Forwarded-For.
  app.set('trust proxy', 1);
  const allowedOrigins = new Set(
    [env.YENEBET_WEB_ORIGIN, 'https://yenebet.vercel.app'].filter(Boolean).map((origin) => origin.replace(/\/$/, ''))
  );

  app.use(helmet());
  app.use(
    cors({
      origin(origin, callback) {
        // Mobile apps and server-to-server calls have no Origin header.
        if (!origin || env.NODE_ENV !== 'production' || allowedOrigins.has(origin)) {
          return callback(null, true);
        }
        return callback(Object.assign(new Error('Origin is not allowed by CORS.'), { corsRejected: true }));
      },
      credentials: true,
      exposedHeaders: ['ETag', 'Retry-After'],
      allowedHeaders: ['Authorization', 'Content-Type', 'If-Match', 'Accept-Language'],
    })
  );
  // Listing photos are sent as resized JPEG data URLs; every other route keeps
  // the small default limit. The raw body is kept for webhook signatures.
  const keepRaw = (req, res, buf) => { req.rawBody = buf; };
  app.use('/v1/owner/photos', express.json({ limit: '4mb', verify: keepRaw }));
  app.use('/v1/me/verification', express.json({ limit: '4.4mb', verify: keepRaw }));
  app.use('/v1/chat/threads', express.json({ limit: '4.4mb', verify: keepRaw }));
  app.use(express.json({ verify: keepRaw }));

  // Applies to every route below. 100 requests / 15 min per IP is a
  // starting point, not a tuned value — revisit once real traffic
  // patterns exist. Per your spec's security requirements, this exists
  // specifically to blunt brute-force and scraping attempts against the
  // API, not to shape normal usage.
  app.use(
    rateLimit({
      windowMs: 15 * 60 * 1000,
      limit: 100,
      standardHeaders: true,
      legacyHeaders: false,
      handler: (req, res) => res.status(429).json(errorBody(429)),
    })
  );

  app.get('/health', (req, res) => {
    // Expose only integration readiness, never credentials or provider details.
    res.json({
      status: 'ok',
      email: env.BREVO_API_KEY && env.BREVO_SENDER_EMAIL ? 'configured' : 'unavailable',
      ai: aiConfigured() ? 'configured' : 'unavailable',
      telegram: env.TELEGRAM_BOT_TOKEN && env.TELEGRAM_BOT_USERNAME ? 'configured' : 'unavailable',
    });
  });

  // Proves the auth middleware chain end-to-end: a valid Supabase JWT
  // gets back its own id + app role. Not a "feature" — remove or repurpose
  // once the first real protected route (Phase 2+) makes it redundant.
  app.get('/api/me', authenticate, (req, res) => {
    res.json({ user: req.user });
  });

  app.use('/api/properties', propertiesRouter);
  app.use('/api/contracts', contractsRouter);
  // admin console: signed in and role "admin" in profiles, nothing else
  // Approximate visitor position from Vercel's edge (city level). Used only when the
  // device cannot share its own location (desktop PCs, location services off).
  app.get('/v1/geo', (req, res) => {
    const lat = Number(req.get('x-vercel-ip-latitude')), lng = Number(req.get('x-vercel-ip-longitude'));
    res.set('Cache-Control', 'private, no-store');
    if (!Number.isFinite(lat) || !Number.isFinite(lng) || (!lat && !lng)) return res.json({ found: false });
    res.json({ found: true, lat, lng, city: decodeURIComponent(req.get('x-vercel-ip-city') || ''), country: req.get('x-vercel-ip-country') || '' });
  });
  app.use('/v1/admin', authenticate, staffOnly, adminRouter);
  app.use('/v1', yenebetRouter);

  app.use((req, res, next) => {
    next(new NotFoundError());
  });

  app.use(errorHandler);

  return app;
}
