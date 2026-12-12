import 'dart:math' as math;

import '../../data/exercise_repository.dart';

import 'package:flutter/material.dart';

import '../../app/app_constants.dart';
import '../../app/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../data/auth_service.dart';
import '../../data/settings_store.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _float;

  @override
  void initState() {
    super.initState();
    ExerciseRepository.load().ignore();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..forward();

    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    Future.delayed(const Duration(milliseconds: 3600), () {
      if (!mounted) return;
      final hasAccess =
          AuthService.isSignedIn || SettingsStore.guestMode.value;
      final next = !hasAccess
          ? AppRoutes.auth
          : (SettingsStore.onboardingDone.value
                ? AppRoutes.home
                : AppRoutes.onboarding);
      Navigator.of(context).pushReplacementNamed(next);
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_intro, _float]),
        builder: (context, _) {
          final glowT = Interval(0.0, 0.5).transform(_intro.value);

          return Stack(
            fit: StackFit.expand,
            children: [
              // Peeche ka glow
              Center(
                child: Opacity(
                  opacity: glowT,
                  child: Transform.scale(
                    scale: 0.6 + 0.4 * glowT,
                    child: Container(
                      width: 380,
                      height: 380,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            p.orb.withValues(alpha: isDark ? 0.30 : 0.25),
                            p.orb.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Hawa me float karne wale cards
              for (var i = 0; i < _cards.length; i++)
                _FloatingCard(
                  spec: _cards[i],
                  index: i,
                  intro: _intro,
                  float: _float,
                ),
              // Logo aur naam
              _Brand(intro: _intro, float: _float),
            ],
          );
        },
      ),
    );
  }
}

class _CardSpec {
  final double x;
  final double y;
  final double angle;
  final double start;
  final IconData icon;
  final String title;
  final String sub;

  const _CardSpec({
    required this.x,
    required this.y,
    required this.angle,
    required this.start,
    required this.icon,
    required this.title,
    required this.sub,
  });
}

const List<_CardSpec> _cards = [
  _CardSpec(
    x: -95,
    y: -250,
    angle: -0.12,
    start: 0.00,
    icon: Icons.check_circle_outline,
    title: 'Set 3 done',
    sub: '12 reps',
  ),
  _CardSpec(
    x: 100,
    y: -180,
    angle: 0.10,
    start: 0.08,
    icon: Icons.local_fire_department,
    title: '5 day streak',
    sub: 'Keep going',
  ),
  _CardSpec(
    x: -105,
    y: 170,
    angle: 0.08,
    start: 0.16,
    icon: Icons.timer_outlined,
    title: 'Rest 45 sec',
    sub: 'Next: Push-ups',
  ),
  _CardSpec(
    x: 95,
    y: 250,
    angle: -0.10,
    start: 0.24,
    icon: Icons.fitness_center,
    title: 'Home Plan 1',
    sub: 'No equipment',
  ),
];

class _FloatingCard extends StatelessWidget {
  final _CardSpec spec;
  final int index;
  final Animation<double> intro;
  final Animation<double> float;

  const _FloatingCard({
    required this.spec,
    required this.index,
    required this.intro,
    required this.float,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = Interval(
      spec.start,
      spec.start + 0.45,
      curve: Curves.easeOutCubic,
    ).transform(intro.value);

    // Card kinare se andar aata hai
    final dx = spec.x + (1 - t) * spec.x * 1.4;
    final dy = spec.y + (1 - t) * spec.y * 0.4;
    final bob = math.sin((float.value + index * 0.25) * math.pi * 2) * 12;
    final angle = spec.angle + (1 - t) * 0.6;

    return Center(
      child: Transform.translate(
        offset: Offset(dx, dy + bob * t),
        child: Transform.rotate(
          angle: angle,
          child: Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Container(
              width: 160,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.track),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.08),
                    blurRadius: isDark ? 24 : 18,
                    offset: Offset(0, isDark ? 12 : 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: p.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(spec.icon, color: p.accent, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          spec.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          spec.sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  final Animation<double> intro;
  final Animation<double> float;

  const _Brand({required this.intro, required this.float});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const name = AppConstants.appName;

    return AnimatedBuilder(
      animation: Listenable.merge([intro, float]),
      builder: (context, _) {
        final logoT = Curves.easeOutBack.transform(
          Interval(0.40, 0.70).transform(intro.value),
        );
        final tagT = Interval(0.85, 1.0).transform(intro.value);

        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 140,
                height: 140,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Pulse ring
                    Container(
                      width: 96 + float.value * 36,
                      height: 96 + float.value * 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: p.accent.withValues(
                            alpha: (isDark ? 0.5 : 0.25) * (1 - float.value),
                          ),
                          width: 2,
                        ),
                      ),
                    ),
                    Transform.scale(
                      scale: logoT,
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: p.accent,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: p.accent.withValues(
                                alpha: isDark ? 0.45 : 0.22,
                              ),
                              blurRadius: isDark ? 40 : 28,
                              spreadRadius: isDark ? 2 : 0,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.fitness_center,
                          color: p.onAccent,
                          size: 44,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Letters ek-ek karke aate hain
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < name.length; i++)
                    _Letter(
                      char: name[i],
                      color: p.textPrimary,
                      t: Interval(
                        0.62 + i * 0.03,
                        0.62 + i * 0.03 + 0.12,
                        curve: Curves.easeOutCubic,
                      ).transform(intro.value),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Opacity(
                opacity: tagT,
                child: Text(
                  'Home workout. No gym.',
                  style: TextStyle(color: p.textMuted, fontSize: 14),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Letter extends StatelessWidget {
  final String char;
  final Color color;
  final double t;

  const _Letter({required this.char, required this.color, required this.t});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, (1 - t) * 18),
        child: Text(
          char,
          style: TextStyle(
            color: color,
            fontSize: 40,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }
}
