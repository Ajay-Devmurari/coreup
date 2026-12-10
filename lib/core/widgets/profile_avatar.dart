import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../data/profile_store.dart';
import '../theme/app_theme.dart';

/// User ka circular avatar (saved photo ya initial letter).
class ProfileAvatar extends StatefulWidget {
  final UserProfile profile;
  final double size;
  final double fontSize;
  final double radius;

  const ProfileAvatar({
    super.key,
    required this.profile,
    required this.size,
    this.fontSize = 18,
    double? radius,
  }) : radius = radius ?? size / 2;

  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void didUpdateWidget(covariant ProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.avatarBase64 != widget.profile.avatarBase64) {
      _decode();
    }
  }

  void _decode() {
    final raw = widget.profile.avatarBase64;
    if (raw == null || raw.isEmpty) {
      _bytes = null;
      return;
    }
    try {
      _bytes = base64Decode(raw);
    } catch (_) {
      _bytes = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final name = widget.profile.name.trim();
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();
    final bytes = _bytes;

    return Container(
      width: widget.size,
      height: widget.size,
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: BorderRadius.circular(widget.radius),
      ),
      child: bytes != null
          ? Image.memory(
              bytes,
              width: widget.size,
              height: widget.size,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => _initialText(p, initial),
            )
          : _initialText(p, initial),
    );
  }

  Widget _initialText(AppPalette p, String initial) {
    return Text(
      initial,
      style: TextStyle(
        color: p.textPrimary,
        fontSize: widget.fontSize,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}
