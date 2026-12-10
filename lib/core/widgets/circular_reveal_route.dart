import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Tap position se circular reveal animation ke saath naya screen kholta hai.
class CircularRevealRoute<T> extends PageRouteBuilder<T> {
  CircularRevealRoute({
    required WidgetBuilder builder,
    Offset? origin,
    Duration duration = const Duration(milliseconds: 480),
  }) : super(
          transitionDuration: duration,
          reverseTransitionDuration: const Duration(milliseconds: 380),
          pageBuilder: (context, _, _) => builder(context),
          transitionsBuilder: (context, anim, _, child) {
            final curved = CurvedAnimation(
              parent: anim,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return AnimatedBuilder(
              animation: curved,
              child: FadeTransition(
                opacity: Tween<double>(begin: 0.35, end: 1.0).animate(curved),
                child: child,
              ),
              builder: (context, builtChild) => ClipPath(
                clipper: _CircleRevealClipper(
                  fraction: curved.value,
                  origin: origin,
                ),
                child: builtChild,
              ),
            );
          },
        );
}

class _CircleRevealClipper extends CustomClipper<Path> {
  final double fraction;
  final Offset? origin;

  const _CircleRevealClipper({required this.fraction, this.origin});

  @override
  Path getClip(Size size) {
    final center = origin ?? Offset(size.width / 2, size.height / 2);
    final maxR = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ].map((c) => (c - center).distance).reduce(math.max);

    return Path()
      ..addOval(Rect.fromCircle(center: center, radius: maxR * fraction));
  }

  @override
  bool shouldReclip(covariant _CircleRevealClipper old) =>
      old.fraction != fraction || old.origin != origin;
}
