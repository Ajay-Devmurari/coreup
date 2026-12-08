import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ThemeRevealOverlay extends StatefulWidget {
  const ThemeRevealOverlay({super.key});

  @override
  State<ThemeRevealOverlay> createState() => _ThemeRevealOverlayState();
}

class _ThemeRevealOverlayState extends State<ThemeRevealOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  ui.Image? _image;
  Offset _origin = Offset.zero;

  @override
  void initState() {
    super.initState();
    AppThemeController.reveal.addListener(_onReveal);
  }

  @override
  void dispose() {
    AppThemeController.reveal.removeListener(_onReveal);
    _c.dispose();
    _image?.dispose();
    super.dispose();
  }

  void _onReveal() {
    final r = AppThemeController.reveal.value;
    if (r == null) return;

    _image?.dispose();
    _image = r.image;
    _origin = r.origin;

    _c.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      _image?.dispose();
      _image = null;
      AppThemeController.reveal.value = null;
      setState(() {});
    });

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final img = _image;
    if (img == null) return const SizedBox.shrink();

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _RevealPainter(
            image: img,
            origin: _origin,
            t: Curves.easeInOutCubic.transform(_c.value),
          ),
        ),
      ),
    );
  }
}

class _RevealPainter extends CustomPainter {
  final ui.Image image;
  final Offset origin;
  final double t;

  const _RevealPainter({
    required this.image,
    required this.origin,
    required this.t,
  });

  double _maxDistance(Size s) {
    final corners = [
      Offset.zero,
      Offset(s.width, 0),
      Offset(0, s.height),
      Offset(s.width, s.height),
    ];
    return corners.map((c) => (c - origin).distance).reduce(math.max);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final full = Offset.zero & size;
    final radius = _maxDistance(size) * t;

    // Purana screen sirf circle ke BAHAR dikhta hai
    final outside = Path.combine(
      PathOperation.difference,
      Path()..addRect(full),
      Path()..addOval(Rect.fromCircle(center: origin, radius: radius)),
    );

    canvas.save();
    canvas.clipPath(outside);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      full,
      Paint(),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RevealPainter old) =>
      old.t != t || !identical(old.image, image);
}