import 'dart:async';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_club/altis_club.dart';
import 'package:altis_core/altis_core.dart';
import 'package:altis_ui/altis_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/di.dart';
import '../shared/coach_formatting.dart';

/// Club & Training Group roster screen with inline athlete [ScalingTier]
/// switching, Training Group create/archive, and role-gated member invites.
class RosterScreen extends StatefulWidget {
  const RosterScreen({super.key});

  @override
  State<RosterScreen> createState() => _RosterScreenState();
}

class _RosterScreenState extends State<RosterScreen> {
  late final ClubWorkspaceController _workspaceController;
  late final AuthSessionController _authController;
  StreamSubscription<ClubWorkspaceState>? _workspaceSub;
  StreamSubscription<AuthSessionState>? _authSub;

  ClubWorkspaceState _state = const ClubWorkspaceState();
  String? _inviteNotice;

  @override
  void initState() {
    super.initState();
    _workspaceController = coachDi<ClubWorkspaceController>();
    _authController = coachDi<AuthSessionController>();
    _state = _workspaceController.currentState;
    _workspaceSub = _workspaceController.states.listen((next) {
      if (mounted) {
        setState(() => _state = next);
      }
    });
    _authSub = _authController.states.listen((authState) {
      if (authState is AuthAuthenticated && mounted) {
        unawaited(_workspaceController.loadWorkspace(includeArchived: true));
      } else if (mounted) {
        setState(() => _inviteNotice = null);
      }
    });

    if (_authController.currentState is AuthAuthenticated &&
        _state.groups.isEmpty &&
        !_state.isLoading) {
      unawaited(_workspaceController.loadWorkspace(includeArchived: true));
    }
  }

