import 'dart:convert';

import 'package:altis_core/altis_core.dart';

import '../altis_auth.dart';

/// Resolves active Supabase Auth tokens and hydrates `ClubSessionContext`.
abstract interface class AuthSessionRepository {
  AuthTokens? currentSession();

  Future<Result<AuthTokens>> signInWithPassword({
    required String email,
    required String password,
  });

  Future<Result<ClubSessionContext>> hydrateClubContext({
    required AuthTokens session,
    String? preferredClubId,
  });

  Future<void> signOut();
}

/// Client gateway for the `invite-member` and `accept-invite` Edge Functions.
abstract interface class ClubInviteGateway {
  Future<Result<CreatedClubInvite>> createInvite({
    required String accessToken,
    required String clubId,
    required String email,
    required ClubRole role,
    String? groupId,
    int expiresInHours = 72,
  });

  Future<Result<AcceptedClubInvite>> acceptInvite({
    required String accessToken,
    required String inviteToken,
  });
}

/// Pure-Dart Supabase REST repository backed by [SupabaseHttpTransport].
final class SupabaseAuthRepository implements AuthSessionRepository {
  SupabaseAuthRepository({
    required this.config,
    SupabaseHttpTransport? transport,
    AuthTokens? initialSession,
  }) : _transport = transport ?? DartIoSupabaseHttpTransport(),
       _session = initialSession;

  final SupabaseEnvConfig config;
  final SupabaseHttpTransport _transport;
  AuthTokens? _session;

  void setSession(AuthTokens? session) {
    _session = session;
  }

  @override
  AuthTokens? currentSession() => _session;

  @override
  Future<void> signOut() async {
    _session = null;
  }

