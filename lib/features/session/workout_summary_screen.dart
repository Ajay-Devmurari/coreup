import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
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
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();

  late String _effort = widget.record.effort;

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final r = widget.record;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            children: [
              _hero(p),
              FadeTransition(
                opacity: CurvedAnimation(
                  parent: _burst,
                  curve: const Interval(0.35, 0.75, curve: Curves.easeOut),
                ),
                child: Column(
                  children: [
                    Text(
                      'Workout complete',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${widget.planned.length} exercises  •  ${r.sets} sets',
                      style: TextStyle(color: p.textMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: _CountTile(
                      label: 'Time',
                      value: r.seconds.toDouble(),
                      format: (v) => mmss(v.round()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _CountTile(
                      label: 'Sets',
                      value: r.sets.toDouble(),
                      format: (v) => '${v.round()}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _CountTile(
                      label: 'Reps',
                      value: r.reps.toDouble(),
                      format: (v) => '${v.round()}',
                    ),
                  ),
                ],
              ),
              if (r.volume > 0) ...[
                const SizedBox(height: 10),
                _CountTile(
                  label: 'Total volume',
                  value: r.volume,
                  format: (v) => '${v.round()} kg',
                ),
              ],
              if (r.prs.isNotEmpty) ...[
                const SizedBox(height: 14),
                _prCard(p, r.prs),
              ],
              const SizedBox(height: 14),
              _streakCard(p),
              const SizedBox(height: 22),
              _sectionLabel(p, 'Breakdown'),
              const SizedBox(height: 10),
              for (final ex in widget.planned)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _breakdownRow(p, ex),
                ),
              const SizedBox(height: 18),
              _sectionLabel(p, 'How did it feel?'),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (final e in const ['Easy', 'Good', 'Hard'])
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: e == 'Hard' ? 0 : 8),
                        child: GestureDetector(
                          onTap: () {
                            SettingsStore.hapticSelection();
                            setState(() => _effort = e);
                            SessionStore.updateEffort(widget.record, e);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            height: 46,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _effort == e ? p.accent : p.surface,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              e,
                              style: TextStyle(
                                color: _effort == e
                                    ? p.onAccent
                                    : p.textMuted,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                child: Container(
                  height: 58,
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero(AppPalette p) {
    return SizedBox(
      height: 190,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _burst,
            builder: (context, _) => CustomPaint(
              size: const Size(190, 190),
              painter: _BurstPainter(
                t: _burst.value,
                a: p.accent,
                b: p.textPrimary,
              ),
            ),
          ),
          ScaleTransition(
            scale: CurvedAnimation(
              parent: _burst,
              curve: const Interval(0.0, 0.4, curve: Curves.elasticOut),
            ),
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
              child: Icon(Icons.check_rounded, color: p.onAccent, size: 52),
            ),
          ),
        ],
      ),
    );
  }

  Widget _prCard(AppPalette p, List<String> prs) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(Icons.emoji_events_rounded, color: p.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'New personal record',
                  style: TextStyle(
                    color: p.accent,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  prs.join(', '),
                  style: TextStyle(color: p.textPrimary, fontSize: 13),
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
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(Icons.local_fire_department_rounded, color: p.accent, size: 28),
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
        ],
      ),
    );
  }

  Widget _breakdownRow(AppPalette p, PlannedExercise ex) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              ex.name,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            '${ex.doneSets}/${ex.logs.length} sets  •  ${ex.doneReps} ${ex.unit}',
            style: TextStyle(color: p.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(AppPalette p, String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: p.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

// Numbers 0 se target tak count hote hain
class _CountTile extends StatelessWidget {
  final String label;
  final double value;
  final String Function(double) format;

  const _CountTile({
    required this.label,
    required this.value,
    required this.format,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: p.textMuted, fontSize: 11)),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: value),
            duration: const Duration(milliseconds: 1100),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text(
              format(v),
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w900,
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

    for (var i = 0; i < 18; i++) {
      final angle = i * math.pi * 2 / 18;
      final dist = 50 + eased * 72;
      final pos = center + Offset(math.cos(angle), math.sin(angle)) * dist;
      final color = (i.isEven ? a : b).withValues(alpha: alpha);
      canvas.drawCircle(pos, 4 * (1 - t * 0.5), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter old) =>
      old.t != t || old.a != a || old.b != b;
}