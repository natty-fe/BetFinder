import { supabaseAdmin } from '../config/supabaseAdmin.js';
import { UnauthorizedError } from '../utils/AppError.js';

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
      throw new UnauthorizedError('Missing or malformed Authorization header.');
    }

    const { data: authData, error: authError } = await supabaseAdmin.auth.getUser(token);
    if (authError || !authData.user) {
      throw new UnauthorizedError('Invalid or expired token.');
    }

    const { data: profile, error } = await supabaseAdmin
      .from('profiles')
      .select('role, active_role')
      .eq('id', authData.user.id)
      .maybeSingle();

    if (error) {
      throw error;
    }
    if (!profile) {
      throw new UnauthorizedError('No profile found for this user.');
    }

    req.user = {
      id: authData.user.id,
      role: profile.role,
      activeRole: profile.active_role ?? (profile.role === 'owner' ? 'seller' : 'renter'),
    };
    next();
  } catch (err) {
    next(err);
  }
}
