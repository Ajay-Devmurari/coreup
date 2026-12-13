import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../app/app_constants.dart';
import '../../app/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../data/auth_service.dart';
import '../../data/settings_store.dart';
import '../../core/widgets/primary_button.dart';
import '../auth/auth_screen.dart';
import '../auth/auth_widgets.dart';

// ---------------------------------------------------------------------------
// Data
// ---------------------------------------------------------------------------

enum _Hero { home, form, streak, level }

enum _Pose { pushup, squat, plank }

class _PageData {
  final String title;
  final String subtitle;
  final _Hero hero;

  const _PageData({
    required this.title,
    required this.subtitle,
    required this.hero,
  });
}

const List<_PageData> _pages = [
  _PageData(
    title: 'Fitness begins\nat home.',
    subtitle: 'Build a stronger body with simple workouts. No gym, no equipment, just you.',
    hero: _Hero.home,
  ),
  _PageData(
    title: 'Move better.\nFeel stronger.',
    subtitle: 'Follow easy exercises with guided routines designed for your fitness level.',
    hero: _Hero.form,
  ),
  _PageData(
    title: 'Every rep\ncounts.',
    subtitle: 'Stay consistent, build workout streaks and celebrate your personal records.',
    hero: _Hero.streak,
  ),
  _PageData(
    title: 'Your goals.\nYour workout.',
    subtitle: 'Choose your fitness level and get a workout plan that fits your lifestyle.',
    hero: _Hero.level,
  ),
];

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

double _c01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

double _seg(double v, double s, double e, [Curve curve = Curves.easeOutCubic]) {
  if (e <= s) return _c01(v) >= 1 ? 1.0 : 0.0;
  final t = _c01((v - s) / (e - s));
  return curve.transform(t);
}