  @override
  void dispose() {
    unawaited(_workspaceSub?.cancel());
    unawaited(_authSub?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = coachL10n(context);
    final ctx = currentClubSession();
    final canManageGroups =
        ctx != null && ClubPermissionPolicy.canManageGroups(ctx);
    final canInvite =
        ctx != null &&
        ClubRole.values.any(
          (role) => ClubPermissionPolicy.canInviteRole(ctx, role),
        );

    return Padding(
      padding: const EdgeInsets.all(AltisTokens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AltisTokens.spaceSm,
            runSpacing: AltisTokens.spaceSm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _state.club?.name ?? l10n.rosterTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                l10n.rosterGroupCount(_state.groups.length),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              IconButton(
                tooltip: l10n.actionRefresh,
                onPressed: ctx == null
                    ? null
                    : () => unawaited(
                        _workspaceController.loadWorkspace(
                          includeArchived: true,
                        ),
                      ),
                icon: const Icon(Icons.refresh),
              ),
              if (canManageGroups)
                AltisActionButton(
                  label: l10n.rosterCreateGroupAction,
                  icon: Icons.group_add_outlined,
                  compact: true,
                  onPressed: () => unawaited(_showCreateGroupDialog(ctx)),
                ),
              if (canInvite)
                AltisActionButton(
                  label: l10n.rosterInviteMemberAction,
                  icon: Icons.mail_outline,
                  variant: AltisActionVariant.secondary,
                  compact: true,
                  onPressed: () => unawaited(_showInviteDialog(ctx)),
                ),
            ],
          ),
          if (_state.lastError != null) ...[
            const SizedBox(height: AltisTokens.spaceSm),
            AltisInlineBanner(
              tone: AltisBannerTone.error,
              message: _state.lastError!.message,
            ),
          ],
          if (_inviteNotice != null) ...[
            const SizedBox(height: AltisTokens.spaceSm),
            AltisInlineBanner(
              tone: AltisBannerTone.success,
              message: _inviteNotice!,
              onDismiss: () => setState(() => _inviteNotice = null),
            ),
          ],
          const SizedBox(height: AltisTokens.spaceMd),
          if (_state.isLoading) const LinearProgressIndicator(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 840;
                final groupsPanel = _buildGroupsPanel(
                  ctx,
                  canManageGroups,
                  useInnerScroll: isWide,
                );
                final rosterPanel = _buildRosterPanel(
                  ctx,
                  useInnerScroll: isWide,
                );

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: groupsPanel),
                      const SizedBox(width: AltisTokens.spaceMd),
                      Expanded(flex: 6, child: rosterPanel),
                    ],
                  );
                }

                return ListView(
                  children: [
                    groupsPanel,
                    const SizedBox(height: AltisTokens.spaceMd),
                    rosterPanel,
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupsPanel(
    ClubSessionContext? ctx,
    bool canManageGroups, {
    required bool useInnerScroll,
  }) {
    final theme = Theme.of(context);
    final l10n = coachL10n(context);
    final groups = _state.groups;

    if (groups.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AltisTokens.spaceLg),
          child: Text(
            l10n.rosterEmptyGroups,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.rosterTrainingGroupsHeading,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AltisTokens.spaceSm),
        if (useInnerScroll)
          Expanded(child: _groupsListView(ctx, canManageGroups, groups))
        else
          _groupsListView(
            ctx,
            canManageGroups,
            groups,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
          ),
      ],
    );
  }

  Widget _groupsListView(
    ClubSessionContext? ctx,
    bool canManageGroups,
    List<TrainingGroupSummary> groups, {
    bool shrinkWrap = false,
    ScrollPhysics? physics,
  }) {
    final theme = Theme.of(context);
    final l10n = coachL10n(context);
    return ListView.separated(
      shrinkWrap: shrinkWrap,
      physics: physics,
      itemCount: groups.length,
      separatorBuilder: (_, _) => const SizedBox(height: AltisTokens.spaceSm),
      itemBuilder: (context, index) {
        final group = groups[index];
        final isSelected = group.id == _state.selectedGroupId;
        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AltisTokens.radiusMd),
            side: BorderSide(
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AltisTokens.radiusMd),
            onTap: ctx == null
                ? null
                : () => unawaited(_workspaceController.selectGroup(group.id)),
            child: Padding(
              padding: const EdgeInsets.all(AltisTokens.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          group.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (group.isArchived)
                        Chip(
                          label: Text(l10n.rosterArchivedBadge),
                          visualDensity: VisualDensity.compact,
                        ),
                      if (canManageGroups)
                        IconButton(
                          tooltip: group.isArchived
                              ? l10n.rosterUnarchiveGroupAction
                              : l10n.rosterArchiveGroupAction,
                          onPressed: () => unawaited(
                            _workspaceController.setGroupArchived(
                              groupId: group.id,
                              isArchived: !group.isArchived,
                            ),
                          ),
                          icon: Icon(
                            group.isArchived
                                ? Icons.unarchive_outlined
                                : Icons.archive_outlined,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AltisTokens.spaceXs),
                  Text(
                    group.disciplineTag,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AltisTokens.spaceSm),
                  Wrap(
                    spacing: AltisTokens.spaceXs,
                    runSpacing: AltisTokens.spaceXs,
                    children: [
                      for (final tier in group.supportedTiers)
                        AltisTierPill(tier: tier, selected: false),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRosterPanel(
    ClubSessionContext? ctx, {
    required bool useInnerScroll,
  }) {
    final theme = Theme.of(context);
    final l10n = coachL10n(context);
    final selectedId = _state.selectedGroupId;

    if (selectedId == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AltisTokens.spaceLg),
          child: Text(
            l10n.rosterSelectGroupPrompt,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      );
    }

    TrainingGroupSummary? selectedGroup;
    for (final g in _state.groups) {
      if (g.id == selectedId) {
        selectedGroup = g;
        break;
      }
    }
    final members =
        _state.rosterByGroupId[selectedId] ?? const <GroupMemberRecord>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: AltisTokens.spaceSm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              selectedGroup?.name ?? l10n.rosterAthletesHeading,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              l10n.rosterMemberCount(members.length),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: AltisTokens.spaceSm),
        if (members.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AltisTokens.spaceLg),
              child: Text(
                l10n.rosterNoMembersInGroup,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          )
        else if (useInnerScroll)
          Expanded(child: _rosterListView(ctx, members))
        else
          _rosterListView(
            ctx,
            members,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
          ),
      ],
    );
  }

  Widget _rosterListView(
    ClubSessionContext? ctx,
    List<GroupMemberRecord> members, {
    bool shrinkWrap = false,
    ScrollPhysics? physics,
  }) {
    final theme = Theme.of(context);
    final l10n = coachL10n(context);
    return ListView.separated(
      shrinkWrap: shrinkWrap,
      physics: physics,
      itemCount: members.length,
      separatorBuilder: (_, _) => const SizedBox(height: AltisTokens.spaceSm),
      itemBuilder: (context, index) {
        final member = members[index];
        final canSwitchTier =
            ctx != null &&
            ClubPermissionPolicy.canManageGroupMember(
              ctx,
              groupId: member.groupId,
              targetGroupRole: member.groupRole,
            );
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(AltisTokens.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        member.userId,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Chip(
                      label: Text(
                        member.groupRole == GroupRole.coach
                            ? l10n.roleGroupCoach
                            : l10n.roleAthlete,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: AltisTokens.spaceSm),
                Wrap(
                  spacing: AltisTokens.spaceXs,
                  runSpacing: AltisTokens.spaceXs,
                  children: [
                    for (final tier in ScalingTier.values)
                      AltisTierPill(
                        tier: tier,
                        selected: member.assignedTier == tier,
                        onTap: canSwitchTier
                            ? () => unawaited(
                                _workspaceController.updateAthleteTier(
                                  groupId: member.groupId,
                                  userId: member.userId,
                                  assignedTier: tier,
                                ),
                              )
                            : null,
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showCreateGroupDialog(ClubSessionContext ctx) async {
    final payload =
        await showDialog<({String name, String tag, List<ScalingTier> tiers})>(
          context: context,
          builder: (_) => const _CreateGroupDialog(),
        );
    if (payload != null) {
      await _workspaceController.createGroup(
        name: payload.name,
        disciplineTag: payload.tag,
        supportedTiers: payload.tiers,
      );
    }
  }

  Future<void> _showInviteDialog(ClubSessionContext ctx) async {
    final l10n = coachL10n(context);
    final allowedRoles = ClubRole.values
        .where((role) => ClubPermissionPolicy.canInviteRole(ctx, role))
        .toList(growable: false);
    if (allowedRoles.isEmpty) return;

    final payload =
        await showDialog<({String email, ClubRole role, String? groupId})>(
          context: context,
          builder: (_) => _InviteMemberDialog(
            allowedRoles: allowedRoles,
            groups: _state.groups,
            initialGroupId: _state.selectedGroupId,
          ),
        );
    if (payload != null) {
      final result = await _workspaceController.inviteMember(
        email: payload.email,
        role: payload.role,
        groupId: payload.groupId,
      );
      if (result is Ok<CreatedClubInvite> && mounted) {
        setState(() => _inviteNotice = l10n.rosterInviteSuccess(payload.email));
      }
    }
  }
}

class _CreateGroupDialog extends StatefulWidget {
  const _CreateGroupDialog();

  @override
  State<_CreateGroupDialog> createState() => _CreateGroupDialogState();
}

class _CreateGroupDialogState extends State<_CreateGroupDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _tagController = TextEditingController();
  final Set<ScalingTier> _selectedTiers = <ScalingTier>{...ScalingTier.values};

  @override
  void dispose() {
    _nameController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = coachL10n(context);
    return AlertDialog(
      title: Text(l10n.rosterCreateGroupAction),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(labelText: l10n.rosterGroupNameLabel),
            ),
            const SizedBox(height: AltisTokens.spaceSm),
            TextField(
              controller: _tagController,
              decoration: InputDecoration(
                labelText: l10n.rosterDisciplineTagLabel,
              ),
            ),
            const SizedBox(height: AltisTokens.spaceMd),
            Text(l10n.rosterScalingTierLabel),
            const SizedBox(height: AltisTokens.spaceXs),
            Wrap(
              spacing: AltisTokens.spaceXs,
              runSpacing: AltisTokens.spaceXs,
              children: [
                for (final tier in ScalingTier.values)
                  AltisTierPill(
                    tier: tier,
                    selected: _selectedTiers.contains(tier),
                    onTap: () => setState(() {
                      if (_selectedTiers.contains(tier) &&
                          _selectedTiers.length > 1) {
                        _selectedTiers.remove(tier);
                      } else {
                        _selectedTiers.add(tier);
                      }
                    }),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        AltisActionButton(
          label: l10n.actionCreate,
          compact: true,
          onPressed: () => Navigator.of(context).pop((
            name: _nameController.text,
            tag: _tagController.text,
            tiers: _selectedTiers.toList(growable: false),
          )),
        ),
      ],
    );
  }
}

class _InviteMemberDialog extends StatefulWidget {
  const _InviteMemberDialog({
    required this.allowedRoles,
    required this.groups,
    required this.initialGroupId,
  });

  final List<ClubRole> allowedRoles;
  final List<TrainingGroupSummary> groups;
  final String? initialGroupId;

  @override
  State<_InviteMemberDialog> createState() => _InviteMemberDialogState();
}

class _InviteMemberDialogState extends State<_InviteMemberDialog> {
  final TextEditingController _emailController = TextEditingController();
  late ClubRole _selectedRole;
  String? _selectedGroupId;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.allowedRoles.last;
    _selectedGroupId = widget.initialGroupId;
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = coachL10n(context);
    return AlertDialog(
      title: Text(l10n.rosterInviteMemberAction),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: l10n.rosterInviteEmailLabel,
              ),
            ),
            const SizedBox(height: AltisTokens.spaceSm),
            DropdownButtonFormField<ClubRole>(
              initialValue: _selectedRole,
              decoration: InputDecoration(
                labelText: l10n.rosterInviteRoleLabel,
              ),
              items: [
                for (final role in widget.allowedRoles)
                  DropdownMenuItem(
                    value: role,
                    child: Text(roleLabel(l10n, role)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedRole = value);
                }
              },
            ),
            if (widget.groups.isNotEmpty) ...[
              const SizedBox(height: AltisTokens.spaceSm),
              DropdownButtonFormField<String?>(
                initialValue: _selectedGroupId,
                decoration: InputDecoration(
                  labelText: l10n.rosterTrainingGroupsHeading,
                ),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(l10n.filterAll),
                  ),
                  for (final group in widget.groups)
                    DropdownMenuItem<String?>(
                      value: group.id,
                      child: Text(group.name),
                    ),
                ],
                onChanged: (value) => setState(() => _selectedGroupId = value),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        AltisActionButton(
          label: l10n.rosterInviteSendAction,
          compact: true,
          onPressed: () => Navigator.of(context).pop((
            email: _emailController.text.trim(),
            role: _selectedRole,
            groupId: _selectedGroupId,
          )),
        ),
      ],
    );
  }
}
