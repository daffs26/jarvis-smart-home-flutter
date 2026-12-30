import 'package:flutter/material.dart';

import 'screens/auth_screen.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'state/jarvis_app_state.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const JarvisApp());
}

/// Root widget aplikasi J.A.R.V.I.S Smart Home.
/// Memisahkan listener ThemeState dan HomeProfileState agar rebuild
/// tetap minimal dan performa optimal tanpa package state management eksternal.
class JarvisApp extends StatefulWidget {
  const JarvisApp({super.key, this.appState});

  final JarvisAppState? appState;

  @override
  State<JarvisApp> createState() => _JarvisAppState();
}

class _JarvisAppState extends State<JarvisApp> {
  late final JarvisAppState _appState;
  late final bool _ownsState;

  @override
  void initState() {
    super.initState();
    _ownsState = widget.appState == null;
    _appState = widget.appState ?? JarvisAppState();
  }

  @override
  void dispose() {
    if (_ownsState) {
      _appState.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _appState.themeState,
      builder: (context, _) {
        return MaterialApp(
          title: 'J.A.R.V.I.S Smart Home',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _appState.themeState.themeMode,
          home: ListenableBuilder(
            listenable: _appState.homeProfileState,
            builder: (context, _) {
              final homeState = _appState.homeProfileState;
              if (!homeState.isAuthenticated) {
                return AuthScreen(
                  homeProfileState: homeState,
                  themeState: _appState.themeState,
                );
              }
              if (!homeState.hasCompletedOnboarding) {
                return OnboardingScreen(homeProfileState: homeState);
              }
              return MainShell(appState: _appState);
            },
          ),
        );
      },
    );
  }
}
