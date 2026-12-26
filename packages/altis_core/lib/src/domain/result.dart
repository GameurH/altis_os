import 'package:meta/meta.dart';

/// Typed failure hierarchy shared across ALTIS modules.
@immutable
sealed class AltisFailure {
  const AltisFailure(this.message, {this.code});

  final String message;
  final String? code;
}

final class ValidationFailure extends AltisFailure {
  const ValidationFailure(super.message, {super.code});
}

final class AuthorizationFailure extends AltisFailure {
  const AuthorizationFailure(super.message, {super.code});
}

final class ConflictFailure extends AltisFailure {
  const ConflictFailure(super.message, {super.code});
}

final class SyncFailure extends AltisFailure {
  const SyncFailure(super.message, {super.code, this.isRetryable = true});
  final bool isRetryable;
}

/// Discriminated result type avoiding unchecked exception control flow.
@immutable
sealed class Result<T> {
  const Result();

  R fold<R>({
    required R Function(T value) onOk,
    required R Function(AltisFailure failure) onErr,
  }) => switch (this) {
    Ok<T>(:final value) => onOk(value),
    Err<T>(:final failure) => onErr(failure),
  };
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final AltisFailure failure;
}
