import 'package:altis_auth/altis_auth.dart';
import 'package:altis_core/altis_core.dart';

import 'program_models.dart';

/// Pure-Dart RBAC guard mirroring Postgres `004_rls_and_tenancy_hardening.sql`.
/// Defense-in-depth and UI gating only — Postgres RLS remains authoritative.
abstract final class ProgramPermissionPolicy {
  /// Create/update/delete `programs` headers and `program_assignments`.
  static bool canManagePrograms(ClubSessionContext ctx) =>
      ctx.isClubAdminOrHeadCoach;

  /// Mirrors `private.can_read_program`.
  static bool canReadProgram(
    ClubSessionContext ctx,
    ProgramTrackSummary program, {
    Set<String> assignedGroupIds = const <String>{},
  }) {
    if (ctx.clubId != program.clubId) return false;
    if (ctx.isCoachOrAbove) return true;
    return program.status == ProgramStatus.published &&
        assignedGroupIds.any(ctx.assignedGroupIds.contains);
  }

  /// Mirrors `private.can_edit_program` (weeks, templates, blocks, block items).
  static bool canEditProgramContent(
    ClubSessionContext ctx,
    ProgramTrackSummary program, {
    Set<String> assignedGroupIds = const <String>{},
  }) {
    if (ctx.clubId != program.clubId) return false;
    if (ctx.isClubAdminOrHeadCoach) return true;
    if (ctx.role != ClubRole.groupCoach) return false;
    return program.status == ProgramStatus.draft ||
        assignedGroupIds.any((gid) => ctx.groupRoles[gid] == GroupRole.coach);
  }
}
