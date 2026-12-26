library altis_auth;

import 'dart:convert';

import 'package:altis_core/altis_core.dart';

export 'src/auth_models.dart';
export 'src/auth_repository.dart';
export 'src/auth_session_controller.dart';
export 'src/supabase_http_transport.dart';

/// Environment-only Supabase client configuration loaded strictly via `--dart-define`.
/// Never hardcode Supabase URLs or keys, and never supply a secret/service_role key to clients.
final class SupabaseEnvConfig {
  const SupabaseEnvConfig({required this.url, required this.publishableKey});

  factory SupabaseEnvConfig.fromEnvironment() {
    const url = String.fromEnvironment('SUPABASE_URL');
    const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    return SupabaseEnvConfig.validated(url: url, publishableKey: key);
  }

  factory SupabaseEnvConfig.validated({
    required String url,
    required String publishableKey,
  }) {
    final trimmedUrl = url.trim();
    if (trimmedUrl.isEmpty || RegExp(r'\s').hasMatch(trimmedUrl)) {
      throw const FormatException(
        'SUPABASE_URL must be provided via --dart-define or --dart-define-from-file=.env',
      );
    }
    final parsed = Uri.tryParse(trimmedUrl);
    if (parsed == null ||
        (parsed.scheme != 'http' && parsed.scheme != 'https') ||
        parsed.host.isEmpty) {
      throw const FormatException(
        'SUPABASE_URL must be a valid http(s) URL with a non-empty host.',
      );
    }

    final trimmedKey = publishableKey.trim();
    if (trimmedKey.isEmpty) {
      throw const FormatException(
        'SUPABASE_PUBLISHABLE_KEY must be provided via --dart-define',
      );
    }
    if (trimmedKey.startsWith('sb_secret_') ||
        trimmedKey.contains('service_role') ||
        _hasServiceRoleJwtClaim(trimmedKey)) {
      throw const FormatException(
        'SECURITY VIOLATION: Never pass a service_role or secret key into a Flutter client.',
      );
    }

    final normalizedUrl = trimmedUrl.replaceFirst(RegExp(r'/+$'), '');
    return SupabaseEnvConfig(url: normalizedUrl, publishableKey: trimmedKey);
  }

  final String url;
  final String publishableKey;

  Uri get restUri => Uri.parse('$url/rest/v1');
  Uri get authUri => Uri.parse('$url/auth/v1');

  Uri functionUri(String name) => Uri.parse('$url/functions/v1/$name');

  static bool _hasServiceRoleJwtClaim(String key) {
    final parts = key.split('.');
    if (parts.length != 3) return false;
    try {
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final payload = jsonDecode(decoded);
      if (payload is Map<String, Object?>) {
        return payload['role'] == 'service_role';
      }
      if (payload is Map) {
        return payload['role'] == 'service_role';
      }
      return false;
    } on FormatException {
      return false;
    }
  }
}

/// Active authenticated tenant context scoped to one Club and role.
/// M01 defaults to operator-provisioned club onboarding while preserving multi-club `clubId` tenancy.
final class ClubSessionContext {
  const ClubSessionContext({
    required this.userId,
    required this.clubId,
    required this.role,
    required this.assignedGroupIds,
    this.groupRoles = const <String, GroupRole>{},
    this.groupTiers = const <String, ScalingTier>{},
  });

  final String userId;
  final String clubId;
  final ClubRole role;
  final Set<String> assignedGroupIds;
  final Map<String, GroupRole> groupRoles;
  final Map<String, ScalingTier> groupTiers;

  bool get isCoachOrAbove =>
      role == ClubRole.clubOwner ||
      role == ClubRole.headCoach ||
      role == ClubRole.groupCoach;

  bool get isClubAdminOrHeadCoach =>
      role == ClubRole.clubOwner || role == ClubRole.headCoach;

  bool canInviteRole(ClubRole target) => switch (role) {
    ClubRole.clubOwner => target != ClubRole.clubOwner,
    ClubRole.headCoach =>
      target == ClubRole.groupCoach || target == ClubRole.athlete,
    ClubRole.groupCoach || ClubRole.athlete => false,
  };

  /// Hydrates a single active club context from PostgREST membership rows.
  static Result<ClubSessionContext> fromMembershipRows({
    required String userId,
    required List<Map<String, Object?>> clubMembershipRows,
    required List<Map<String, Object?>> groupMembershipRows,
    String? preferredClubId,
  }) {
    try {
      final activeClubs = clubMembershipRows
          .where((row) => row['user_id'] == userId && row['status'] == 'active')
          .toList(growable: false);

      if (activeClubs.isEmpty) {
        return const Err(
          AuthorizationFailure(
            'No active club membership found.',
            code: 'NO_ACTIVE_CLUB',
          ),
        );
      }

      Map<String, Object?>? selectedRow;
      if (preferredClubId != null) {
        for (final row in activeClubs) {
          if (row['club_id'] == preferredClubId) {
            selectedRow = row;
            break;
          }
        }
        if (selectedRow == null) {
          return const Err(
            AuthorizationFailure(
              'Requested club membership is not active.',
              code: 'NO_ACTIVE_CLUB',
            ),
          );
        }
      } else {
        selectedRow = activeClubs.first;
      }

      final activeClubId = _requireNonEmptyString(selectedRow, 'club_id');
      final roleWire = _requireNonEmptyString(selectedRow, 'role');
      final role = ClubRole.fromWire(roleWire);

      final groupIds = <String>{};
      final groupRoles = <String, GroupRole>{};
      final groupTiers = <String, ScalingTier>{};

      for (final row in groupMembershipRows) {
        if (row['user_id'] != userId || row['club_id'] != activeClubId) {
          continue;
        }
        final groupId = _requireNonEmptyString(row, 'group_id');
        final groupRole = GroupRole.fromWire(
          _requireNonEmptyString(row, 'group_role'),
        );
        final tierWire = row['assigned_tier'];
        final tier = tierWire is String
            ? ScalingTier.fromWire(tierWire)
            : ScalingTier.performance;
        groupIds.add(groupId);
        groupRoles[groupId] = groupRole;
        groupTiers[groupId] = tier;
      }

      return Ok(
        ClubSessionContext(
          userId: userId,
          clubId: activeClubId,
          role: role,
          assignedGroupIds: Set<String>.unmodifiable(groupIds),
          groupRoles: Map<String, GroupRole>.unmodifiable(groupRoles),
          groupTiers: Map<String, ScalingTier>.unmodifiable(groupTiers),
        ),
      );
    } on FormatException catch (e) {
      return Err(ValidationFailure(e.message, code: 'INVALID_MEMBERSHIP_ROW'));
    }
  }
}

String _requireNonEmptyString(Map<String, Object?> row, String key) {
  final value = row[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Missing or invalid String field "$key"');
}
