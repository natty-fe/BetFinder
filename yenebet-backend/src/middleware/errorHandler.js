import { recordIncident } from '../services/incidents.js';

/**
 * Must be registered last, after all routes (Express identifies error
 * middleware by its 4-argument signature). Every handler in this app
 * calls `next(err)` on failure rather than building its own res.status
 * response — that's what keeps this the single place that decides how
 * much error detail a client is allowed to see.
 */
// eslint-disable-next-line no-unused-vars
export function errorHandler(err, req, res, next) {
  if (err.isOperational) {
    return res.status(err.statusCode).json({ error: err.message, message: err.message });
  }

  // Unexpected error — a bug, not a client mistake. Log full detail
  // server-side, but never leak stack traces or internal messages to
  // the client; that's an information-disclosure risk.
  console.error(err);
  // tell the admins (grouped, so a repeating problem is counted rather than sent again and again)
  const where = `${req.method} ${(req.baseUrl || '') + (req.route?.path || req.path || '')}`.replace(/\/\d+/g, '/:id');
  recordIncident({ area: 'server', message: `${where}: ${err.code ? `[${err.code}] ` : ''}${err.message || 'error'}`, userId: req.user?.id || null }).catch(() => {});
  const message = 'Something went wrong. Please try again.';
  res.status(500).json({ error: message, message });
}
