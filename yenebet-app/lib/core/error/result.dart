import 'failure.dart';

/// A minimal success-or-failure wrapper for repository/use-case return
/// types, so callers are forced to handle both cases at compile time.
///
/// Many Flutter Clean Architecture guides pull in the `dartz` package for
/// its `Either<Failure, T>` type. That works, but dartz is a general
/// functional-programming library — we'd only ever use one type out of it,
/// and its API (fold, map, flatMap) has a learning curve for a mid-level
/// dev joining the project. This hand-rolled `Result` gives the same
/// compile-time safety with a plain, self-explanatory API and no
/// dependency. Recommended for this project; swap to dartz later only if
/// you find yourself wanting monadic chaining across many calls.
sealed class Result<T> {
  const Result();

  R when<R>({
    required R Function(T data) success,
    required R Function(Failure failure) failure,
  }) {
    final self = this;
    if (self is Success<T>) return success(self.data);
    if (self is Error<T>) return failure(self.failure);
    throw StateError('Unreachable');
  }
}

class Success<T> extends Result<T> {
  final T data;
  const Success(this.data);
}

class Error<T> extends Result<T> {
  final Failure failure;
  const Error(this.failure);
}
