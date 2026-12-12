import 'package:flutter/material.dart';

import 'app_service.dart';
import 'features/onboarding/onboarding_page.dart';
import 'features/shell/home_shell.dart';
import 'theme.dart';

/// Gives every screen access to the single AppService.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.service, required super.child});

  final AppService service;

  static AppService of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found');
    return scope!.service;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => service != oldWidget.service;
}

class AitherosLinguaApp extends StatelessWidget {
  const AitherosLinguaApp({super.key, required this.service});

  final AppService service;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      service: service,
      child: MaterialApp(
        title: 'Aitheros Lingua',
        theme: buildTheme(),
        debugShowCheckedModeBanner: false,
        home: _Root(service: service),
      ),
    );
  }
}

/// Resumes at onboarding until it is complete, then opens the shell.
class _Root extends StatefulWidget {
  const _Root({required this.service});
  final AppService service;

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  late Future<bool> _onboarded = widget.service.isOnboarded();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _onboarded,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snap.data!) return const HomeShell();
        return OnboardingPage(
          onDone: () => setState(() {
            _onboarded = Future.value(true);
          }),
        );
      },
    );
  }
}
