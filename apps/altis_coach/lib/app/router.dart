import 'dart:async';

import 'package:altis_auth/altis_auth.dart';
import 'package:altis_club/altis_club.dart';
import 'package:altis_core/altis_core.dart';
import 'package:altis_ui/altis_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/exercises/exercise_library_screen.dart';
import '../features/programs/programs_screen.dart';
import '../features/programs/week_builder_screen.dart';
import '../features/roster/roster_screen.dart';
import '../features/shared/coach_formatting.dart';
import 'di.dart';

/// Creates a scoped [GoRouter] for Coach Studio wrapping all routes inside
/// [AltisAdaptiveShell].
GoRouter createCoachRouter({String initialLocation = '/roster'}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(path: '/', redirect: (_, _) => '/roster'),
    ShellRoute(
      builder: (context, state, child) =>
          _CoachStudioShell(location: state.uri.path, child: child),
      routes: [
        GoRoute(
          path: '/roster',
          builder: (context, state) => const RosterScreen(),
        ),
        GoRoute(
          path: '/exercises',
          builder: (context, state) => const ExerciseLibraryScreen(),
        ),
        GoRoute(
          path: '/programs',
          builder: (context, state) => const ProgramsScreen(),
        ),
        GoRoute(
          path: '/programs/:programId/weeks/:weekId',
          builder: (context, state) => WeekBuilderScreen(
            programId: state.pathParameters['programId']!,
            weekId: state.pathParameters['weekId']!,
          ),
        ),
      ],
    ),
  ],
);

class _CoachStudioShell extends StatefulWidget {
  const _CoachStudioShell({required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  State<_CoachStudioShell> createState() => _CoachStudioShellState();
}

class _CoachStudioShellState extends State<_CoachStudioShell> {
  StreamSubscription<AuthSessionState>? _authSub;
  StreamSubscription<ClubWorkspaceState>? _workspaceSub;

  @override
  void initState() {
    super.initState();
    _authSub = coachDi<AuthSessionController>().states.listen((_) {
      if (mounted) setState(() {});
    });
    _workspaceSub = coachDi<ClubWorkspaceController>().states.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    unawaited(_authSub?.cancel());
    unawaited(_workspaceSub?.cancel());
    super.dispose();
  }

  int _selectedIndexFor(String path) {
    if (path.startsWith('/exercises')) return 1;
    if (path.startsWith('/programs')) return 2;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = coachL10n(context);
    final authState = coachDi<AuthSessionController>().currentState;
    final clubName = coachDi<ClubWorkspaceController>().currentState.club?.name;
    final selectedIndex = _selectedIndexFor(widget.location);

    Widget? banner;
    if (authState is! AuthAuthenticated) {
      banner = AltisInlineBanner(
        tone: AltisBannerTone.info,
        message: l10n.coachSignInRequiredNotice,
      );
    } else if (authState.context.role == ClubRole.groupCoach) {
      banner = AltisInlineBanner(
        tone: AltisBannerTone.info,
        message: l10n.coachReadOnlyScopeNotice,
      );
    }

    return AltisAdaptiveShell(
      title: l10n.appTitleCoach,
      subtitle: clubName ?? l10n.coachStudioSubtitle,
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) => switch (index) {
        0 => context.go('/roster'),
        1 => context.go('/exercises'),
        _ => context.go('/programs'),
      },
      destinations: [
        AltisNavDestination(
          label: l10n.coachNavRoster,
          icon: Icons.groups_outlined,
          selectedIcon: Icons.groups,
        ),
        AltisNavDestination(
          label: l10n.coachNavExercises,
          icon: Icons.fitness_center_outlined,
          selectedIcon: Icons.fitness_center,
        ),
        AltisNavDestination(
          label: l10n.coachNavPrograms,
          icon: Icons.calendar_view_week_outlined,
          selectedIcon: Icons.calendar_view_week,
        ),
      ],
      banner: banner,
      body: widget.child,
    );
  }
}
