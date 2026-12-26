import 'package:altis_ui/altis_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app/di.dart';
import 'app/router.dart';

void main() {
  configureCoachDependencies();
  runApp(const AltisCoachApp());
}

class AltisCoachApp extends StatefulWidget {
  const AltisCoachApp({
    super.key,
    this.initialLocation = '/roster',
    this.router,
  });

  final String initialLocation;
  final GoRouter? router;

  @override
  State<AltisCoachApp> createState() => _AltisCoachAppState();
}

class _AltisCoachAppState extends State<AltisCoachApp> {
  GoRouter? _ownedRouter;

  GoRouter get _effectiveRouter => widget.router ?? _ownedRouter!;

  @override
  void initState() {
    super.initState();
    if (widget.router == null) {
      _ownedRouter = createCoachRouter(initialLocation: widget.initialLocation);
    }
  }

  @override
  void dispose() {
    _ownedRouter?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) =>
          AltisLocalizations.of(context)?.appTitleCoach ?? 'ALTIS Coach Studio',
      localizationsDelegates: AltisLocalizations.localizationsDelegates,
      supportedLocales: AltisLocalizations.supportedLocales,
      theme: AltisTheme.light(),
      darkTheme: AltisTheme.dark(),
      routerConfig: _effectiveRouter,
    );
  }
}
