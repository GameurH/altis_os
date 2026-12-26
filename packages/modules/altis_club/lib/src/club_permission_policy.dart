import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';

import 'club_models.dart';

/// Pure-Dart RBAC guard mirroring Postgres `004_rls_and_tenancy_hardening.sql`.
/// Serves as defense-in-depth and UI gating only — Postgres RLS remains authoritative.
abstract final class ClubPermissionPolicy {
  static bool isSameClub(ClubSessionContext ctx, String clubId) =>
      ctx.clubId == clubId;

  static bool canManageGroups(ClubSessionContext ctx) =>
      ctx.isClubAdminOrHeadCoach;

  static bool canViewGroup(ClubSessionContext ctx, String groupId) =>
      ctx.isClubAdminOrHeadCoach || ctx.assignedGroupIds.contains(groupId);

  static bool canManageGroupMember(
    ClubSessionContext ctx, {
    required String groupId,
    required GroupRole targetGroupRole,
  }) {
    if (ctx.isClubAdminOrHeadCoach) return true;
    return ctx.role == ClubRole.groupCoach &&
        ctx.groupRoles[groupId] == GroupRole.coach &&
        targetGroupRole == GroupRole.athlete;
  }

  static bool canManageClubExercises(ClubSessionContext ctx) =>
      ctx.isCoachOrAbove;

  static bool canEditExercise(ClubSessionContext ctx, ExerciseItem exercise) =>
      !exercise.isGlobalSeed &&
      exercise.clubId == ctx.clubId &&
      ctx.isCoachOrAbove;

  static bool canInviteRole(ClubSessionContext ctx, ClubRole targetRole) =>
      ctx.canInviteRole(targetRole);
}
