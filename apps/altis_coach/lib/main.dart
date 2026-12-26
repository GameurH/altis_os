import 'package:altis_ui/altis_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app/di.dart';

void main() {
  configureCoachDependencies();
  runApp(const AltisCoachApp());
}

final GoRouter _router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const _CoachStudioHome()),
  ],
);

class AltisCoachApp extends StatelessWidget {
  const AltisCoachApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'ALTIS Coach Studio',
      theme: AltisTheme.light(),
      darkTheme: AltisTheme.dark(),
      routerConfig: _router,
    );
  }
}

class _CoachStudioHome extends StatelessWidget {
  const _CoachStudioHome();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ALTIS Coach Studio')),
      body: const Padding(
        padding: EdgeInsets.all(AltisTokens.spaceMd),
        child: Text(
          'Operator-Provisioned Club Studio • Multi-Category Polymorphic Programming',
        ),
      ),
    );
  }
}
