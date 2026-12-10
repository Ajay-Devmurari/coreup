import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/press_scale.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../data/exercise_store.dart';
import '../../data/local_store.dart';
import '../../data/profile_store.dart';
import '../../data/session_store.dart';
import '../../data/settings_store.dart';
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
          _FadeUp(delayMs: 60, child: _section(p, 'Account')),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 100, child: _profileTile(context, p)),
          const SizedBox(height: 24),
          _FadeUp(delayMs: 160, child: _section(p, 'Appearance')),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 200, child: const _ThemeSwitch()),
          const SizedBox(height: 24),
          _FadeUp(delayMs: 240, child: _section(p, 'Workout')),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 280, child: const _RestTimerCard()),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 320, child: const _WeeklyTargetCard()),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 360, child: const _HapticsTile()),
          const SizedBox(height: 24),
          _FadeUp(delayMs: 400, child: _section(p, 'Data & Storage')),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 440, child: _dataGroupCard(context, p)),
          const SizedBox(height: 24),
          _FadeUp(delayMs: 500, child: _section(p, 'About')),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 540, child: _aboutGroupCard(p)),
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
      builder: (context, prof, _) => PressScale(
        scale: 0.97,
        onTapUp: (d) {
          SettingsStore.hapticSelection();
          openProfile(context, origin: d.globalPosition);
        },
        child: GlassCard(
          radius: 22,
          child: Row(
            children: [
              ProfileAvatar(profile: prof, size: 52, fontSize: 20),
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
                      '${prof.goal.label}  •  ${prof.weeklyTarget}d / week',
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

  Widget _dataGroupCard(BuildContext context, AppPalette p) {
    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          _groupedActionRow(
            p,
            icon: Icons.ios_share_rounded,
            text: 'Export workout history',
            onTap: () => _exportHistory(context),
          ),
          Divider(height: 1, color: p.track),
          _groupedActionRow(
            p,
            icon: Icons.delete_outline_rounded,
            text: 'Reset workout history',
            danger: true,
            onTap: () => _confirmReset(context),
          ),
          Divider(height: 1, color: p.track),
          _groupedInfoRow(
            p,
            'Local save',
            LocalStore.isReady
                ? 'Active (on device)'
                : 'Inactive — rebuild app',
          ),
        ],
      ),
    );
  }

  Widget _aboutGroupCard(AppPalette p) {
    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          _groupedInfoRow(p, 'Version', '1.0.0'),
          Divider(height: 1, color: p.track),
          _groupedInfoRow(p, 'Exercise data', 'Free Exercise DB (public domain)'),
        ],
      ),
    );
  }

  Widget _groupedActionRow(
    AppPalette p, {
    required IconData icon,
    required String text,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    final fg = danger ? const Color(0xFFE5484D) : p.textPrimary;
    return PressScale(
      scale: 0.98,
      behavior: HitTestBehavior.opaque,
      onTap: () {
        SettingsStore.hapticSelection();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: fg,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.textMuted, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _groupedInfoRow(AppPalette p, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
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
      SessionStore.clearHistory(
        keepTodayPlan: ExerciseStore.todayPlan.value.toList(),
      );
    }
  }

  Future<void> _exportHistory(BuildContext context) async {
    final p = context.pal;
    final hist = SessionStore.history.value;
    if (hist.isEmpty) {
      _showToast(context, p, 'No workouts recorded yet.');
      return;
    }

    final payload = hist
        .map(
          (r) => {
            'date': r.date.toIso8601String(),
            'seconds': r.seconds,
            'sets': r.sets,
            'reps': r.reps,
            'effort': r.effort,
            'exercises': r.exercises,
            'prs': r.prs,
          },
        )
        .toList();

    await Clipboard.setData(ClipboardData(text: jsonEncode(payload)));
    if (!context.mounted) return;
    _showToast(
      context,
      p,
      'Copied ${hist.length} workout${hist.length == 1 ? '' : 's'} to clipboard.',
    );
  }

  void _showToast(BuildContext context, AppPalette p, String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: p.surfaceHigh,
          content: Text(
            msg,
            style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600),
          ),
        ),
      );
  }
}

class _RestTimerCard extends StatelessWidget {
  const _RestTimerCard();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return ValueListenableBuilder<int>(
      valueListenable: SettingsStore.restSeconds,
      builder: (context, current, _) => GlassCard(
        radius: 20,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Default rest timer',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Rest duration between sets',
                        style: TextStyle(color: p.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceHigh,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${current}s',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var i = 0; i < SettingsStore.restOptions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _chip(
                      p,
                      SettingsStore.restOptions[i],
                      SettingsStore.restOptions[i] == current,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(AppPalette p, int sec, bool selected) {
    return GestureDetector(
      onTap: () {
        SettingsStore.hapticSelection();
        SettingsStore.restSeconds.value = sec;
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.accent : p.surfaceHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '${sec}s',
          style: TextStyle(
            color: selected ? p.onAccent : p.textMuted,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _WeeklyTargetCard extends StatelessWidget {
  const _WeeklyTargetCard();

  void _step(int delta) {
    final prof = ProfileStore.profile.value;
    final next = (prof.weeklyTarget + delta).clamp(1, 7);
    if (next == prof.weeklyTarget) return;
    SettingsStore.hapticSelection();
    ProfileStore.profile.value = prof.copyWith(weeklyTarget: next);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return ValueListenableBuilder<UserProfile>(
      valueListenable: ProfileStore.profile,
      builder: (context, prof, _) => GlassCard(
        radius: 20,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Weekly target',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Workouts per week',
                    style: TextStyle(color: p.textMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            _stepBtn(
              p,
              Icons.remove_rounded,
              enabled: prof.weeklyTarget > 1,
              onTap: () => _step(-1),
            ),
            SizedBox(
              width: 52,
              child: Text(
                '${prof.weeklyTarget}d',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            _stepBtn(
              p,
              Icons.add_rounded,
              enabled: prof.weeklyTarget < 7,
              onTap: () => _step(1),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepBtn(
    AppPalette p,
    IconData icon, {
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: enabled ? 1 : 0.35,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: p.surfaceHigh,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: p.textPrimary),
        ),
      ),
    );
  }
}

class _HapticsTile extends StatelessWidget {
  const _HapticsTile();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return ValueListenableBuilder<bool>(
      valueListenable: SettingsStore.haptics,
      builder: (context, enabled, _) => GestureDetector(
        onTap: () {
          final next = !enabled;
          SettingsStore.haptics.value = next;
          if (next) HapticFeedback.selectionClick();
        },
        child: GlassCard(
          radius: 20,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Haptic feedback',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Vibration on sets and rest',
                      style: TextStyle(color: p.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: 48,
                height: 28,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: enabled ? p.accent : p.surfaceHigh,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  alignment: enabled
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: enabled ? p.onAccent : p.textMuted,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
          SettingsStore.hapticSelection();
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