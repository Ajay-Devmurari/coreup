import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/session_models.dart';
import '../../data/session_store.dart';
import '../../data/settings_store.dart';

class WorkoutSummaryScreen extends StatefulWidget {
  final WorkoutRecord record;
  final List<PlannedExercise> planned;

  const WorkoutSummaryScreen({
    super.key,
    required this.record,
    required this.planned,
  });

  @override
  State<WorkoutSummaryScreen> createState() => _WorkoutSummaryScreenState();
}

class _WorkoutSummaryScreenState extends State<WorkoutSummaryScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..forward();

  late String _effort = widget.record.effort;

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Widget _stagger(double start, double end, Widget child) {
    final curve = CurvedAnimation(
      parent: _anim,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.05),
          end: Offset.zero,
        ).animate(curve),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final r = widget.record;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _hero(p, r),
                    const SizedBox(height: 22),
                    _stagger(0.18, 0.55, _statsGrid(p, r)),
                    if (r.prs.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _stagger(0.28, 0.68, _prCard(p, r.prs)),
                    ],
                    const SizedBox(height: 12),
                    _stagger(0.36, 0.76, _streakCard(p)),
                    const SizedBox(height: 22),
                    _stagger(
                      0.44,
                      0.86,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: _sectionLabel(p, 'Breakdown')),
                              Text(
                                '${widget.planned.length} exercises',
                                style: TextStyle(
                                  color: p.textDim,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _breakdownCard(p),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    _stagger(
                      0.55,
                      0.96,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionLabel(p, 'How did it feel?'),
                          const SizedBox(height: 10),
                          _effortSelector(p),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _stickyDoneBar(p),
          ],
        ),
      ),
    );
  }

  Widget _hero(AppPalette p, WorkoutRecord r) {
    return Column(
      children: [
        SizedBox(
          height: 132,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 126,
                height: 126,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      p.accent.withValues(alpha: 0.16),
                      p.accent.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: _anim,
                builder: (context, _) => CustomPaint(
                  size: const Size(156, 132),
                  painter: _BurstPainter(
                    t: _anim.value,
                    a: p.accent,
                    b: p.textMuted,
                  ),
                ),
              ),
              ScaleTransition(
                scale: CurvedAnimation(
                  parent: _anim,
                  curve: const Interval(0.0, 0.45, curve: Curves.elasticOut),
                ),
                child: Container(
                  width: 80,
                  height: 80,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.surfaceHigh,
                    border: Border.all(
                      color: p.accent.withValues(alpha: 0.28),
                      width: 1.5,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      color: p.onAccent,
                      size: 36,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        FadeTransition(
          opacity: CurvedAnimation(
            parent: _anim,
            curve: const Interval(0.12, 0.48, curve: Curves.easeOut),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.track),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: p.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'SESSION SAVED',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Workout complete',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.planned.length} exercises  •  ${r.sets} sets  •  ${r.reps} reps',
                style: TextStyle(
                  color: p.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Volume hone par balanced 2x2 bento grid; warna clean 3-column row.
  Widget _statsGrid(AppPalette p, WorkoutRecord r) {
    final timeTile = _CountTile(
      label: 'Duration',
      icon: Icons.timer_outlined,
      value: r.seconds.toDouble(),
      format: (v) => mmss(v.round()),
    );
    final setsTile = _CountTile(
      label: 'Sets',
      icon: Icons.layers_outlined,
      value: r.sets.toDouble(),
      format: (v) => '${v.round()}',
    );
    final repsTile = _CountTile(
      label: 'Reps',
      icon: Icons.bolt_rounded,
      value: r.reps.toDouble(),
      format: (v) => '${v.round()}',
    );

    if (r.volume <= 0) {
      return Row(
        children: [
          Expanded(child: timeTile),
          const SizedBox(width: 10),
          Expanded(child: setsTile),
          const SizedBox(width: 10),
          Expanded(child: repsTile),
        ],
      );
    }

    final volumeTile = _CountTile(
      label: 'Volume',
      icon: Icons.fitness_center_rounded,
      value: r.volume,
      format: (v) => '${v.round()} kg',
    );

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: timeTile),
            const SizedBox(width: 10),
            Expanded(child: volumeTile),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: setsTile),
            const SizedBox(width: 10),
            Expanded(child: repsTile),
          ],
        ),
      ],
    );
  }

  Widget _prCard(AppPalette p, List<String> prs) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: p.accent,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              Icons.emoji_events_rounded,
              color: p.onAccent,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NEW PERSONAL RECORD',
                  style: TextStyle(
                    color: p.accent,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final name in prs)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: p.track),
                        ),
                        child: Text(
                          name,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _streakCard(AppPalette p) {
    final streak = SessionStore.streak;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.track),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: p.surfaceHigh,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.local_fire_department_rounded,
              color: p.accent,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$streak day streak',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Come back tomorrow to keep it going',
                  style: TextStyle(color: p.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: p.surfaceHigh,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'ACTIVE',
              style: TextStyle(
                color: p.accent,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _breakdownCard(AppPalette p) {
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.track),
      ),
      child: Column(
        children: [
          for (var i = 0; i < widget.planned.length; i++) ...[
            _breakdownRow(p, widget.planned[i], i),
            if (i < widget.planned.length - 1)
              Divider(height: 1, thickness: 1, color: p.track, indent: 54),
          ],
        ],
      ),
    );
  }

  Widget _breakdownRow(AppPalette p, PlannedExercise ex, int index) {
    final allDone = ex.doneSets >= ex.logs.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: allDone ? p.accent : p.surfaceHigh,
              shape: BoxShape.circle,
            ),
            child: allDone
                ? Icon(Icons.check_rounded, color: p.onAccent, size: 16)
                : Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: p.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ex.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  ex.maxWeight > 0
                      ? '${ex.doneSets}/${ex.logs.length} sets  •  ${fmtKg(ex.maxWeight)} kg'
                      : '${ex.doneSets}/${ex.logs.length} sets completed',
                  style: TextStyle(color: p.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '${ex.doneReps}',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                TextSpan(
                  text: ' ${ex.unit}',
                  style: TextStyle(
                    color: p.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _effortSelector(AppPalette p) {
    const items = <(String, IconData)>[
      ('Easy', Icons.sentiment_satisfied_alt_rounded),
      ('Good', Icons.thumb_up_alt_rounded),
      ('Hard', Icons.whatshot_rounded),
    ];

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.track),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  SettingsStore.hapticSelection();
                  setState(() => _effort = item.$1);
                  SessionStore.updateEffort(widget.record, item.$1);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _effort == item.$1 ? p.accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.$2,
                        size: 16,
                        color: _effort == item.$1 ? p.onAccent : p.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        item.$1,
                        style: TextStyle(
                          color: _effort == item.$1 ? p.onAccent : p.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stickyDoneBar(AppPalette p) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
      decoration: BoxDecoration(
        color: p.background,
        border: Border(top: BorderSide(color: p.track)),
      ),
      child: PressScale(
        scale: 0.97,
        onTap: () => Navigator.of(context).popUntil((route) => route.isFirst),
        child: Container(
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.accent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            'Done',
            style: TextStyle(
              color: p.onAccent,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(AppPalette p, String text) {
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
}

class _CountTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final double value;
  final String Function(double) format;

  const _CountTile({
    required this.label,
    required this.icon,
    required this.value,
    required this.format,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.track),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    color: p.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: p.surfaceHigh,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 14, color: p.accent),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: value),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text(
              format(v),
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 23,
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  final double t;
  final Color a;
  final Color b;

  const _BurstPainter({required this.t, required this.a, required this.b});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final eased = Curves.easeOutCubic.transform(t);
    final alpha = (1 - t).clamp(0.0, 1.0);

    // Soft ripple ring
    if (alpha > 0.02) {
      canvas.drawCircle(
        center,
        36 + eased * 32,
        Paint()
          ..color = a.withValues(alpha: alpha * 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    for (var i = 0; i < 14; i++) {
      final angle = i * math.pi * 2 / 14;
      final dist = 44 + eased * 44;
      final pos = center + Offset(math.cos(angle), math.sin(angle)) * dist;
      final color = (i.isEven ? a : b).withValues(alpha: alpha * 0.85);
      canvas.drawCircle(pos, 2.8 * (1 - t * 0.4), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter old) =>
      old.t != t || old.a != a || old.b != b;
}
