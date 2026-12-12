import 'package:flutter/material.dart';

import '../features/auth/auth_screen.dart';
import '../features/main/main_shell.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/onboarding/splash_screen.dart';
import '../features/workout/workout_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String auth = '/auth';
  static const String onboarding = '/onboarding';
  static const String home = '/home';
  static const String workout = '/workout';

  static Map<String, WidgetBuilder> get routes => {
    splash: (_) => const SplashScreen(),
    auth: (_) => const AuthScreen(),
    onboarding: (_) => const OnboardingScreen(),
    home: (_) => const MainShell(),
    workout: (_) => const WorkoutScreen(),
  };
}
