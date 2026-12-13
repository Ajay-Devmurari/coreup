import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/auth_validator.dart';

/// Captures a snapshot of a [RepaintBoundary] and performs an iOS-style
/// depth push/pop transition when switching between Auth pages/steps.
class DepthPushController {
  final GlobalKey boundaryKey = GlobalKey();
  final ValueNotifier<({ui.Image image, bool forward})?> transition =
      ValueNotifier<({ui.Image image, bool forward})?>(null);
  bool _capturing = false;

  Future<void> trigger({
    required bool forward,
    required VoidCallback applyChange,
  }) async {
    if (_capturing) {
      applyChange();
      return;
    }
    _capturing = true;
    ui.Image? snap;
    try {
      final ctx = boundaryKey.currentContext;
      final boundary = ctx?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null && boundary.hasSize) {
        final dpr = View.of(ctx!).devicePixelRatio.clamp(1.0, 2.0);
        snap = await boundary.toImage(pixelRatio: dpr);
      }
    } catch (_) {
      snap = null;
    } finally {
      _capturing = false;
    }
    applyChange();
    if (snap != null) {
      transition.value?.image.dispose();
      transition.value = (image: snap, forward: forward);
    }
  }

  void dispose() {
    transition.value?.image.dispose();
    transition.value = null;
    transition.dispose();
  }
}

class DepthPushLayer extends StatefulWidget {
  final DepthPushController controller;
  final Widget child;

  const DepthPushLayer({
    super.key,
    required this.controller,
    required this.child,
  });

  @override
  State<DepthPushLayer> createState() => _DepthPushLayerState();
}

class _DepthPushLayerState extends State<DepthPushLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  ui.Image? _image;
  bool _forward = true;

  @override
  void initState() {
    super.initState();
    widget.controller.transition.addListener(_onTrigger);
  }

  @override
  void didUpdateWidget(covariant DepthPushLayer old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.transition.removeListener(_onTrigger);
      widget.controller.transition.addListener(_onTrigger);
    }
  }

  @override
  void dispose() {
    widget.controller.transition.removeListener(_onTrigger);
    _c.dispose();
    _image?.dispose();
    super.dispose();
  }

  void _onTrigger() {
    final next = widget.controller.transition.value;
    if (next == null) return;
    _image?.dispose();
    _image = next.image;
    _forward = next.forward;
    _c.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      _image?.dispose();
      _image = null;
      widget.controller.transition.value = null;
      setState(() {});
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final img = _image;
    final live = RepaintBoundary(
      key: widget.controller.boundaryKey,
      child: widget.child,
    );

    if (img == null) return live;

    return Container(
      color: p.background,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, liveChild) {
          final t = const Cubic(0.22, 1.0, 0.36, 1.0).transform(_c.value);

          if (_forward) {
            // Old page splits horizontally from center outward, revealing the new page rising forward.
            final underScale = 0.93 + 0.07 * t;
            final underOpacity = (0.35 + 0.65 * t).clamp(0.0, 1.0);
            return Stack(
              fit: StackFit.expand,
              children: [
                Opacity(
                  opacity: underOpacity,
                  child: Transform.scale(scale: underScale, child: liveChild),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: _SplitShutterPainter(
                        image: img,
                        t: t,
                        seamColor: p.accent,
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          // Reverse: top & bottom shutters close inward cleanly to reveal previous page.
          final backScale = 1.0 - 0.06 * t;
          final backOpacity = (1.0 - 0.55 * t).clamp(0.0, 1.0);
          return Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: Opacity(
                  opacity: backOpacity,
                  child: Transform.scale(
                    scale: backScale,
                    child: RawImage(image: img, fit: BoxFit.fill),
                  ),
                ),
              ),
              ClipPath(
                clipper: _InwardShutterClipper(t),
                child: liveChild,
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _ShutterSeamPainter(
                      t: t,
                      inward: true,
                      seamColor: p.accent,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        child: live,
      ),
    );
  }
}

class _SplitShutterPainter extends CustomPainter {
  final ui.Image image;
  final double t;
  final Color seamColor;

  const _SplitShutterPainter({
    required this.image,
    required this.t,
    required this.seamColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final halfH = h / 2;
    final dy = halfH * t;
    final iw = image.width.toDouble();
    final ih = image.height.toDouble();
    final halfIh = ih / 2;

    // Top shutter sliding up
    final topY = halfH - dy;
    canvas.save();
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, iw, halfIh),
      Rect.fromLTWH(0, -dy, w, halfH),
      Paint(),
    );
    canvas.restore();

    // Bottom shutter sliding down
    final botY = halfH + dy;
    canvas.save();
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, halfIh, iw, halfIh),
      Rect.fromLTWH(0, botY, w, halfH),
      Paint(),
    );
    canvas.restore();

    final fade = math.sin(t * math.pi).clamp(0.0, 1.0);
    if (fade > 0.01) {
      final linePaint = Paint()
        ..color = seamColor.withValues(alpha: 0.30 * fade)
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(0, topY), Offset(w, topY), linePaint);
      canvas.drawLine(Offset(0, botY), Offset(w, botY), linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SplitShutterPainter old) =>
      old.t != t || old.seamColor != seamColor || !identical(old.image, image);
}

class _ShutterSeamPainter extends CustomPainter {
  final double t;
  final bool inward;
  final Color seamColor;

  const _ShutterSeamPainter({
    required this.t,
    required this.inward,
    required this.seamColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fade = math.sin(t * math.pi).clamp(0.0, 1.0);
    if (fade <= 0.01) return;
    final halfH = size.height / 2;
    final y1 = inward ? halfH * t : halfH * (1 - t);
    final y2 = size.height - y1;
    final linePaint = Paint()
      ..color = seamColor.withValues(alpha: 0.32 * fade)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(0, y1), Offset(size.width, y1), linePaint);
    canvas.drawLine(Offset(0, y2), Offset(size.width, y2), linePaint);
  }

  @override
  bool shouldRepaint(covariant _ShutterSeamPainter old) =>
      old.t != t || old.inward != inward || old.seamColor != seamColor;
}

class _InwardShutterClipper extends CustomClipper<Path> {
  final double t;

  const _InwardShutterClipper(this.t);

  @override
  Path getClip(Size size) {
    final band = (size.height / 2) * t;
    return Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, band))
      ..addRect(Rect.fromLTWH(0, size.height - band, size.width, band));
  }

  @override
  bool shouldReclip(covariant _InwardShutterClipper old) => old.t != t;
}