  @override
  Future<Result<AuthTokens>> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      return const Err(
        ValidationFailure(
          'Email and password are required.',
          code: 'INVALID_CREDENTIALS',
        ),
      );
    }

    final uri = Uri.parse('${config.authUri}/token?grant_type=password');
    final HttpResponseData response;
    try {
      response = await _transport.send(
        method: 'POST',
        uri: uri,
        headers: <String, String>{
          'apikey': config.publishableKey,
          'content-type': 'application/json',
          'accept': 'application/json',
        },
        body: jsonEncode(<String, Object?>{
          'email': trimmedEmail,
          'password': password,
        }),
      );
    } on Object catch (e) {
      return Err(
        SyncFailure(
          'Unable to reach authentication service: $e',
          code: 'NETWORK_ERROR',
          isRetryable: true,
        ),
      );
    }

    if (response.statusCode == 200) {
      try {
        final decoded = _decodeObject(response.body);
        final accessToken = decoded['access_token'];
        if (accessToken is! String || accessToken.isEmpty) {
          throw const FormatException(
            'Missing or invalid String field "access_token"',
          );
        }
        final userObj = decoded['user'];
        if (userObj is! Map) {
          throw const FormatException('Missing or invalid Map field "user"');
        }
        final userId = userObj['id'];
        if (userId is! String || userId.isEmpty) {
          throw const FormatException(
            'Missing or invalid String field "user.id"',
          );
        }
        final rawEmail = userObj['email'];
        final userEmail = rawEmail is String && rawEmail.isNotEmpty
            ? rawEmail
            : trimmedEmail;

        DateTime? expiresAt;
        final expiresAtRaw = decoded['expires_at'];
        final expiresInRaw = decoded['expires_in'];
        if (expiresAtRaw is num) {
          expiresAt = DateTime.fromMillisecondsSinceEpoch(
            (expiresAtRaw * 1000).round(),
            isUtc: true,
          );
        } else if (expiresInRaw is num) {
          expiresAt = DateTime.now().toUtc().add(
            Duration(seconds: expiresInRaw.round()),
          );
        }

        final tokens = AuthTokens(
          accessToken: accessToken,
          userId: userId,
          email: userEmail,
          expiresAt: expiresAt,
        );
        _session = tokens;
        return Ok(tokens);
      } on FormatException catch (e) {
        return Err(ValidationFailure(e.message, code: 'INVALID_AUTH_RESPONSE'));
      }
    }

    if (response.statusCode == 400 ||
        response.statusCode == 401 ||
        response.statusCode == 403) {
      return Err(
        AuthorizationFailure(
          _extractErrorMessage(response.body) ?? 'Invalid email or password.',
          code: 'INVALID_CREDENTIALS',
        ),
      );
    }

    return Err(
      SyncFailure(
        _extractErrorMessage(response.body) ??
            'Sign-in failed (${response.statusCode}).',
        code: 'HTTP_${response.statusCode}',
        isRetryable: response.statusCode >= 500 || response.statusCode == 429,
      ),
    );
  }

  @override
  Future<Result<ClubSessionContext>> hydrateClubContext({
    required AuthTokens session,
    String? preferredClubId,
  }) async {
    final headers = <String, String>{
      'apikey': config.publishableKey,
      'authorization': 'Bearer ${session.accessToken}',
      'accept': 'application/json',
    };

    final encodedUserId = Uri.encodeQueryComponent(session.userId);
    final clubUri = Uri.parse(
      '${config.restUri}/club_memberships'
      '?select=club_id,user_id,role,status'
      '&user_id=eq.$encodedUserId'
      '&status=eq.active',
    );
    final groupUri = Uri.parse(
      '${config.restUri}/group_memberships'
      '?select=club_id,group_id,user_id,group_role,assigned_tier'
      '&user_id=eq.$encodedUserId',
    );

    final clubResponse = await _transport.send(
      method: 'GET',
      uri: clubUri,
      headers: headers,
    );
    final clubRows = _parseRowList(clubResponse);
    if (clubRows case Err<List<Map<String, Object?>>>(:final failure)) {
      return Err(failure);
    }

    final groupResponse = await _transport.send(
      method: 'GET',
      uri: groupUri,
      headers: headers,
    );
    final groupRows = _parseRowList(groupResponse);
    if (groupRows case Err<List<Map<String, Object?>>>(:final failure)) {
      return Err(failure);
    }

    final clubList = (clubRows as Ok<List<Map<String, Object?>>>).value;
    final groupList = (groupRows as Ok<List<Map<String, Object?>>>).value;

    final hydrated = ClubSessionContext.fromMembershipRows(
      userId: session.userId,
      clubMembershipRows: clubList,
      groupMembershipRows: groupList,
      preferredClubId: preferredClubId,
    );
    if (hydrated is Ok<ClubSessionContext>) {
      _session = session;
    }
    return hydrated;
  }

  Result<List<Map<String, Object?>>> _parseRowList(HttpResponseData response) {
    if (response.statusCode == 401 || response.statusCode == 403) {
      return Err(
        AuthorizationFailure(
          _extractErrorMessage(response.body) ?? 'Unauthorized request.',
          code: 'HTTP_${response.statusCode}',
        ),
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      return Err(
        SyncFailure(
          _extractErrorMessage(response.body) ??
              'Membership lookup failed (${response.statusCode}).',
          code: 'HTTP_${response.statusCode}',
          isRetryable: response.statusCode >= 500 || response.statusCode == 429,
        ),
      );
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        return const Err(
          ValidationFailure(
            'Expected JSON array from PostgREST.',
            code: 'INVALID_RESPONSE',
          ),
        );
      }
      final rows = <Map<String, Object?>>[];
      for (final item in decoded) {
        if (item is! Map) {
          return const Err(
            ValidationFailure(
              'Expected JSON object element in PostgREST array.',
              code: 'INVALID_RESPONSE',
            ),
          );
        }
        rows.add(item.map((key, value) => MapEntry(key.toString(), value)));
      }
      return Ok(rows);
    } on FormatException catch (e) {
      return Err(ValidationFailure(e.message, code: 'INVALID_JSON'));
    }
  }
}

