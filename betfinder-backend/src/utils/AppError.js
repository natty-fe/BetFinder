/**
 * An error we expect and want to show the client a clean message for
 * (validation failure, not found, forbidden) — as opposed to a bug,
 * which should log a stack trace and return a generic 500. The error
 * handler middleware (see middleware/errorHandler.js) uses
 * `isOperational` to tell the two apart.
 */
export class AppError extends Error {
  constructor(message, statusCode) {
    super(message);
    this.statusCode = statusCode;
    this.isOperational = true;
    Error.captureStackTrace(this, this.constructor);
  }
}

export class NotFoundError extends AppError {
  constructor(message = 'Resource not found.') {
    super(message, 404);
  }
}

export class ForbiddenError extends AppError {
  constructor(message = 'You do not have permission to do that.') {
    super(message, 403);
  }
}

export class UnauthorizedError extends AppError {
  constructor(message = 'Authentication required.') {
    super(message, 401);
  }
}

export class ValidationError extends AppError {
  constructor(message = 'Invalid request.') {
    super(message, 400);
  }
}