// Element neeche se upar fade-in hota hai
Widget _rise(double t, Widget child) {
  return Opacity(
    opacity: _c01(t),
    child: Transform.translate(offset: Offset(0, (1 - t) * 16), child: child),
  );
}

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _controller = PageController();

  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 8000),
  )..repeat();

  int _index = 0;

  bool get _isLast => _index == _pages.length - 1;

  void _finish() {
    SettingsStore.onboardingDone.value = true;
    if (AuthService.isSignedIn) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
      return;
    }
    Navigator.of(context).pushReplacement(
      MinimalDepthRoute<void>(builder: (_) => const AuthScreen()),
    );
  }

  void _next() {
    if (_isLast) {
      _finish();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _glow.dispose();
    super.dispose();
  }

  // Chhote phone par 1.0, bade par max 1.2
  double _scale(BuildContext context, double base) {
    final w = MediaQuery.sizeOf(context).width;
    final f = w / 390;
    final factor = f < 1.0 ? 1.0 : (f > 1.2 ? 1.2 : f);
    return base * factor;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: _ambient()),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  children: [
                    _header(),
                    Expanded(child: _pageView()),
                    _footer(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ambient() {
    return AnimatedBuilder(
      animation: Listenable.merge([_glow, _controller]),
      builder: (context, _) {
        final t = _glow.value;
        final page =
            (_controller.hasClients && _controller.position.haveDimensions)
            ? (_controller.page ?? 0)
            : 0.0;

        return Stack(
          children: [
            Positioned(
              top: -120 + math.sin(t * 2 * math.pi) * 20,
              left: -80 + page * 30,
              child: _glowBlob(340, AppColors.accent.withValues(alpha: 0.14)),
            ),
            Positioned(
              bottom: -140 + math.cos(t * 2 * math.pi) * 24,
              right: -100 - page * 30,
              child: _glowBlob(
                380,
                AppColors.accentDeep.withValues(alpha: 0.10),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _glowBlob(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
      child: Row(
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.bolt_rounded,
              color: AppColors.onAccent,
              size: 24,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            AppConstants.appName.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          const Spacer(),
          AnimatedOpacity(
            opacity: _isLast ? 0 : 1,
            duration: const Duration(milliseconds: 250),
            child: IgnorePointer(
              ignoring: _isLast,
              child: TextButton(
                onPressed: _finish,
                child: const Text(
                  'Skip',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pageView() {
    return PageView.builder(
      controller: _controller,
      itemCount: _pages.length,
      onPageChanged: (i) => setState(() => _index = i),
      itemBuilder: (context, i) {
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            var delta = 0.0;
            if (_controller.hasClients && _controller.position.haveDimensions) {
              delta = (_controller.page ?? 0) - i;
            }
            final dist = _c01(delta.abs());

            final m = Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..translateByDouble(-delta * 50, 0.0, 0.0, 1.0)
              ..rotateY(-delta * 0.4)
              ..scaleByDouble(1 - dist * 0.08, 1 - dist * 0.08, 1.0, 1.0);

            return Opacity(
              opacity: 1 - dist * 0.6,
              child: Transform(
                alignment: Alignment.center,
                transform: m,
                child: child,
              ),
            );
          },
          child: _OnboardingPage(
            data: _pages[i],
            active: i == _index,
            scale: _scale,
          ),
        );
      },
    );
  }

  Widget _footer() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _dots(),
          const SizedBox(height: 24),
          PrimaryButton(
            label: _isLast ? 'Get Started' : 'Continue',
            icon: Icons.arrow_forward_rounded,
            onPressed: _next,
          ),
        ],
      ),
    );
  }

  Widget _dots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_pages.length, (i) {
        final active = i == _index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          width: active ? 28 : 6,
          height: 6,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: active ? AppColors.accent : Colors.white12,
            borderRadius: BorderRadius.circular(10),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.4),
                      blurRadius: 10,
                    ),
                  ]
                : null,
          ),
        );
      }),
    );
  }
}

// ---------------------------------------------------------------------------
// One page: hero upar, text neeche
// ---------------------------------------------------------------------------

class _OnboardingPage extends StatefulWidget {
  final _PageData data;
  final bool active;
  final double Function(BuildContext, double) scale;

  const _OnboardingPage({
    required this.data,
    required this.active,
    required this.scale,
  });

  @override
  State<_OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<_OnboardingPage>
    with TickerProviderStateMixin {
  late final AnimationController _entry = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5000),
  )..repeat();

  @override
  void initState() {
    super.initState();
    if (widget.active) _entry.forward();
  }

  @override
  void didUpdateWidget(covariant _OnboardingPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _entry.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entry.dispose();
    _loop.dispose();
    super.dispose();
  }

  Widget _hero(double size, double e, double l) {
    final w = size * 0.92;
    switch (widget.data.hero) {
      case _Hero.home:
        return _HomeCard(e: e, l: l, width: w);
      case _Hero.form:
        return _FormCard(e: e, l: l, width: w);
      case _Hero.streak:
        return _StreakCard(e: e, l: l, width: w);
      case _Hero.level:
        return _LevelCard(e: e, l: l, width: w);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    double s(double b) => widget.scale(context, b);

    final rawHero = widget.scale(context, 300);
    final heroSize = rawHero < 240 ? 240.0 : (rawHero > 380 ? 380.0 : rawHero);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: AnimatedBuilder(
        animation: Listenable.merge([_entry, _loop]),
        builder: (context, _) {
          final e = _entry.value;
          final l = _loop.value;

          return Column(
            children: [
              Expanded(
                flex: 6,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _hero(heroSize, e, l),
                  ),
                ),
              ),
              Expanded(
                flex: 4,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(height: s(16)),
                    _CharReveal(
                      text: data.title,
                      t: _seg(e, 0.15, 0.7, Curves.linear),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: s(34),
                        height: 1.12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                      ),
                    ),
                    SizedBox(height: s(14)),
                    _rise(
                      _seg(e, 0.35, 0.85),
                      Text(
                        data.subtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: s(14),
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Title: har letter alag delay se upar aata hai
// ---------------------------------------------------------------------------

class _CharReveal extends StatelessWidget {
  final String text;
  final TextStyle style;
  final double t;

  const _CharReveal({required this.text, required this.style, required this.t});

  @override
  Widget build(BuildContext context) {
    final n = text.length;
    final spans = <InlineSpan>[];

    for (var i = 0; i < n; i++) {
      final ch = text[i];
      if (ch == '\n') {
        spans.add(TextSpan(text: '\n', style: style));
        continue;
      }
      final local = _c01((t * (n + 12) - i) / 12);
      final e = Curves.easeOutCubic.transform(local);
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Opacity(
            opacity: e,
            child: Transform.translate(
              offset: Offset(0, (1 - e) * 26),
              child: Text(ch, style: style),
            ),
          ),
        ),
      );
    }

    return Text.rich(TextSpan(children: spans), textAlign: TextAlign.center);
  }
}

// ---------------------------------------------------------------------------
// Shared 3D card engine
// ---------------------------------------------------------------------------

class _Tilt3D extends StatelessWidget {
  final double e;
  final double l;
  final double width;
  final Widget child;

  const _Tilt3D({
    required this.e,
    required this.l,
    required this.width,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final ry = math.sin(l * 2 * math.pi) * 0.3;
    final rx = math.cos(l * 2 * math.pi) * 0.1;
    final m = Matrix4.identity()
      ..setEntry(3, 2, 0.001)
      ..rotateX(rx)
      ..rotateY(ry);

    final t = _seg(e, 0.0, 0.6, Curves.easeOutBack);
    final sweep = _c01(l * 1.4 - 0.2);

    return Opacity(
      opacity: _seg(e, 0.0, 0.4),
      child: Transform.scale(
        scale: 0.9 + 0.1 * t,
        child: Transform(
          alignment: Alignment.center,
          transform: m,
          child: SizedBox(
            width: width,
            child: ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (rect) => LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.transparent,
                  Colors.white.withValues(alpha: 0.16),
                  Colors.transparent,
                ],
                stops: [_c01(sweep - 0.15), sweep, _c01(sweep + 0.15)],
              ).createShader(rect),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _CardShell extends StatelessWidget {
  final Widget child;

  const _CardShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 30,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _IconTile extends StatelessWidget {
  final IconData icon;
  final double size;

  const _IconTile({required this.icon, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.accent, AppColors.accentDeep],
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(icon, size: size * 0.5, color: AppColors.onAccent),
    );
  }
}

// ---------------------------------------------------------------------------
// Page 1: Home workout card
// ---------------------------------------------------------------------------

class _HomeCard extends StatelessWidget {
  final double e;
  final double l;
  final double width;

  const _HomeCard({required this.e, required this.l, required this.width});

  static const List<(String, _Pose)> _moves = [
    ('Push-ups', _Pose.pushup),
    ('Squats', _Pose.squat),
    ('Plank', _Pose.plank),
  ];

  @override
  Widget build(BuildContext context) {
    return _Tilt3D(
      e: e,
      l: l,
      width: width,
      child: _CardShell(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const _IconTile(icon: Icons.home_rounded, size: 44),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "TODAY'S WORKOUT",
                        style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Full body, at home',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  '15',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 64,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
                const SizedBox(width: 6),
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'min',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'NO GEAR',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                for (var i = 0; i < _moves.length; i++) ...[
                  Expanded(
                    child: _rise(
                      _seg(e, 0.35 + i * 0.1, 0.8 + i * 0.1),
                      _MiniMove(pose: _moves[i].$2, label: _moves[i].$1),
                    ),
                  ),
                  if (i < _moves.length - 1) const SizedBox(width: 8),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniMove extends StatelessWidget {
  final _Pose pose;
  final String label;

  const _MiniMove({required this.pose, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _PoseIcon(pose: pose, size: 56),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// Exercise animation: Lottie JSON loop mein chalti hai.
// File na mile to gradient fallback icon dikhta hai (crash nahi hota).
class _PoseIcon extends StatelessWidget {
  final _Pose pose;
  final double size;

  const _PoseIcon({required this.pose, required this.size});

  String get _asset {
    switch (pose) {
      case _Pose.pushup:
        return 'assets/lottie/PushUps.json';
      case _Pose.squat:
        return 'assets/lottie/Squat.json';
      case _Pose.plank:
        return 'assets/lottie/Plank.json';
    }
  }

  IconData get _fallbackIcon {
    switch (pose) {
      case _Pose.pushup:
        return Icons.accessibility_new_rounded;
      case _Pose.squat:
        return Icons.directions_run_rounded;
      case _Pose.plank:
        return Icons.self_improvement_rounded;
    }
  }

  Widget _fallback() {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.accent, AppColors.accentDeep],
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(_fallbackIcon, size: size * 0.5, color: AppColors.onAccent),
    );
  }

  @override
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: size,
        height: size,
        color: Colors.white,
        child: Lottie.asset(
          _asset,
          fit: BoxFit.contain,
          repeat: true,
          errorBuilder: (context, error, stackTrace) => _fallback(),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Page 2: Form guide card
// ---------------------------------------------------------------------------

class _FormCard extends StatelessWidget {
  final double e;
  final double l;
  final double width;

  const _FormCard({required this.e, required this.l, required this.width});

  @override
  Widget build(BuildContext context) {
    return _Tilt3D(
      e: e,
      l: l,
      width: width,
      child: _CardShell(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const _IconTile(
                  icon: Icons.accessibility_new_rounded,
                  size: 44,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PUSH-UP FORM',
                        style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Step by step',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            _Step(n: 1, text: 'Hands under shoulders', t: _seg(e, 0.3, 0.55)),
            const SizedBox(height: 14),
            _Step(
              n: 2,
              text: 'Lower chest to the floor',
              t: _seg(e, 0.45, 0.7),
            ),
            const SizedBox(height: 14),
            _Step(
              n: 3,
              text: 'Push back up, breathe out',
              t: _seg(e, 0.6, 0.85),
            ),
            const SizedBox(height: 20),
            _rise(
              _seg(e, 0.75, 1.0),
              const Row(
                children: [
                  Icon(
                    Icons.lightbulb_rounded,
                    color: AppColors.accent,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Keep your core tight the whole time',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final int n;
  final String text;
  final double t;

  const _Step({required this.n, required this.text, required this.t});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Color.lerp(AppColors.surface, AppColors.accent, t),
            shape: BoxShape.circle,
          ),
          child: Text(
            '$n',
            style: TextStyle(
              color: Color.lerp(AppColors.textMuted, AppColors.onAccent, t),
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _rise(
            t,
            Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Page 3: Streak card
// ---------------------------------------------------------------------------

class _StreakCard extends StatelessWidget {
  final double e;
  final double l;
  final double width;

  const _StreakCard({required this.e, required this.l, required this.width});

  @override
  Widget build(BuildContext context) {
    return _Tilt3D(
      e: e,
      l: l,
      width: width,
      child: _CardShell(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.local_fire_department_rounded,
                    color: AppColors.onAccent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'STREAK',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              '${(5 * _seg(e, 0.2, 0.8)).round()}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 92,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'days in a row',
              style: TextStyle(color: AppColors.textMuted, fontSize: 15),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                for (var i = 0; i < 7; i++) ...[
                  Expanded(
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: i < 5
                            ? AppColors.accent.withValues(
                                alpha: _seg(e, 0.3 + i * 0.07, 0.5 + i * 0.07),
                              )
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  if (i < 6) const SizedBox(width: 6),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Page 4: Level card
// ---------------------------------------------------------------------------

class _LevelCard extends StatelessWidget {
  final double e;
  final double l;
  final double width;

  const _LevelCard({required this.e, required this.l, required this.width});

  static const List<(String, double)> _levels = [
    ('Beginner', 0.4),
    ('Regular', 0.7),
    ('Strong', 1.0),
  ];

  @override
  Widget build(BuildContext context) {
    final active = (l * 3).floor() % 3;

    return _Tilt3D(
      e: e,
      l: l,
      width: width,
      child: _CardShell(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const _IconTile(icon: Icons.tune_rounded, size: 44),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'YOUR LEVEL',
                        style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Pick what fits you',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            for (var i = 0; i < _levels.length; i++) ...[
              _rise(
                _seg(e, 0.2 + i * 0.12, 0.7 + i * 0.12),
                _LevelRow(
                  name: _levels[i].$1,
                  value:
                      _levels[i].$2 * _seg(e, 0.4 + i * 0.12, 0.9 + i * 0.12),
                  active: i == active,
                ),
              ),
              if (i < _levels.length - 1) const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
  }
}

class _LevelRow extends StatelessWidget {
  final String name;
  final double value;
  final bool active;

  const _LevelRow({
    required this.name,
    required this.value,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                color: active ? Colors.white : AppColors.textMuted,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
              child: Text(name),
            ),
            const Spacer(),
            AnimatedOpacity(
              opacity: active ? 1 : 0,
              duration: const Duration(milliseconds: 250),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.accent,
                size: 18,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 8,
            backgroundColor: AppColors.surface,
            color: active
                ? AppColors.accent
                : AppColors.accent.withValues(alpha: 0.35),
          ),
        ),
      ],
    );
  }
}