class _CenterApertureClipper extends CustomClipper<Path> {
  final double t;

  const _CenterApertureClipper(this.t);

  @override
  Path getClip(Size size) {
    final half = (size.height / 2) * t;
    final cy = size.height / 2;
    return Path()
      ..addRect(Rect.fromLTRB(0, cy - half, size.width, cy + half));
  }

  @override
  bool shouldReclip(covariant _CenterApertureClipper old) => old.t != t;
}

/// Center-aperture split-shutter route between AuthScreen and OtpVerifyScreen.
class MinimalDepthRoute<T> extends PageRouteBuilder<T> {
  MinimalDepthRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 480),
          reverseTransitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (context, _, _) => builder(context),
          transitionsBuilder: (context, anim, _, child) {
            final curved = CurvedAnimation(
              parent: anim,
              curve: const Cubic(0.22, 1.0, 0.36, 1.0),
              reverseCurve: Curves.easeInCubic,
            );
            return AnimatedBuilder(
              animation: curved,
              child: FadeTransition(
                opacity: Tween<double>(begin: 0.4, end: 1.0).animate(curved),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
                  child: child,
                ),
              ),
              builder: (context, built) => ClipPath(
                clipper: _CenterApertureClipper(curved.value),
                child: built,
              ),
            );
          },
        );
}

/// Subtle, monochrome ambient glow backdrop matching CoreUp's Splash aesthetic.
class AnimatedAuthBackdrop extends StatefulWidget {
  final Widget child;

  const AnimatedAuthBackdrop({super.key, required this.child});

  @override
  State<AnimatedAuthBackdrop> createState() => _AnimatedAuthBackdropState();
}

class _AnimatedAuthBackdropState extends State<AnimatedAuthBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ColoredBox(
      color: p.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _loop,
            builder: (context, _) {
              final t = _loop.value;
              final dx = math.sin(t * math.pi * 2) * 20;
              final dy = math.cos(t * math.pi * 2) * 14;
              return Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: -110 + dy,
                    right: -70 + dx,
                    child: Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            p.orb.withValues(alpha: isDark ? 0.14 : 0.18),
                            p.orb.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -130 - dy,
                    left: -80 - dx * 0.7,
                    child: Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            p.orb.withValues(alpha: isDark ? 0.08 : 0.12),
                            p.orb.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          widget.child,
        ],
      ),
    );
  }
}

/// Triggers a crisp damped horizontal shake when [trigger] increments.
class ShakeBox extends StatefulWidget {
  final int trigger;
  final Widget child;

  const ShakeBox({super.key, required this.trigger, required this.child});

  @override
  State<ShakeBox> createState() => _ShakeBoxState();
}

