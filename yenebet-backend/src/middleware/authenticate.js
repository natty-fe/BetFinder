import { supabaseAdmin } from '../config/supabaseAdmin.js';
import { Buffer } from 'node:buffer';
import { createHash } from 'node:crypto';

import { UnauthorizedError } from '../utils/AppError.js';

// Asking Supabase "who is this token?" is a network round trip on every
// request. A verified token is remembered for 30 seconds (never past its expiry).
const seen = new Map();
async function verifiedUser(token) {
  const key = createHash('sha256').update(token).digest('hex');
  const hit = seen.get(key);
  if (hit && hit.until > Date.now()) return hit.user;
  const { data, error } = await supabaseAdmin.auth.getUser(token);
  if (error || !data.user) { seen.delete(key); return null; }
  let exp = Date.now() + 30000;
  try { const claims = JSON.parse(Buffer.from(token.split('.')[1], 'base64url').toString()); if (claims.exp) exp = Math.min(exp, claims.exp * 1000); } catch { /* opaque token */ }
  seen.set(key, { user: data.user, until: exp });
  if (seen.size > 5000) for (const [k, v] of seen) if (v.until <= Date.now()) seen.delete(k);
  return data.user;
}

/**
 * Verifies the Supabase-issued JWT sent as `Authorization: Bearer <token>`
 * and attaches `req.user = { id, role }`. Supabase verifies the token
 * directly so this remains correct for both legacy HS256 and newer signing
 * key configurations without duplicating Auth's verification rules here.
 */
export async function authenticate(req, res, next) {
  try {
    const header = req.headers.authorization ?? '';
    const [scheme, token] = header.split(' ');

    if (scheme !== 'Bearer' || !token) {
      throw new UnauthorizedError('Please sign in to continue.');
    }

    const authUser = await verifiedUser(token);
    if (!authUser) {
      throw new UnauthorizedError('Your session has ended. Please sign in again.');
    }
    const authData = { user: authUser };

    const { data: profile, error } = await supabaseAdmin
      .from('profiles')
      .select('role, active_role')
      .eq('id', authData.user.id)
      .maybeSingle();

    if (error) {
      throw error;
    }
    if (!profile) {
      throw new UnauthorizedError('We could not find your account. Please sign in again.');
    }

    req.user = {
      id: authData.user.id,
      role: profile.role,
      activeRole: profile.active_role ?? (profile.role === 'owner' ? 'seller' : 'renter'),
      // moderators are a limited staff role, set with: npm run make-admin -- email --moderator
      staff: profile.role === 'admin' ? 'admin' : (authData.user.app_metadata?.yb_staff === 'moderator' ? 'moderator' : null),
    };
    next();
  } catch (err) {
    next(err);
  }
}
