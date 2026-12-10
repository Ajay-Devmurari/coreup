import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/circular_reveal_route.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/press_scale.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../data/profile_store.dart';
import '../../data/session_store.dart';
import '../../data/settings_store.dart';

double _c01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

double _seg(double v, double s, double e, [Curve curve = Curves.easeOutCubic]) {
  if (e <= s) return _c01(v) >= 1 ? 1.0 : 0.0;
  return curve.transform(_c01((v - s) / (e - s)));
}

// Home ya Settings se tap ki jagah se circular reveal ke saath profile kholo
Future<void> openProfile(BuildContext context, {Offset? origin}) {
  return Navigator.of(context).push(
    CircularRevealRoute<void>(
      origin: origin,
      builder: (_) => const ProfileScreen(),
    ),
  );
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entry = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();

  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  int _selectedBadge = 0;

  @override
  void dispose() {
    _entry.dispose();
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ValueListenableBuilder<List<WorkoutRecord>>(
          valueListenable: SessionStore.history,
          builder: (context, hist, _) => ValueListenableBuilder<UserProfile>(
            valueListenable: ProfileStore.profile,
            builder: (context, prof, _) => AnimatedBuilder(
              animation: Listenable.merge([_entry, _ring]),
              builder: (context, _) => _body(context, prof, hist),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, UserProfile prof, List<WorkoutRecord> hist) {
    final p = context.pal;
    final e = _entry.value;
    final workouts = hist.length;
    final minutes = hist.fold<int>(0, (a, r) => a + r.seconds) ~/ 60;
    final streak = SessionStore.streak;
    final xp = workouts * 100 + minutes * 2;
    final level = 1 + xp ~/ 500;
    final inLevel = xp % 500;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      children: [
        _reveal(e, 0.00, _topBar(context, p)),
        const SizedBox(height: 18),
        _reveal(e, 0.05, _heroCard(context, p, prof)),
        const SizedBox(height: 14),
        _reveal(e, 0.15, _levelCard(p, level, inLevel)),
        const SizedBox(height: 14),
        _reveal(e, 0.25, _statsRow(p, workouts, minutes, streak)),
        const SizedBox(height: 14),
        _reveal(e, 0.35, _heatmap(p, hist, e)),
        const SizedBox(height: 14),
        _reveal(e, 0.45, _achievements(p, hist, streak, minutes)),
        const SizedBox(height: 14),
        _reveal(e, 0.55, _goalCard(p, prof)),
        const SizedBox(height: 14),
        _reveal(e, 0.65, _targetCard(p, prof)),
      ],
    );
  }

  Widget _reveal(double e, double start, Widget child) {
    final t = _seg(e, start, start + 0.35);
    return Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(0, (1 - t) * 22),
        child: child,
      ),
    );
  }

  Widget _label(AppPalette p, String text) {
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

  Widget _topBar(BuildContext context, AppPalette p) {
    return Row(
      children: [
        PressScale(
          scale: 0.92,
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.surfaceHigh,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.arrow_back_rounded, color: p.textPrimary, size: 20),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Profile',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }

  // Avatar: ring ghoomti hai, saved photo ya initial ke saath
  Widget _avatar(AppPalette p, UserProfile prof) {
    return SizedBox(
      width: 106,
      height: 106,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: _ring.value * 2 * math.pi,
            child: Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  colors: [
                    p.accent,
                    p.accentDeep,
                    p.accent.withValues(alpha: 0.05),
                    p.accent,
                  ],
                ),
              ),
            ),
          ),
          ProfileAvatar(profile: prof, size: 96, fontSize: 38),
          Positioned(
            right: 2,
            bottom: 2,
            child: Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.accent,
                shape: BoxShape.circle,
                border: Border.all(color: p.surface, width: 2.5),
              ),
              child: Icon(
                Icons.camera_alt_rounded,
                size: 14,
                color: p.onAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(AppPalette p, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: p.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _heroCard(BuildContext context, AppPalette p, UserProfile prof) {
    return PressScale(
      scale: 0.98,
      onTap: () {
        SettingsStore.hapticSelection();
        _showEdit(context, prof);
      },
      child: GlassCard(
        radius: 28,
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
        child: Column(
          children: [
            _avatar(p, prof),
            const SizedBox(height: 16),
            Text(
              prof.name,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              prof.motto,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 14),
            _pill(p, prof.goal.label),
          ],
        ),
      ),
    );
  }

  Widget _levelCard(AppPalette p, int level, int inLevel) {
    return GlassCard(
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Level $level',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              Text(
                '$inLevel / 500 XP',
                style: TextStyle(color: p.textMuted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: inLevel / 500),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: v,
                minHeight: 10,
                backgroundColor: p.track,
                color: p.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statTile(AppPalette p, String label, int value, {String suffix = ''}) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: p.textMuted, fontSize: 11)),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: value.toDouble()),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text(
              '${v.round()}$suffix',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statsRow(AppPalette p, int workouts, int minutes, int streak) {
    return Row(
      children: [
        Expanded(child: _statTile(p, 'Workouts', workouts)),
        const SizedBox(width: 10),
        Expanded(child: _statTile(p, 'Minutes', minutes)),
        const SizedBox(width: 10),
        Expanded(child: _statTile(p, 'Streak', streak, suffix: 'd')),
      ],
    );
  }

  // Pichle 12 hafte: har cell ek din. Workout wale din lime/accent se bharte hain.
  Widget _heatmap(AppPalette p, List<WorkoutRecord> hist, double e) {
    final counts = <String, int>{};
    for (final r in hist) {
      final k = '${r.date.year}-${r.date.month}-${r.date.day}';
      counts[k] = (counts[k] ?? 0) + 1;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return GlassCard(
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(p, 'Last 12 weeks'),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var col = 0; col < 12; col++)
                Column(
                  children: [
                    for (var row = 0; row < 7; row++)
                      _cell(p, today, counts, col * 7 + row, e),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cell(
      AppPalette p,
      DateTime today,
      Map<String, int> counts,
      int idx,
      double e,
      ) {
    final d = today.subtract(Duration(days: 83 - idx));
    final key = '${d.year}-${d.month}-${d.day}';
    final active = (counts[key] ?? 0) > 0;
    final t = _seg(e, 0.2 + idx / 84 * 0.5, 0.3 + idx / 84 * 0.5);

    return Padding(
      padding: const EdgeInsets.all(2.5),
      child: Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          color: active ? Color.lerp(p.track, p.accent, t) : p.track,
        ),
      ),
    );
  }

  Widget _achievements(
      AppPalette p,
      List<WorkoutRecord> hist,
      int streak,
      int minutes,
      ) {
    final badges = <_Badge>[
      _Badge('1st', 'First workout', 'Complete your first session.',
          hist.isNotEmpty),
      _Badge('3d', '3-day streak', 'Work out 3 days in a row.', streak >= 3),
      _Badge('7d', 'Week streak', 'Work out 7 days in a row.', streak >= 7),
      _Badge('10x', 'Ten sessions', 'Finish 10 workouts.', hist.length >= 10),
      _Badge('PR', 'Personal best', 'Set a new record in any exercise.',
          hist.any((r) => r.prs.isNotEmpty)),
      _Badge('60', 'Hour club', 'Train for 60 minutes in total.',
          minutes >= 60),
    ];

    return GlassCard(
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(p, 'Achievements'),
          const SizedBox(height: 14),
          for (var row = 0; row < 2; row++) ...[
            Row(
              children: [
                for (var c = 0; c < 3; c++)
                  Expanded(child: _badgeCell(p, badges[row * 3 + c], row * 3 + c)),
              ],
            ),
            if (row == 0) const SizedBox(height: 16),
          ],
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(
              badges[_selectedBadge].desc,
              key: ValueKey(_selectedBadge),
              textAlign: TextAlign.center,
              style: TextStyle(color: p.textMuted, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badgeCell(AppPalette p, _Badge b, int i) {
    return GestureDetector(
      onTap: () => setState(() => _selectedBadge = i),
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: b.unlocked ? p.accent : p.track,
              boxShadow: b.unlocked
                  ? [
                BoxShadow(
                  color: p.accent.withValues(alpha: 0.25),
                  blurRadius: 16,
                ),
              ]
                  : null,
            ),
            child: Text(
              b.short,
              style: TextStyle(
                color: b.unlocked ? p.onAccent : p.textDim,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            b.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: b.unlocked ? p.textPrimary : p.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _goalCard(AppPalette p, UserProfile prof) {
    return GlassCard(
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(p, 'Goal'),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final g in FitnessGoal.values)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: g == FitnessGoal.values.last ? 0 : 8,
                    ),
                    child: _goalChip(p, g, prof),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _goalChip(AppPalette p, FitnessGoal g, UserProfile prof) {
    final selected = prof.goal == g;

    return PressScale(
      scale: 0.95,
      onTap: () {
        SettingsStore.hapticSelection();
        ProfileStore.profile.value = prof.copyWith(goal: g);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.accent : p.surfaceHigh,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          g.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? p.onAccent : p.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _targetCard(AppPalette p, UserProfile prof) {
    void setTarget(int v) {
      final clamped = v < 1 ? 1 : (v > 7 ? 7 : v);
      ProfileStore.profile.value = prof.copyWith(weeklyTarget: clamped);
    }

    return GlassCard(
      radius: 22,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label(p, 'Weekly target'),
                const SizedBox(height: 6),
                Text(
                  '${prof.weeklyTarget} workouts a week',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          _stepBtn(p, '-', () => setTarget(prof.weeklyTarget - 1)),
          const SizedBox(width: 12),
          SizedBox(
            width: 24,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Text(
                '${prof.weeklyTarget}',
                key: ValueKey(prof.weeklyTarget),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _stepBtn(p, '+', () => setTarget(prof.weeklyTarget + 1)),
        ],
      ),
    );
  }

  Widget _stepBtn(AppPalette p, String label, VoidCallback onTap) {
    return PressScale(
      scale: 0.9,
      onTap: () {
        SettingsStore.hapticSelection();
        onTap();
      },
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.surfaceHigh,
          shape: BoxShape.circle,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  void _showEdit(BuildContext context, UserProfile prof) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _EditSheet(profile: prof),
    );
  }
}

class _Badge {
  final String short;
  final String title;
  final String desc;
  final bool unlocked;

  const _Badge(this.short, this.title, this.desc, this.unlocked);
}

class _EditSheet extends StatefulWidget {
  final UserProfile profile;

  const _EditSheet({required this.profile});

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _name =
      TextEditingController(text: widget.profile.name);
  late final TextEditingController _motto =
      TextEditingController(text: widget.profile.motto);
  late String? _avatarBase64 = widget.profile.avatarBase64;
  bool _picking = false;

  @override
  void dispose() {
    _name.dispose();
    _motto.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 82,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() => _avatarBase64 = base64Encode(bytes));
      SettingsStore.hapticSelection();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Photo select nahi ho payi. App rebuild ya permission check karo.',
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _save() {
    SettingsStore.hapticSelection();
    final n = _name.text.trim();
    ProfileStore.profile.value = widget.profile.copyWith(
      name: n.isEmpty ? widget.profile.name : n,
      motto: _motto.text.trim(),
      avatarBase64: _avatarBase64,
      clearAvatar: _avatarBase64 == null,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final previewProfile = widget.profile.copyWith(
      name: _name.text.trim().isEmpty ? widget.profile.name : _name.text.trim(),
      avatarBase64: _avatarBase64,
      clearAvatar: _avatarBase64 == null,
    );

    return Container(
      margin: EdgeInsets.fromLTRB(10, 0, 10, 10 + bottomInset),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle: tap ya neeche drag par sheet band hoti hai
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pop(),
                onVerticalDragEnd: (d) {
                  if ((d.primaryVelocity ?? 0) > 150) {
                    Navigator.of(context).pop();
                  }
                },
                child: SizedBox(
                  width: double.infinity,
                  height: 28,
                  child: Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: p.textDim,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Edit profile',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  ProfileAvatar(
                    profile: previewProfile,
                    size: 64,
                    fontSize: 24,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _photoBtn(
                          p,
                          Icons.photo_library_rounded,
                          'Gallery',
                          () => _pickPhoto(ImageSource.gallery),
                        ),
                        _photoBtn(
                          p,
                          Icons.camera_alt_rounded,
                          'Camera',
                          () => _pickPhoto(ImageSource.camera),
                        ),
                        if (_avatarBase64 != null)
                          _photoBtn(
                            p,
                            Icons.delete_outline_rounded,
                            'Remove',
                            () {
                              SettingsStore.hapticSelection();
                              setState(() => _avatarBase64 = null);
                            },
                            danger: true,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _field(p, _name, 'Name', onChanged: (_) => setState(() {})),
              const SizedBox(height: 10),
              _field(p, _motto, 'Motto'),
              const SizedBox(height: 18),
              PressScale(
                scale: 0.96,
                onTap: _save,
                child: Container(
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    'Save',
                    style: TextStyle(
                      color: p.onAccent,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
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

  Widget _photoBtn(
    AppPalette p,
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool danger = false,
  }) {
    final fg = danger ? const Color(0xFFE5484D) : p.textPrimary;
    return PressScale(
      scale: 0.94,
      onTap: _picking ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: p.surfaceHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: fg),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    AppPalette p,
    TextEditingController c,
    String label, {
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: c,
      onChanged: onChanged,
      style: TextStyle(color: p.textPrimary, fontSize: 15),
      cursorColor: p.accent,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: p.textMuted),
        filled: true,
        fillColor: p.surfaceHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}