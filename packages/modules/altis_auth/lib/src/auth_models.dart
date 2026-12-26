import 'package:altis_core/altis_core.dart';

/// Authenticated Supabase user tokens held in memory for API calls.
final class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.userId,
    required this.email,
    this.expiresAt,
  });

  final String accessToken;
  final String userId;
  final String email;
  final DateTime? expiresAt;

  bool isExpiredAt(DateTime now) =>
      expiresAt != null && !expiresAt!.isAfter(now);
}

/// Invite metadata + one-time raw token returned by `invite-member`.
final class CreatedClubInvite {
  const CreatedClubInvite({
    required this.inviteId,
    required this.clubId,
    this.groupId,
    required this.email,
    required this.role,
    required this.inviteToken,
    required this.expiresAt,
  });

  factory CreatedClubInvite.fromJson(Map<String, Object?> json) {
    final inviteId = _requireString(json, 'invite_id');
    final clubId = _requireString(json, 'club_id');
    final rawGroupId = json['group_id'];
    if (rawGroupId != null && rawGroupId is! String) {
      throw const FormatException('Invalid String field "group_id"');
    }
    final email = _requireString(json, 'email');
    final role = ClubRole.fromWire(_requireString(json, 'role'));
    final inviteToken = _requireString(json, 'invite_token');
    final expiresAt = DateTime.parse(_requireString(json, 'expires_at'));
    return CreatedClubInvite(
      inviteId: inviteId,
      clubId: clubId,
      groupId: rawGroupId as String?,
      email: email,
      role: role,
      inviteToken: inviteToken,
      expiresAt: expiresAt.toUtc(),
    );
  }

  final String inviteId;
  final String clubId;
  final String? groupId;
  final String email;
  final ClubRole role;
  final String inviteToken;
  final DateTime expiresAt;
}

/// Result returned by `accept-invite` once the invite is atomically redeemed.
final class AcceptedClubInvite {
  const AcceptedClubInvite({
    required this.clubId,
    required this.role,
    this.groupId,
    this.groupRole,
    this.assignedTier,
  });

  factory AcceptedClubInvite.fromJson(Map<String, Object?> json) {
    final clubId = _requireString(json, 'club_id');
    final role = ClubRole.fromWire(_requireString(json, 'role'));
    final rawGroupId = json['group_id'];
    final rawGroupRole = json['group_role'];
    final rawTier = json['assigned_tier'];
    if (rawGroupId != null && rawGroupId is! String) {
      throw const FormatException('Invalid String field "group_id"');
    }
    if (rawGroupRole != null && rawGroupRole is! String) {
      throw const FormatException('Invalid String field "group_role"');
    }
    if (rawTier != null && rawTier is! String) {
      throw const FormatException('Invalid String field "assigned_tier"');
    }
    return AcceptedClubInvite(
      clubId: clubId,
      role: role,
      groupId: rawGroupId as String?,
      groupRole: rawGroupRole is String
          ? GroupRole.fromWire(rawGroupRole)
          : null,
      assignedTier: rawTier is String ? ScalingTier.fromWire(rawTier) : null,
    );
  }

  final String clubId;
  final ClubRole role;
  final String? groupId;
  final GroupRole? groupRole;
  final ScalingTier? assignedTier;
}

String _requireString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Missing or invalid String field "$key"');
}
