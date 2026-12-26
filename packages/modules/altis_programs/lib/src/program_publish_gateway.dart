import 'dart:convert';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';
import 'package:meta/meta.dart';

import 'program_models.dart';

/// Server response returned by the `publish-program-week` Edge Function.
@immutable
final class PublishWeekResult {
  const PublishWeekResult({
    required this.programId,
    required this.programWeekId,
    required this.clubId,
    required this.status,
    required this.version,
    required this.requiresNonMedicalAck,
    required this.publishedTemplateCount,
    required this.assignedGroupIds,
    required this.publishedAt,
  });

  final String programId;
  final String programWeekId;
  final String clubId;
  final ProgramStatus status;
  final int version;
  final bool requiresNonMedicalAck;
  final int publishedTemplateCount;
  final List<String> assignedGroupIds;
  final DateTime publishedAt;

  static PublishWeekResult fromJson(Map<String, Object?> json) {
    final rawGroups = json['assigned_group_ids'];
    if (rawGroups is! List) {
      throw const FormatException(
        'Missing or invalid list key "assigned_group_ids"',
      );
    }
    final groupIds = <String>[];
    for (final entry in rawGroups) {
      if (entry is! String || entry.trim().isEmpty) {
        throw const FormatException(
          'assigned_group_ids entries must be non-empty strings',
        );
      }
      groupIds.add(entry);
    }

    final rawAck = json['requires_non_medical_ack'];
    if (rawAck is! bool) {
      throw const FormatException(
        'Missing or invalid bool key "requires_non_medical_ack"',
      );
    }

    return PublishWeekResult(
      programId: _reqStr(json, 'program_id'),
      programWeekId: _reqStr(json, 'program_week_id'),
      clubId: _reqStr(json, 'club_id'),
      status: ProgramStatus.fromWire(_reqStr(json, 'status')),
      version: _reqInt(json, 'version', min: 1),
      requiresNonMedicalAck: rawAck,
      publishedTemplateCount: _reqInt(json, 'published_template_count', min: 1),
      assignedGroupIds: List<String>.unmodifiable(groupIds),
      publishedAt: DateTime.parse(_reqStr(json, 'published_at')).toUtc(),
    );
  }
}

/// Client gateway for the atomic `publish-program-week` Edge Function.
abstract interface class ProgramPublishGateway {
  Future<Result<PublishWeekResult>> publishProgramWeek({
    required String accessToken,
    required String clubId,
    required String programId,
    required String programWeekId,
    required int expectedVersion,
    required List<String> groupIds,
    required String startsOn,
    String? endsOn,
    int activeWeekOffset = 0,
    bool acknowledgeNonMedical = false,
  });
}

/// Pure-Dart HTTP adapter calling `POST /functions/v1/publish-program-week`.
final class SupabaseProgramPublishGateway implements ProgramPublishGateway {
  SupabaseProgramPublishGateway({
    required this.config,
    SupabaseHttpTransport? transport,
  }) : _transport = transport ?? DartIoSupabaseHttpTransport();

  final SupabaseEnvConfig config;
  final SupabaseHttpTransport _transport;