/// Edge Function HTTP adapter for `invite-member` and `accept-invite`.
final class SupabaseClubInviteGateway implements ClubInviteGateway {
  SupabaseClubInviteGateway({
    required this.config,
    SupabaseHttpTransport? transport,
  }) : _transport = transport ?? DartIoSupabaseHttpTransport();

  final SupabaseEnvConfig config;
  final SupabaseHttpTransport _transport;

  @override
  Future<Result<CreatedClubInvite>> createInvite({
    required String accessToken,
    required String clubId,
    required String email,
    required ClubRole role,
    String? groupId,
    int expiresInHours = 72,
  }) async {
    final payload = <String, Object?>{
      'club_id': clubId,
      'email': email,
      'role': role.wireValue,
      if (groupId != null) 'group_id': groupId,
      'expires_in_hours': expiresInHours,
    };

    final response = await _transport.send(
      method: 'POST',
      uri: config.functionUri('invite-member'),
      headers: _headers(accessToken),
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      try {
        final decoded = _decodeObject(response.body);
        return Ok(CreatedClubInvite.fromJson(decoded));
      } on FormatException catch (e) {
        return Err(ValidationFailure(e.message, code: 'INVALID_INVITE'));
      }
    }
    return Err(_mapError(response));
  }

  @override
  Future<Result<AcceptedClubInvite>> acceptInvite({
    required String accessToken,
    required String inviteToken,
  }) async {
    final response = await _transport.send(
      method: 'POST',
      uri: config.functionUri('accept-invite'),
      headers: _headers(accessToken),
      body: jsonEncode(<String, Object?>{'invite_token': inviteToken}),
    );

    if (response.statusCode == 200) {
      try {
        final decoded = _decodeObject(response.body);
        return Ok(AcceptedClubInvite.fromJson(decoded));
      } on FormatException catch (e) {
        return Err(ValidationFailure(e.message, code: 'INVALID_INVITE'));
      }
    }
    return Err(_mapError(response));
  }

  Map<String, String> _headers(String accessToken) => <String, String>{
    'apikey': config.publishableKey,
    'authorization': 'Bearer $accessToken',
    'content-type': 'application/json',
    'accept': 'application/json',
  };

  AltisFailure _mapError(HttpResponseData response) {
    final message =
        _extractErrorMessage(response.body) ??
        'Request failed (${response.statusCode}).';
    final errorCode = _extractErrorCode(response.body);
    return switch (response.statusCode) {
      401 || 403 => AuthorizationFailure(
        message,
        code: errorCode ?? 'HTTP_${response.statusCode}',
      ),
      409 => ConflictFailure(message, code: errorCode ?? 'INVITE_ALREADY_USED'),
      410 => ConflictFailure(message, code: errorCode ?? 'INVITE_EXPIRED'),
      400 || 404 => ValidationFailure(
        message,
        code: errorCode ?? 'HTTP_${response.statusCode}',
      ),
      _ => SyncFailure(
        message,
        code: errorCode ?? 'HTTP_${response.statusCode}',
        isRetryable: response.statusCode >= 500 || response.statusCode == 429,
      ),
    };
  }
}

Map<String, Object?> _decodeObject(String body) {
  final decoded = jsonDecode(body);
  if (decoded is! Map) {
    throw const FormatException('Expected JSON object response.');
  }
  return decoded.map((key, value) => MapEntry(key.toString(), value));
}

String? _extractErrorMessage(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map) {
      final description = decoded['error_description'];
      if (description is String && description.isNotEmpty) return description;
      final msg = decoded['msg'];
      if (msg is String && msg.isNotEmpty) return msg;
      final error = decoded['error'];
      if (error is String && error.isNotEmpty) return error;
      final message = decoded['message'];
      if (message is String && message.isNotEmpty) return message;
    }
  } on FormatException {
    return null;
  }
  return null;
}

String? _extractErrorCode(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map) {
      final code = decoded['code'];
      if (code is String && code.isNotEmpty) return code;
    }
  } on FormatException {
    return null;
  }
  return null;
}
