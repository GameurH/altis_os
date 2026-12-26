import 'package:altis_ui/altis_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app/di.dart';

void main() {
  configureAthleteDependencies();
  runApp(const AltisAthleteApp());
}

final GoRouter _router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const _AthleteHomeScreen()),
  ],
);

class AltisAthleteApp extends StatelessWidget {
  const AltisAthleteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) =>
          AltisLocalizations.of(context)?.appTitleAthlete ?? 'ALTIS Athlete',
      localizationsDelegates: AltisLocalizations.localizationsDelegates,
      supportedLocales: AltisLocalizations.supportedLocales,
      theme: AltisTheme.dark(),
      routerConfig: _router,
    );
  }
}

class _AthleteHomeScreen extends StatelessWidget {
  const _AthleteHomeScreen();

  @override
  Widget build(BuildContext context) {
    final title =
        AltisLocalizations.of(context)?.athleteGymFloorTitle ??
        'ALTIS Athlete — Gym Floor';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: const Padding(
        padding: EdgeInsets.all(AltisTokens.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Multi-Discipline S&C / Hybrid Club'),
            SizedBox(height: AltisTokens.spaceMd),
            NonMedicalBoundaryBanner(),
          ],
        ),
      ),
    );
  }
}