  @override
  Future<Result<PublishWeekResult>> publishProgramWeek({
    required String accessToken,
    required String clubId,
    required String programId,
    required String programWeekId,
    required int expectedVersion,
    required List<String> groupIds,
    required String startsOn,
    String? endsOn,
    int activeWeekOffset = 0,
    bool acknowledgeNonMedical = false,
  }) async {
    if (accessToken.trim().isEmpty) {
      return const Err<PublishWeekResult>(
        AuthorizationFailure('Missing access token.', code: 'UNAUTHENTICATED'),
      );
    }
    if (expectedVersion < 1) {
      return const Err<PublishWeekResult>(
        ValidationFailure(
          'expectedVersion must be >= 1.',
          code: 'INVALID_VERSION',
        ),
      );
    }

    final dedupedGroups = groupIds
        .map((g) => g.trim())
        .where((g) => g.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (dedupedGroups.isEmpty) {
      return const Err<PublishWeekResult>(
        ValidationFailure(
          'Select at least one training group to publish to.',
          code: 'VALIDATION_ERROR',
        ),
      );
    }

    try {
      ProgramAssignment.validateDateRange(startsOn: startsOn, endsOn: endsOn);
    } on FormatException catch (e) {
      return Err<PublishWeekResult>(
        ValidationFailure(e.message, code: 'INVALID_DATE_RANGE'),
      );
    }

    final payload = <String, Object?>{
      'club_id': clubId,
      'program_id': programId,
      'program_week_id': programWeekId,
      'expected_version': expectedVersion,
      'group_ids': dedupedGroups,
      'starts_on': startsOn,
      if (endsOn != null) 'ends_on': endsOn,
      'active_week_offset': activeWeekOffset,
      'acknowledge_non_medical': acknowledgeNonMedical,
    };

    final HttpResponseData response;
    try {
      response = await _transport.send(
        method: 'POST',
        uri: config.functionUri('publish-program-week'),
        headers: <String, String>{
          'apikey': config.publishableKey,
          'authorization': 'Bearer $accessToken',
          'content-type': 'application/json',
          'accept': 'application/json',
        },
        body: jsonEncode(payload),
      );
    } on Exception catch (e) {
      return Err<PublishWeekResult>(
        SyncFailure(
          'Network error publishing program week: $e',
          code: 'NETWORK_ERROR',
          isRetryable: true,
        ),
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is! Map) {
          return const Err<PublishWeekResult>(
            ValidationFailure(
              'Expected JSON object from publish-program-week.',
              code: 'INVALID_RESPONSE',
            ),
          );
        }
        final map = decoded.map((k, v) => MapEntry(k.toString(), v));
        return Ok<PublishWeekResult>(PublishWeekResult.fromJson(map));
      } on FormatException catch (e) {
        return Err<PublishWeekResult>(
          ValidationFailure(e.message, code: 'INVALID_RESPONSE'),
        );
      }
    }

    return Err<PublishWeekResult>(_mapError(response));
  }

  AltisFailure _mapError(HttpResponseData response) {
    final decoded = _tryDecodeMap(response.body);
    final rawError = decoded?['error'];
    final rawMessage = decoded?['message'];
    final rawCode = decoded?['code'];
    final message = rawError is String && rawError.isNotEmpty
        ? rawError
        : (rawMessage is String && rawMessage.isNotEmpty
              ? rawMessage
              : 'Publish request failed (${response.statusCode}).');
    final errorCode = rawCode is String && rawCode.isNotEmpty ? rawCode : null;

    return switch (response.statusCode) {
      401 || 403 => AuthorizationFailure(
        message,
        code: errorCode ?? 'HTTP_${response.statusCode}',
      ),
      409 => ConflictFailure(message, code: errorCode ?? 'VERSION_CONFLICT'),
      404 => ValidationFailure(message, code: errorCode ?? 'NOT_FOUND'),
      400 ||
      422 => ValidationFailure(message, code: errorCode ?? 'VALIDATION_ERROR'),
      408 || 429 => SyncFailure(
        message,
        code: errorCode ?? 'HTTP_${response.statusCode}',
        isRetryable: true,
      ),
      _ when response.statusCode >= 500 => SyncFailure(
        message,
        code: errorCode ?? 'HTTP_${response.statusCode}',
        isRetryable: true,
      ),
      _ => SyncFailure(
        message,
        code: errorCode ?? 'HTTP_${response.statusCode}',
        isRetryable: false,
      ),
    };
  }
}

Map<String, Object?>? _tryDecodeMap(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map) {
      return decoded.map((k, v) => MapEntry(k.toString(), v));
    }
  } on FormatException {
    return null;
  }
  return null;
}

String _reqStr(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is String && value.trim().isNotEmpty) return value;
  throw FormatException('Missing or invalid non-empty string key "$key"');
}

int _reqInt(Map<String, Object?> json, String key, {int? min}) {
  final raw = json[key];
  final int value;
  if (raw is int) {
    value = raw;
  } else if (raw is double && raw.isFinite && raw == raw.truncateToDouble()) {
    value = raw.toInt();
  } else {
    throw FormatException('Missing or invalid int key "$key"');
  }
  if (min != null && value < min) {
    throw FormatException('Key "$key" must be >= $min, got $value');
  }
  return value;
}
