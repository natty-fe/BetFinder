import jwt from 'jsonwebtoken';
import { env } from '../config/env.js';
import { supabaseAdmin } from '../config/supabaseAdmin.js';
import { UnauthorizedError } from '../utils/AppError.js';

/**
 * Verifies the Supabase-issued JWT sent as `Authorization: Bearer <token>`
 * and attaches `req.user = { id, role }`.
 *
 * Verified locally with SUPABASE_JWT_SECRET (HS256) rather than calling
 * Supabase's API to check the token — this is the standard approach for
 * a custom backend sitting alongside Supabase: it's a single signature
 * check with no network round-trip, so it doesn't add latency to every
 * protected request. The trade-off is that a token revoked mid-lifetime
 * (e.g. user explicitly signed out elsewhere) stays valid here until it
 * expires naturally — acceptable for BetFinder's access-token lifetime,
 * worth revisiting if a "revoke immediately" requirement ever appears
 * (e.g. for the admin "ban user" action).
 *
 * The JWT's own `role` claim is Postgres's role ("authenticated"), not
 * ours — our customer/owner/admin role lives in `profiles`, so this
 * still costs one DB read per request. Fine for MVP traffic; if this
 * ever shows up in profiling, the standard fix is a short-TTL in-memory
 * cache keyed by user id, not a bigger architectural change.
 */
export async function authenticate(req, res, next) {
  try {
    const header = req.headers.authorization ?? '';
    const [scheme, token] = header.split(' ');

    if (scheme !== 'Bearer' || !token) {
      throw new UnauthorizedError('Missing or malformed Authorization header.');
    }

    let decoded;
    try {
      decoded = jwt.verify(token, env.SUPABASE_JWT_SECRET, { algorithms: ['HS256'] });
    } catch {
      throw new UnauthorizedError('Invalid or expired token.');
    }

    const { data: profile, error } = await supabaseAdmin
      .from('profiles')
      .select('role')
      .eq('id', decoded.sub)
      .single();

    if (error || !profile) {
      throw new UnauthorizedError('No profile found for this user.');
    }

    req.user = { id: decoded.sub, role: profile.role };
    next();
  } catch (err) {
    next(err);
  }
}
