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
  constructor(message = 'We could not find what you were looking for.') {
    super(message, 404);
  }
}

export class ForbiddenError extends AppError {
  constructor(message = 'You do not have permission to do that.') {
    super(message, 403);
  }
}

export class UnauthorizedError extends AppError {
  constructor(message = 'Please sign in to continue.') {
    super(message, 401);
  }
}

export class ValidationError extends AppError {
  constructor(message = 'Some details are not valid. Please check them and try again.') {
    super(message, 400);
  }
}
