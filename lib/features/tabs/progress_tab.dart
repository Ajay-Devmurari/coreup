import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class ProgressTab extends StatelessWidget {
  const ProgressTab({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return Center(
      child: Text(
        'Progress',
        style: TextStyle(
          color: p.textPrimary,
          fontSize: 28,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}