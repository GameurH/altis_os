import 'dart:async';

import 'package:altis_core/altis_core.dart';

import '../altis_auth.dart';

/// Sealed lifecycle state for authenticated club session hydration.
sealed class AuthSessionState {
  const AuthSessionState();
}

final class AuthUnauthenticated extends AuthSessionState {
  const AuthUnauthenticated();
}

final class AuthHydrating extends AuthSessionState {
  const AuthHydrating();
}

final class AuthAuthenticated extends AuthSessionState {
  const AuthAuthenticated({required this.session, required this.context});

  final AuthTokens session;
  final ClubSessionContext context;
}

final class AuthFailureState extends AuthSessionState {
  const AuthFailureState(this.failure);

  final AltisFailure failure;
}

/// Coordinates auth session hydration and invite acceptance without Flutter dependencies.
final class AuthSessionController {
  AuthSessionController({
    required this.repository,
    required this.inviteGateway,
  });

  final AuthSessionRepository repository;
  final ClubInviteGateway inviteGateway;
  final StreamController<AuthSessionState> _controller =
      StreamController<AuthSessionState>.broadcast();

  AuthSessionState _currentState = const AuthUnauthenticated();

  AuthSessionState get currentState => _currentState;
  Stream<AuthSessionState> get states => _controller.stream;

  Future<Result<ClubSessionContext>> signInWithPassword({
    required String email,
    required String password,
    String? preferredClubId,
  }) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      const failure = ValidationFailure(
        'Email and password are required.',
        code: 'INVALID_CREDENTIALS',
      );
      return const Err(failure);
    }

    _emit(const AuthHydrating());
    final authResult = await repository.signInWithPassword(
      email: trimmedEmail,
      password: password,
    );
    if (authResult case Err<AuthTokens>(:final failure)) {
      _emit(AuthFailureState(failure));
      return Err(failure);
    }

    final session = (authResult as Ok<AuthTokens>).value;
    final hydrated = await repository.hydrateClubContext(
      session: session,
      preferredClubId: preferredClubId,
    );
    if (hydrated case Ok<ClubSessionContext>(:final value)) {
      _emit(AuthAuthenticated(session: session, context: value));
      return Ok(value);
    }

    final failure = (hydrated as Err<ClubSessionContext>).failure;
    await repository.signOut();
    _emit(AuthFailureState(failure));
    return Err(failure);
  }

  Future<Result<ClubSessionContext?>> hydrate({String? preferredClubId}) async {
    final session = repository.currentSession();
    if (session == null) {
      _emit(const AuthUnauthenticated());
      return const Ok(null);
    }

    _emit(const AuthHydrating());
    final result = await repository.hydrateClubContext(
      session: session,
      preferredClubId: preferredClubId,
    );
    return switch (result) {
      Ok<ClubSessionContext>(:final value) => () {
        _emit(AuthAuthenticated(session: session, context: value));
        return Ok<ClubSessionContext?>(value);
      }(),
      Err<ClubSessionContext>(:final failure) => () {
        _emit(AuthFailureState(failure));
        return Err<ClubSessionContext?>(failure);
      }(),
    };
  }

  Future<Result<AcceptedClubInvite>> acceptInviteAndHydrate({
    required String inviteToken,
  }) async {
    final session = repository.currentSession();
    if (session == null) {
      const failure = AuthorizationFailure(
        'Sign in before accepting a club invite.',
        code: 'UNAUTHENTICATED',
      );
      return const Err(failure);
    }

    final accepted = await inviteGateway.acceptInvite(
      accessToken: session.accessToken,
      inviteToken: inviteToken,
    );
    if (accepted case Err<AcceptedClubInvite>(:final failure)) {
      return Err(failure);
    }

    final value = (accepted as Ok<AcceptedClubInvite>).value;
    await hydrate(preferredClubId: value.clubId);
    return Ok(value);
  }

  Future<void> signOut() async {
    await repository.signOut();
    _emit(const AuthUnauthenticated());
  }

  Future<void> dispose() => _controller.close();

  void _emit(AuthSessionState next) {
    _currentState = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }
}
