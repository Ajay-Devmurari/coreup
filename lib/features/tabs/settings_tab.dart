import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../data/profile_store.dart';
import '../../data/session_store.dart';
import '../profile/profile_screen.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        children: [
          _FadeUp(
            delayMs: 0,
            child: Text(
              'Settings',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 18),
          _FadeUp(delayMs: 80, child: _profileTile(context, p)),
          const SizedBox(height: 24),
          _FadeUp(delayMs: 160, child: _section(p, 'Appearance')),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 200, child: const _ThemeSwitch()),
          const SizedBox(height: 12),
          _FadeUp(delayMs: 260, child: _previewCard(p)),
          const SizedBox(height: 24),
          _FadeUp(delayMs: 320, child: _section(p, 'Data')),
          const SizedBox(height: 10),
          _FadeUp(
            delayMs: 360,
            child: _actionTile(
              context,
              p,
              'Reset workout history',
              danger: true,
              onTap: () => _confirmReset(context),
            ),
          ),
          const SizedBox(height: 24),
          _FadeUp(delayMs: 420, child: _section(p, 'About')),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 460, child: _infoRow(p, 'Version', '1.0.0')),
          const SizedBox(height: 8),
          _FadeUp(
            delayMs: 500,
            child: _infoRow(
              p,
              'Exercise data',
              'Free Exercise DB (public domain)',
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(AppPalette p, String text) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        color: p.textMuted,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _profileTile(BuildContext context, AppPalette p) {
    return ValueListenableBuilder<UserProfile>(
      valueListenable: ProfileStore.profile,
      builder: (context, prof, _) => GestureDetector(
        onTap: () => openProfile(context),
        child: GlassCard(
          radius: 22,
          child: Row(
            children: [
              Hero(
                tag: 'profile-avatar-settings',
                child: Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.surfaceHigh,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    prof.name.isEmpty ? '?' : prof.name[0].toUpperCase(),
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      prof.name,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'View profile',
                      style: TextStyle(color: p.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textMuted),
            ],
          ),
        ),
      ),
    );
  }

  // Preview card: theme badalne par iske colors bhi animate hote hain
  Widget _previewCard(AppPalette p) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Up next', style: TextStyle(color: p.textMuted, fontSize: 11)),
          const SizedBox(height: 4),
          Text(
            'Full body start',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.accent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              'Start workout',
              style: TextStyle(
                color: p.onAccent,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionTile(
    BuildContext context,
    AppPalette p,
    String text, {
    required VoidCallback onTap,
    bool danger = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        radius: 18,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: danger ? const Color(0xFFE5484D) : p.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.textMuted),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(AppPalette p, String label, String value) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Text(label, style: TextStyle(color: p.textMuted, fontSize: 13)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final p = context.pal;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        title: Text(
          'Reset history?',
          style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'All workouts and your streak will be removed.',
          style: TextStyle(color: p.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: p.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Reset',
              style: TextStyle(
                color: Color(0xFFE5484D),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok == true) {
      SessionStore.history.value = const [];
    }
  }
}

// Light / Dark segmented switch: pill slide karti hai
// Light / Dark switch: pill slide karti hai, aur tap ki jagah se theme reveal hota hai
class _ThemeSwitch extends StatelessWidget {
  const _ThemeSwitch();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppThemeController.mode,
      builder: (context, mode, _) {
        final isDark = mode == ThemeMode.dark;

        return Container(
          height: 54,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: p.surfaceHigh,
            borderRadius: BorderRadius.circular(27),
          ),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutBack,
                alignment: isDark ? Alignment.centerRight : Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.accent,
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  _option(context, p, 'Light', !isDark, ThemeMode.light),
                  _option(context, p, 'Dark', isDark, ThemeMode.dark),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _option(
      BuildContext context,
      AppPalette p,
      String text,
      bool selected,
      ThemeMode mode,
      ) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          HapticFeedback.selectionClick();
          AppThemeController.switchTo(context, mode, d.globalPosition);
        },
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: TextStyle(
              color: selected ? p.onAccent : p.textMuted,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
            child: Text(text),
          ),
        ),
      ),
    );
  }
}

// Ek baar slide-up + fade entrance, delay ke saath
class _FadeUp extends StatefulWidget {
  final int delayMs;
  final Widget child;

  const _FadeUp({required this.delayMs, required this.child});

  @override
  State<_FadeUp> createState() => _FadeUpState();
}

class _FadeUpState extends State<_FadeUp> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _curve.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(_curve),
        child: widget.child,
      ),
    );
  }
}
