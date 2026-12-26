library altis_auth;

import 'package:altis_core/altis_core.dart';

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
    if (url.trim().isEmpty || !url.startsWith('http')) {
      throw const FormatException(
        'SUPABASE_URL must be provided via --dart-define or --dart-define-from-file=.env',
      );
    }
    if (publishableKey.trim().isEmpty) {
      throw const FormatException(
        'SUPABASE_PUBLISHABLE_KEY must be provided via --dart-define',
      );
    }
    if (publishableKey.startsWith('sb_secret_') ||
        publishableKey.contains('service_role')) {
      throw const FormatException(
        'SECURITY VIOLATION: Never pass a service_role or secret key into a Flutter client.',
      );
    }
    return SupabaseEnvConfig(url: url, publishableKey: publishableKey);
  }

  final String url;
  final String publishableKey;
}

/// Active authenticated tenant context scoped to one Club and role.
/// M01 defaults to operator-provisioned club onboarding while preserving multi-club `clubId` tenancy.
final class ClubSessionContext {
  const ClubSessionContext({
    required this.userId,
    required this.clubId,
    required this.role,
    required this.assignedGroupIds,
  });

  final String userId;
  final String clubId;
  final ClubRole role;
  final Set<String> assignedGroupIds;

  bool get isCoachOrAbove =>
      role == ClubRole.clubOwner ||
      role == ClubRole.headCoach ||
      role == ClubRole.groupCoach;
}
