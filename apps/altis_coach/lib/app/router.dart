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

  Future<void> _showSignInDialog() async {
    await showDialog<bool>(
      context: context,
      builder: (_) => const _SignInDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = coachL10n(context);
    final authState = coachDi<AuthSessionController>().currentState;
    final isAuthenticated = authState is AuthAuthenticated;
    final clubName = coachDi<ClubWorkspaceController>().currentState.club?.name;
    final selectedIndex = _selectedIndexFor(widget.location);

    Widget? banner;
    if (!isAuthenticated) {
      banner = AltisInlineBanner(
        tone: AltisBannerTone.info,
        message: l10n.coachSignInRequiredNotice,
        actionLabel: l10n.authSignInAction,
        onAction: () => unawaited(_showSignInDialog()),
      );
    } else if (authState.context.role == ClubRole.groupCoach) {
      banner = AltisInlineBanner(
        tone: AltisBannerTone.info,
        message: l10n.coachReadOnlyScopeNotice,
      );
    }

    return AltisAdaptiveShell(
      title: l10n.appTitleCoach,
      subtitle: isAuthenticated
          ? (clubName ?? l10n.coachStudioSubtitle)
          : l10n.coachStudioSubtitle,
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) => switch (index) {
        0 => context.go('/roster'),
        1 => context.go('/exercises'),
        _ => context.go('/programs'),
      },
      actions: [
        if (isAuthenticated)
          IconButton(
            tooltip: l10n.authSignOutAction,
            icon: const Icon(Icons.logout),
            onPressed: () =>
                unawaited(coachDi<AuthSessionController>().signOut()),
          )
        else
          IconButton(
            tooltip: l10n.authSignInAction,
            icon: const Icon(Icons.login),
            onPressed: () => unawaited(_showSignInDialog()),
          ),
      ],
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

class _SignInDialog extends StatefulWidget {
  const _SignInDialog();

  @override
  State<_SignInDialog> createState() => _SignInDialogState();
}

class _SignInDialogState extends State<_SignInDialog> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final result = await coachDi<AuthSessionController>().signInWithPassword(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) return;

    if (result is Ok<ClubSessionContext>) {
      Navigator.of(context).pop(true);
      return;
    }

    final failure = (result as Err<ClubSessionContext>).failure;
    setState(() {
      _isSubmitting = false;
      _errorMessage = failure.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = coachL10n(context);
    return AlertDialog(
      title: Text(l10n.authSignInTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_isSubmitting) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: AltisTokens.spaceSm),
            ],
            if (_errorMessage != null) ...[
              AltisInlineBanner(
                tone: AltisBannerTone.error,
                message: _errorMessage!,
              ),
              const SizedBox(height: AltisTokens.spaceSm),
            ],
            TextField(
              controller: _emailController,
              enabled: !_isSubmitting,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: l10n.authEmailLabel),
            ),
            const SizedBox(height: AltisTokens.spaceSm),
            TextField(
              controller: _passwordController,
              enabled: !_isSubmitting,
              obscureText: true,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => unawaited(_submit()),
              decoration: InputDecoration(labelText: l10n.authPasswordLabel),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting
              ? null
              : () => Navigator.of(context).pop(false),
          child: Text(l10n.actionCancel),
        ),
        AltisActionButton(
          label: l10n.authSignInAction,
          compact: true,
          onPressed: _isSubmitting ? null : () => unawaited(_submit()),
        ),
      ],
    );
  }
}
