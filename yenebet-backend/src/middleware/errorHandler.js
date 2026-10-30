import { z } from 'zod';

import { recordIncident } from '../services/incidents.js';

/*
 * Must be registered last, after all routes (Express identifies error middleware by
 * its 4 argument signature). This is the single place that decides how much a client
 * may learn when something fails: a short, professional message, the HTTP status and a
 * stable code. Never a stack trace, a database or provider message, a route, a file
 * name, a setting or a key. Full detail stays in the server log.
 */
export const STATUS_MESSAGES = {
  400: ['bad_request', 'The request could not be understood. Please check the details and try again.'],
  401: ['unauthorized', 'Please sign in to continue.'],
  403: ['forbidden', 'You do not have permission to do that.'],
  404: ['not_found', 'We could not find what you were looking for.'],
  405: ['method_not_allowed', 'That action is not available here.'],
  409: ['conflict', 'This was changed in the meantime. Refresh and try again.'],
  412: ['precondition_failed', 'This was changed on another device. Refresh and try again.'],
  413: ['too_large', 'That is too large to send. Please use a smaller file.'],
  415: ['unsupported_type', 'That type of content is not supported.'],
  422: ['unprocessable', 'Some details are not valid. Please check them and try again.'],
  429: ['rate_limited', 'Too many requests. Please wait a moment and try again.'],
  500: ['server_error', 'Something went wrong on our side. Please try again in a moment.'],
  502: ['bad_gateway', 'A service we rely on did not answer. Please try again in a moment.'],
  503: ['unavailable', 'This service is busy right now. Please try again shortly.'],
  504: ['timeout', 'This took too long. Please try again.'],
};
export function errorBody(status, message, code) {
  const [stdCode, stdMessage] = STATUS_MESSAGES[status] || STATUS_MESSAGES[status >= 500 ? 500 : 400];
  const text = message || stdMessage;
  return { error: text, message: text, code: code || stdCode, status };
}

// eslint-disable-next-line no-unused-vars
export function errorHandler(err, req, res, next) {
  if (res.headersSent) return next(err);
  // our own expected errors (not found, forbidden, validation): their messages are written for people
  if (err.isOperational) return res.status(err.statusCode).json(errorBody(err.statusCode, err.message, err.code));
  // body parser and framework errors: a broken or oversized request, not a bug in Yenebet
  if (err.type === 'entity.too.large') return res.status(413).json(errorBody(413));
  if (err.type === 'entity.parse.failed') return res.status(400).json(errorBody(400, 'The request could not be read. Please try again.'));
  if (err.type === 'encoding.unsupported' || err.type === 'charset.unsupported') return res.status(415).json(errorBody(415));
  if (err.corsRejected) return res.status(403).json(errorBody(403));
  const status = Number(err.status || err.statusCode);
  if (status >= 400 && status < 500 && err.expose) return res.status(status).json(errorBody(status));

  // Unexpected error: a bug, not a client mistake. Log full detail server side only.
  console.error(err);
  // tell the admins (grouped, so a repeating problem is counted rather than sent again and again)
  const where = `${req.method} ${(req.baseUrl || '') + (req.route?.path || req.path || '')}`.replace(/\/\d+/g, '/:id');
  recordIncident({ area: 'server', message: `${where}: ${err.code ? `[${err.code}] ` : ''}${err.message || 'error'}`, userId: req.user?.id || null }).catch(() => {});
  res.status(500).json(errorBody(500));
}

/** True only for errors Yenebet itself created with a message meant for people (new Error(text) plus a 4xx status). */
export function safeClientError(error) {
  return Boolean(error && error.status >= 400 && error.status < 500 && error.name === 'Error' && !error.code?.toString().match(/^(PGRST|\d{5}$)/));
}

/** Validation: keep the messages Yenebet wrote for a field; replace the library's built in wording with one plain sentence. */
export function validationMessage(zodError) {
  const own = zodError.issues.filter((i) => i.code === 'custom' || i.message !== z.defaultErrorMap(i, { defaultError: i.message, data: undefined }).message).map((i) => i.message);
  return own.length ? [...new Set(own)].join(' ') : 'Some details are missing or not valid. Please check them and try again.';
}
