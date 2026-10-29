import 'dotenv/config';
import { z } from 'zod';

// Same fail-fast principle as the Flutter side's Env.assertConfigured():
// validate everything the app needs at boot, not the first time some
// deeply-nested code path happens to touch a missing variable. If this
// throws, it throws once, at startup, with a message that says exactly
// what's missing — not a cryptic Supabase SDK error five requests in.
const envSchema = z.object({
  NODE_ENV: z.enum(['development', 'production', 'test']).default('development'),
  PORT: z.coerce.number().default(4000),

  SUPABASE_URL: z.string().url(),
  SUPABASE_ANON_KEY: z.string().min(1).optional(),

  // The service_role key bypasses Row Level Security entirely. It must
  // exist ONLY here, in this backend's environment — never in the
  // Flutter app, never in a client-visible bundle, never logged. Every
  // handler that uses the Supabase client built from this key is
  // implicitly a "trusted server-side operation" and should be reviewed
  // with that in mind.
  SUPABASE_SERVICE_ROLE_KEY: z.string().min(1),

  // Used to verify the JWT a client sends in the Authorization header
  // actually came from our Supabase project, before we trust anything
  // in it (see middleware/authenticate.js).
  SUPABASE_JWT_SECRET: z.string().min(1),

  // Optional integrations. They remain server-only and are intentionally
  // unavailable to browser code.
  GEMINI_API_KEY: z.string().min(1).optional(),
  // gemini-2.5-flash is closed to new accounts; 3.5-flash answers in about 3 seconds
  GEMINI_MODEL: z.string().min(1).default('gemini-3.5-flash'),
  // The assistant falls back to the next provider when one is rate limited or down.
  GROQ_API_KEY: z.string().min(1).optional(),
  GROQ_MODEL: z.string().min(1).default('openai/gpt-oss-120b'),
  OPENROUTER_API_KEY: z.string().min(1).optional(),
  OPENROUTER_MODEL: z.string().min(1).default('openrouter/free'),
  AI_PROVIDER_ORDER: z.string().default('gemini,groq,openrouter'),
  YENEBET_DEV_VERIFICATION_CODE: z.string().regex(/^\d{6}$/).optional(),
  BREVO_API_KEY: z.string().min(1).optional(),
  BREVO_SENDER_EMAIL: z.string().email().optional(),
  BREVO_SENDER_NAME: z.string().min(1).default('የኔ ቤት'),
  YENEBET_WEB_ORIGIN: z.string().url().optional(),
  TELEGRAM_BOT_TOKEN: z.string().min(1).optional(),
  TELEGRAM_BOT_USERNAME: z.string().regex(/^[A-Za-z0-9_]{5,32}$/).optional(),
  TELEGRAM_GROUP_CHAT_ID: z.string().min(1).default('@yeneebet'),
  TELEGRAM_WEBHOOK_SECRET: z.string().min(16).optional(),
  TELEGRAM_WEBHOOK_URL: z.string().url().optional(),
  GOOGLE_OAUTH_ENABLED: z.enum(['true', 'false']).default('false').transform((value) => value === 'true'),
  // Public URL of this API (e.g. https://yenebet-api.vercel.app). Payment
  // providers call back to it, so rent payments need it.
  YENEBET_API_ORIGIN: z.string().url().optional(),
  // Chapa (https://developer.chapa.co). Test keys start with CHASECK_TEST-.
  CHAPA_SECRET_KEY: z.string().min(1).optional(),
  // The "Secret hash" set in the Chapa dashboard webhook settings.
  CHAPA_WEBHOOK_SECRET: z.string().min(1).optional(),
  // Vercel Cron sends "Authorization: Bearer <CRON_SECRET>".
  CRON_SECRET: z.string().min(16).optional(),
});

// Accept the other names AI keys are commonly saved under.
const ALIASES = { GEMINI_API_KEY: ['GOOGLE_API_KEY', 'GEMINI_KEY', 'GOOGLE_GEMINI_API_KEY'], GROQ_API_KEY: ['GROQ_KEY'], OPENROUTER_API_KEY: ['OPENROUTER_KEY', 'OPEN_ROUTER_API_KEY'] };
const source = { ...process.env };
for (const [name, others] of Object.entries(ALIASES)) {
  if (!source[name]) { const found = others.find((other) => source[other]); if (found) source[name] = source[found]; }
}
// Values pasted into a dashboard often carry a trailing space or line break,
// which breaks HTTP headers built from them. An empty value means "not set".
for (const key of Object.keys(source)) {
  if (typeof source[key] === 'string') source[key] = source[key].trim();
  if (source[key] === '') delete source[key];
}

const parsed = envSchema.safeParse(source);

if (!parsed.success) {
  console.error('Invalid environment configuration:');
  console.error(parsed.error.flatten().fieldErrors);
  throw new Error('Fix the environment variables above before starting the server.');
}

export const env = parsed.data;
