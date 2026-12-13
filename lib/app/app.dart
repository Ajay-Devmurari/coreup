import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/theme_reveal.dart';
import 'app_constants.dart';
import 'routes.dart';

class CoreUpApp extends StatelessWidget {
  const CoreUpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppThemeController.mode,
      builder: (context, mode, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: AppConstants.appName,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        // Reveal overlay hi animation hai, isliye yahan zero rakha
        themeAnimationDuration: Duration.zero,
        initialRoute: AppRoutes.splash,
        routes: AppRoutes.routes,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final isDark = mode == ThemeMode.dark ||
              (mode == ThemeMode.system &&
                  mq.platformBrightness == Brightness.dark);
          final overlay = (isDark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark)
              .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
          );
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: overlay,
            child: MediaQuery(
              data: mq.copyWith(
                textScaler: mq.textScaler.clamp(
                  minScaleFactor: 0.9,
                  maxScaleFactor: 1.15,
                ),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      key: AppThemeController.boundaryKey,
                      child: child!,
                    ),
                  ),
                  const Positioned.fill(child: ThemeRevealOverlay()),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}