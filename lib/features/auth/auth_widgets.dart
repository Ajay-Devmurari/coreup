import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/auth_validator.dart';

/// Soft floating orb background matching CoreUp's Splash aesthetic.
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
    duration: const Duration(seconds: 8),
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

    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedBuilder(
          animation: _loop,
          builder: (context, _) {
            final t = _loop.value;
            final dx = math.sin(t * math.pi * 2) * 26;
            final dy = math.cos(t * math.pi * 2) * 18;
            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  top: -90 + dy,
                  right: -60 + dx,
                  child: Container(
                    width: 300,
                    height: 300,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          p.orb.withValues(alpha: isDark ? 0.24 : 0.20),
                          p.orb.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -110 - dy,
                  left: -70 - dx * 0.7,
                  child: Container(
                    width: 320,
                    height: 320,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          p.accent.withValues(alpha: isDark ? 0.14 : 0.12),
                          p.accent.withValues(alpha: 0),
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

class AnimatedAuthField extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final bool isPassword;
  final bool hasError;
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
    this.hasError = false,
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

  void _onFocus() {
    if (mounted) setState(() => _focused = _focus.hasFocus);
  }

  @override
  void initState() {
    super.initState();
    _focused = _focus.hasFocus;
    _focus.addListener(_onFocus);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    const danger = Color(0xFFE5484D);
    final hasError = widget.hasError;
    final borderColor = hasError ? danger : (_focused ? p.accent : p.track);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: _focused ? p.surface : p.surfaceHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor,
          width: hasError || _focused ? 1.5 : 1,
        ),
        boxShadow: _focused
            ? [
                BoxShadow(
                  color: (hasError ? danger : p.accent).withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : const [],
      ),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Icon(
              widget.icon,
              key: ValueKey<String>('${_focused}_$hasError'),
              size: 19,
              color: hasError ? danger : (_focused ? p.accent : p.textMuted),
            ),
          ),
          const SizedBox(width: 11),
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
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              cursorColor: p.accent,
              decoration: InputDecoration(
                hintText: widget.hint,
                hintStyle: TextStyle(color: p.textMuted, fontSize: 13),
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
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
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
    );
  }
}

class PasswordStrengthBar extends StatelessWidget {
  final String password;

  const PasswordStrengthBar({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final st = AuthValidator.passwordStrength(password);
    if (st.level == 0) return const SizedBox.shrink();

    final color = switch (st.level) {
      1 => const Color(0xFFE5484D),
      2 => const Color(0xFFF59E0B),
      _ => const Color(0xFF22C55E),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 2),
      child: Row(
        children: [
          for (var i = 1; i <= 3; i++) ...[
            if (i > 1) const SizedBox(width: 6),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 4,
                decoration: BoxDecoration(
                  color: i <= st.level ? color : p.track,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
          const SizedBox(width: 10),
          Text(
            st.label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

enum ButtonPhase { idle, loading, success }

class MorphActionButton extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final p = context.pal;
    final busy = phase != ButtonPhase.idle;

    return PressScale(
      scale: 0.96,
      onTap: busy ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: phase == ButtonPhase.success
              ? const Color(0xFF22C55E)
              : p.accent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, anim) => ScaleTransition(
            scale: anim,
            child: FadeTransition(opacity: anim, child: child),
          ),
          child: switch (phase) {
            ButtonPhase.idle => Text(
                label,
                key: ValueKey<String>('idle_$label'),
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
    // Red top
    canvas.drawArc(rect, -2.55, 1.95, false, arcPaint(const Color(0xFFEA4335)));
    // Yellow left
    canvas.drawArc(rect, 2.35, 1.38, false, arcPaint(const Color(0xFFFBBC05)));
    // Green bottom
    canvas.drawArc(rect, 0.72, 1.63, false, arcPaint(const Color(0xFF34A853)));
    // Blue right + bar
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

/// Top-floating animated glass toast for Auth & OTP screens so errors never
/// stretch the form or hide behind the keyboard.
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
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.28),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                        BoxShadow(
                          color: tone.withValues(alpha: 0.14),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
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
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: tone.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  widget.isError
                                      ? Icons.error_outline_rounded
                                      : Icons.check_circle_outline_rounded,
                                  color: tone,
                                  size: 18,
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
                              widthFactor: (1 - _progress.value).clamp(0.0, 1.0),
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
