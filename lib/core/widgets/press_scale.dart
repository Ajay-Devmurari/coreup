import 'package:flutter/material.dart';

/// Tap-down par halka sa scale-down aur release par spring back feedback deta hai.
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final ValueChanged<TapUpDetails>? onTapUp;
  final double scale;
  final HitTestBehavior behavior;

  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.onTapUp,
    this.scale = 0.96,
    this.behavior = HitTestBehavior.deferToChild,
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  bool get _enabled => widget.onTap != null || widget.onTapUp != null;

  void _setPressed(bool v) {
    if (_pressed == v || !mounted) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: widget.behavior,
      onTapDown: _enabled ? (_) => _setPressed(true) : null,
      onTapUp: _enabled
          ? (d) {
              _setPressed(false);
              widget.onTapUp?.call(d);
            }
          : null,
      onTapCancel: _enabled ? () => _setPressed(false) : null,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: Duration(milliseconds: _pressed ? 90 : 180),
        curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}
