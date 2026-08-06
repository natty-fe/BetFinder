import { ForbiddenError } from '../utils/AppError.js';

/**
 * Usage: `router.post('/verify-owner', authenticate, requireRole('admin'), handler)`.
 * Must run after `authenticate` — it reads `req.user`, which only that
 * middleware sets. A factory rather than a single middleware so routes
 * can express "any of these roles" without a bespoke check each time:
 * `requireRole('owner', 'admin')`.
 */
export function requireRole(...allowedRoles) {
  return (req, res, next) => {
    if (!req.user || !allowedRoles.includes(req.user.role)) {
      return next(new ForbiddenError());
    }
    next();
  };
}