class _ShakeBoxState extends State<ShakeBox> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void didUpdateWidget(covariant ShakeBox old) {
    super.didUpdateWidget(old);
    if (widget.trigger != old.trigger && widget.trigger > 0) {
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final t = _ctrl.value;
        final offset = _ctrl.isAnimating
            ? math.sin(t * math.pi * 6) * (1 - t) * 10
            : 0.0;
        return Transform.translate(offset: Offset(offset, 0), child: child);
      },
      child: widget.child,
    );
  }
}

/// Minimal monochrome input pill with focus lift and smooth icon emphasis.
class AnimatedAuthField extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final bool isPassword;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const AnimatedAuthField({
    super.key,
    required this.controller,
    this.focusNode,
    required this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.isPassword = false,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  State<AnimatedAuthField> createState() => _AnimatedAuthFieldState();
}

class _AnimatedAuthFieldState extends State<AnimatedAuthField> {
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  bool _focused = false;
  bool _obscure = true;
  bool _hasText = false;

  void _onFocus() {
    if (mounted) setState(() => _focused = _focus.hasFocus);
  }

  void _onText() {
    final next = widget.controller.text.isNotEmpty;
    if (next != _hasText && mounted) setState(() => _hasText = next);
  }

  @override
  void initState() {
    super.initState();
    _focused = _focus.hasFocus;
    _hasText = widget.controller.text.isNotEmpty;
    _focus.addListener(_onFocus);
    widget.controller.addListener(_onText);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    widget.controller.removeListener(_onText);
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return AnimatedScale(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      scale: _focused ? 1.012 : 1.0,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          color: _focused ? p.surface : p.surfaceHigh.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _focused ? p.accent : p.track,
            width: _focused ? 1.4 : 1.0,
          ),
          boxShadow: _focused
              ? [
                  BoxShadow(
                    color: p.accent.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : const [],
        ),
        child: Row(
          children: [
            AnimatedScale(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              scale: _focused ? 1.1 : 1.0,
              child: Icon(
                widget.icon,
                size: 18,
                color: (_focused || _hasText) ? p.accent : p.textMuted,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                keyboardType: widget.keyboardType,
                textInputAction: widget.textInputAction,
                obscureText: widget.isPassword && _obscure,
                autofillHints: widget.autofillHints,
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
                cursorColor: p.accent,
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: TextStyle(color: p.textMuted, fontSize: 13.5),
                  border: InputBorder.none,
                ),
              ),
            ),
            if (widget.isPassword)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _obscure = !_obscure),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (child, anim) => RotationTransition(
                      turns: Tween<double>(begin: 0.9, end: 1.0).animate(anim),
                      child: ScaleTransition(scale: anim, child: child),
                    ),
                    child: Icon(
                      _obscure
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      key: ValueKey<bool>(_obscure),
                      size: 18,
                      color: p.textMuted,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Slim monochrome-plus-status password strength meter.
class PasswordStrengthBar extends StatelessWidget {
  final String password;

  const PasswordStrengthBar({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final st = AuthValidator.passwordStrength(password);

    final color = switch (st.level) {
      1 => const Color(0xFFE5484D),
      2 => const Color(0xFFF59E0B),
      _ => const Color(0xFF22C55E),
    };

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: st.level == 0
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 2),
              child: Row(
                children: [
                  for (var i = 1; i <= 3; i++) ...[
                    if (i > 1) const SizedBox(width: 6),
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: i <= st.level ? color : p.track,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 10),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Text(
                      st.label,
                      key: ValueKey<String>(st.label),
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

enum ButtonPhase { idle, loading, success }

class MorphActionButton extends StatefulWidget {
  final String label;
  final ButtonPhase phase;
  final VoidCallback onTap;

  const MorphActionButton({
    super.key,
    required this.label,
    required this.phase,
    required this.onTap,
  });

  @override
  State<MorphActionButton> createState() => _MorphActionButtonState();
}

class _MorphActionButtonState extends State<MorphActionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..repeat();

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final busy = widget.phase != ButtonPhase.idle;

    return PressScale(
      scale: 0.97,
      onTap: busy ? null : widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        height: 54,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: widget.phase == ButtonPhase.success
              ? const Color(0xFF22C55E)
              : p.accent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (widget.phase == ButtonPhase.idle)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _shimmer,
                    builder: (context, _) {
                      final x = -1.3 + 2.6 * _shimmer.value;
                      return FractionallySizedBox(
                        widthFactor: 0.4,
                        alignment: Alignment(x, 0),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                p.onAccent.withValues(alpha: 0),
                                p.onAccent.withValues(alpha: 0.08),
                                p.onAccent.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) => ScaleTransition(
                scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: switch (widget.phase) {
                ButtonPhase.idle => Text(
                    widget.label,
                    key: ValueKey<String>('idle_${widget.label}'),
                    style: TextStyle(
                      color: p.onAccent,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ButtonPhase.loading => SizedBox(
                    key: const ValueKey<String>('loading'),
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: p.onAccent,
                    ),
                  ),
                ButtonPhase.success => const Icon(
                    Icons.check_rounded,
                    key: ValueKey<String>('success'),
                    color: Colors.white,
                    size: 26,
                  ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class GoogleMark extends StatelessWidget {
  final double size;

  const GoogleMark({super.key, this.size = 18});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GoogleMarkPainter(),
    );
  }
}

class _GoogleMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.42;
    final sw = size.width * 0.2;

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.butt;

    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawArc(rect, -2.55, 1.95, false, arcPaint(const Color(0xFFEA4335)));
    canvas.drawArc(rect, 2.35, 1.38, false, arcPaint(const Color(0xFFFBBC05)));
    canvas.drawArc(rect, 0.72, 1.63, false, arcPaint(const Color(0xFF34A853)));
    canvas.drawArc(rect, -0.1, 0.85, false, arcPaint(const Color(0xFF4285F4)));
    canvas.drawLine(
      Offset(c.dx, c.dy),
      Offset(c.dx + r + sw * 0.42, c.dy),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = sw
        ..strokeCap = StrokeCap.butt,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

OverlayEntry? _activeAuthToast;

void dismissAuthToast() {
  final prev = _activeAuthToast;
  _activeAuthToast = null;
  if (prev != null && prev.mounted) prev.remove();
}

/// Bottom-floating animated toast (slides cleanly above keyboard when open).
void showAuthToast(
  BuildContext context, {
  required String message,
  bool isError = true,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  dismissAuthToast();

  final duration = Duration(milliseconds: actionLabel != null ? 4800 : 3200);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => _AuthToastBanner(
      message: message,
      isError: isError,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
      onDone: () {
        if (_activeAuthToast == entry) _activeAuthToast = null;
        if (entry.mounted) entry.remove();
      },
    ),
  );
  _activeAuthToast = entry;
  overlay.insert(entry);
}

class _AuthToastBanner extends StatefulWidget {
  final String message;
  final bool isError;
  final Duration duration;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onDone;

  const _AuthToastBanner({
    required this.message,
    required this.isError,
    required this.duration,
    required this.onDone,
    this.actionLabel,
    this.onAction,
  });

  @override
  State<_AuthToastBanner> createState() => _AuthToastBannerState();
}

class _AuthToastBannerState extends State<_AuthToastBanner>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
    reverseDuration: const Duration(milliseconds: 220),
  );

  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _enter.forward();
    _progress.forward().whenComplete(_dismiss);
  }

  Future<void> _dismiss() async {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    _progress.stop();
    await _enter.reverse();
    if (mounted) widget.onDone();
  }

  @override
  void dispose() {
    _enter.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bottom = math.max(
          MediaQuery.viewInsetsOf(context).bottom,
          MediaQuery.paddingOf(context).bottom,
        ) +
        14;
    final tone = widget.isError
        ? const Color(0xFFE5484D)
        : const Color(0xFF22C55E);

    final slide = Tween<Offset>(
      begin: const Offset(0, 1.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _enter,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeInCubic,
    ));

    final scale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic),
    );

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      bottom: bottom,
      left: 16,
      right: 16,
      child: Material(
        color: Colors.transparent,
        child: SlideTransition(
          position: slide,
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _enter, curve: Curves.easeOut),
            child: ScaleTransition(
              scale: scale,
              child: GestureDetector(
                onTap: _dismiss,
                onVerticalDragEnd: (d) {
                  if ((d.primaryVelocity ?? 0) > 150) _dismiss();
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: tone.withValues(alpha: 0.36),
                        width: 1.1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.28),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
                          child: Row(
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: tone.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Icon(
                                  widget.isError
                                      ? Icons.error_outline_rounded
                                      : Icons.check_circle_outline_rounded,
                                  color: tone,
                                  size: 17,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  widget.message,
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                              if (widget.actionLabel != null &&
                                  widget.onAction != null) ...[
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () {
                                    final cb = widget.onAction!;
                                    _dismiss();
                                    cb();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.accent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      widget.actionLabel!,
                                      style: TextStyle(
                                        color: p.onAccent,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        AnimatedBuilder(
                          animation: _progress,
                          builder: (_, _) => Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor:
                                  (1 - _progress.value).clamp(0.0, 1.0),
                              child: Container(
                                height: 2.5,
                                color: tone.withValues(alpha: 0.7),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
