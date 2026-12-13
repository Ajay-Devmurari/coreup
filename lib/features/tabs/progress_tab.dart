import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/exercise_model.dart';
import '../../data/exercise_repository.dart';
import '../../data/muscle_stats.dart';
import '../../data/session_models.dart';
import '../../data/session_store.dart';
import '../../data/settings_store.dart';
import '../history/day_detail_screen.dart';

enum _ChartMetric { reps, minutes }

class ProgressTab extends StatefulWidget {
  const ProgressTab({super.key});

  @override
  State<ProgressTab> createState() => _ProgressTabState();
}

class _ProgressTabState extends State<ProgressTab> {
  _ChartMetric _metric = _ChartMetric.reps;

  static const List<String> _shortDays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return SafeArea(
      bottom: false,
      child: ValueListenableBuilder<List<WorkoutRecord>>(
        valueListenable: SessionStore.history,
        builder: (context, hist, _) {
          final bests = SessionStore.bestSnapshot();
          final bestWeights = SessionStore.bestWeightSnapshot();
          final totalSets = hist.fold<int>(0, (a, r) => a + r.sets);
          final totalMinutes = hist.fold<int>(0, (a, r) => a + r.seconds) ~/ 60;
          final totalVolume = hist.fold<double>(0, (a, r) => a + r.volume);
          final streak = SessionStore.streak;

          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
            children: [
              FadeSlideIn(child: _header(p, streak)),
              const SizedBox(height: 18),
              FadeSlideIn(
                delay: const Duration(milliseconds: 70),
                child: _summaryRow(
                  p,
                  hist.length,
                  totalMinutes,
                  totalSets,
                  totalVolume,
                ),
              ),
              const SizedBox(height: 16),
              FadeSlideIn(
                delay: const Duration(milliseconds: 140),
                child: _weeklyChart(context, p, hist),
              ),
              const SizedBox(height: 16),
              FadeSlideIn(
                delay: const Duration(milliseconds: 180),
                child: _muscleBalanceCard(p, hist),
              ),
              const SizedBox(height: 22),
              FadeSlideIn(
                delay: const Duration(milliseconds: 220),
                child: _sectionTitle(p, 'Personal records'),
              ),
              const SizedBox(height: 10),
              FadeSlideIn(
                delay: const Duration(milliseconds: 250),
                child: _prsCard(p, bests, bestWeights),
              ),
              const SizedBox(height: 22),
              FadeSlideIn(
                delay: const Duration(milliseconds: 280),
                child: _sectionTitle(p, 'Recent workouts'),
              ),
              const SizedBox(height: 10),
              if (hist.isEmpty)
                FadeSlideIn(
                  delay: const Duration(milliseconds: 310),
                  child: _emptyHistory(p),
                )
              else
                for (var i = 0; i < hist.length && i < 15; i++)
                  FadeSlideIn(
                    delay: Duration(milliseconds: 310 + i * 35),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _historyRow(context, p, hist[i]),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(AppPalette p, int streak) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Progress',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        GlassCard(
          expand: false,
          radius: 999,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                IconsaxPlusBold.flash_1,
                size: 16,
                color: p.accent,
              ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
                    begin: const Offset(0.95, 0.95),
                    end: const Offset(1.08, 1.08),
                    duration: 1400.ms,
                    curve: Curves.easeInOut,
                  ),
              const SizedBox(width: 6),
              Text(
                '$streak day streak',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(
    AppPalette p,
    int workouts,
    int minutes,
    int sets,
    double volume,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _statTile(p, 'Workouts', '$workouts')),
            const SizedBox(width: 10),
            Expanded(child: _statTile(p, 'Minutes', '$minutes')),
            const SizedBox(width: 10),
            Expanded(child: _statTile(p, 'Sets', '$sets')),
          ],
        ),
        if (volume > 0) ...[
          const SizedBox(height: 10),
          GlassCard(
            radius: 16,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Icon(Icons.fitness_center_rounded, size: 16, color: p.accent),
                const SizedBox(width: 8),
                Text(
                  'Total weight lifted',
                  style: TextStyle(
                    color: p.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  '${fmtKg(volume)} kg',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _muscleBalanceCard(AppPalette p, List<WorkoutRecord> hist) {
    return ValueListenableBuilder<List<Exercise>?>(
      valueListenable: ExerciseRepository.listNotifier,
      builder: (context, _, _) {
        final stats = MuscleBalance.thisWeek(hist);
        final maxSets = stats.fold<int>(0, (m, s) => s.sets > m ? s.sets : m);
        final fresh = stats.where((s) => s.sets == 0).map((s) => s.group).toList();
        final focusLine = fresh.isEmpty
            ? 'All major muscles trained this week!'
            : 'Fresh to train: ${fresh.take(3).join(', ')}';

        return GlassCard(
          radius: 22,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'MUSCLE BALANCE',
                    style: TextStyle(
                      color: p.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'This week',
                    style: TextStyle(
                      color: p.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                focusLine,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < stats.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _muscleRow(p, stats[i], maxSets),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _muscleRow(AppPalette p, MuscleGroupStat s, int maxSets) {
    final ratio = maxSets == 0 ? 0.0 : (s.sets / maxSets).clamp(0.0, 1.0);
    return Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(
            s.group,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: p.track,
              color: s.sets > 0 ? p.accent : p.track,
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 54,
          child: Text(
            s.sets > 0 ? '${s.sets} sets' : 'Fresh',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: s.sets > 0 ? p.accent : p.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _statTile(AppPalette p, String label, String value) {
    final numeric = int.tryParse(value);
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: p.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          if (numeric != null)
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: numeric),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => Text(
                '$v',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            )
          else
            Text(
              value,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
        ],
      ),
    );
  }

  Widget _weeklyChart(
    BuildContext context,
    AppPalette p,
    List<WorkoutRecord> hist,
  ) {
    final today = SessionStore.dayOf(DateTime.now());
    final days = List<DateTime>.generate(
      7,
      (i) => today.subtract(Duration(days: 6 - i)),
    );

    final values = <int>[];
    final hadWorkout = <bool>[];
    for (final d in days) {
      final recs = hist.where((r) => SessionStore.sameDay(r.date, d)).toList();
      hadWorkout.add(recs.isNotEmpty);
      if (_metric == _ChartMetric.reps) {
        values.add(recs.fold<int>(0, (a, r) => a + r.reps));
      } else {
        final secs = recs.fold<int>(0, (a, r) => a + r.seconds);
        values.add((secs / 60).ceil());
      }
    }

    final maxVal = values.fold<int>(0, (a, b) => b > a ? b : a);
    final weekTotal = values.fold<int>(0, (a, b) => a + b);
    final activeDays = hadWorkout.where((v) => v).length;
    final missedDays =
        List.generate(6, (i) => hadWorkout[i]).where((v) => !v).length;

    return GlassCard(
      radius: 22,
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
                      'LAST 7 DAYS',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _metric == _ChartMetric.reps
                          ? '$weekTotal total reps'
                          : '$weekTotal min active',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$activeDays active  •  $missedDays missed',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              _metricToggle(p),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 132,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < days.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _dayBar(
                      context,
                      p,
                      day: days[i],
                      value: values[i],
                      maxVal: maxVal,
                      isToday: i == 6,
                      missed: i < 6 && !hadWorkout[i],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricToggle(AppPalette p) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _metricPill(p, 'Reps', _ChartMetric.reps),
          _metricPill(p, 'Min', _ChartMetric.minutes),
        ],
      ),
    );
  }

  Widget _metricPill(AppPalette p, String label, _ChartMetric m) {
    final active = _metric == m;
    return GestureDetector(
      onTap: () {
        if (active) return;
        SettingsStore.hapticSelection();
        setState(() => _metric = m);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? p.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? p.onAccent : p.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _dayBar(
    BuildContext context,
    AppPalette p, {
    required DateTime day,
    required int value,
    required int maxVal,
    required bool isToday,
    required bool missed,
  }) {
    const missedRed = Color(0xFFE5484D);
    final ratio = maxVal == 0 ? 0.0 : value / maxVal;
    final barHeight = value == 0 ? 6.0 : (14.0 + ratio * 72.0);
    final label = _shortDays[day.weekday - 1];

    return PressScale(
      scale: 0.94,
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) {
        SettingsStore.hapticSelection();
        openDayDetail(context, day, origin: d.globalPosition);
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (value > 0)
            Text(
              '$value',
              style: TextStyle(
                color: isToday ? p.accent : p.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            )
          else if (missed)
            Icon(
              Icons.close_rounded,
              size: 11,
              color: missedRed.withValues(alpha: 0.75),
            ),
          const SizedBox(height: 6),
          AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            width: double.infinity,
            height: barHeight,
            decoration: BoxDecoration(
              color: value == 0
                  ? (missed ? missedRed.withValues(alpha: 0.35) : p.track)
                  : (isToday ? p.accent : p.accent.withValues(alpha: 0.45)),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: isToday
                  ? p.textPrimary
                  : missed
                  ? missedRed.withValues(alpha: 0.85)
                  : p.textMuted,
              fontSize: 11,
              fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(AppPalette p, String title) {
    return Text(
      title.toUpperCase(),
      style: TextStyle(
        color: p.textMuted,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _prsCard(
    AppPalette p,
    Map<String, int> bests,
    Map<String, double> bestWeights,
  ) {
    final entries = bests.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (entries.isEmpty) {
      return GlassCard(
        radius: 18,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.emoji_events_outlined, color: p.textMuted, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Complete a workout to set your first personal record.',
                style: TextStyle(color: p.textMuted, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }

    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          for (var i = 0; i < entries.length && i < 6; i++) ...[
            if (i > 0) Divider(height: 18, color: p.track),
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.surfaceHigh,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    IconsaxPlusBold.cup,
                    size: 16,
                    color: p.accent,
                  ).animate().scale(
                        begin: const Offset(0.75, 0.75),
                        end: const Offset(1, 1),
                        duration: 420.ms,
                        curve: Curves.easeOutBack,
                      ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    entries[i].key,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${entries[i].value} ${unitFor(entries[i].key)}'
                  '${(bestWeights[entries[i].key] ?? 0) > 0 ? ' • ${fmtKg(bestWeights[entries[i].key]!)} kg' : ''}',
                  style: TextStyle(
                    color: p.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _historyRow(BuildContext context, AppPalette p, WorkoutRecord r) {
    final exercisesPreview = r.exercises.isEmpty
        ? 'Workout'
        : r.exercises.take(2).join(', ') +
            (r.exercises.length > 2 ? ' +${r.exercises.length - 2}' : '');

    return PressScale(
      scale: 0.97,
      onTapUp: (d) {
        SettingsStore.hapticSelection();
        openDayDetail(context, r.date, origin: d.globalPosition);
      },
      child: GlassCard(
        radius: 18,
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _relativeDate(r.date),
                    style: TextStyle(
                      color: p.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    exercisesPreview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${r.sets} sets  •  ${r.reps} reps  •  ${mmss(r.seconds)}'
                    '${r.volume > 0 ? '  •  ${fmtKg(r.volume)} kg' : ''}',
                    style: TextStyle(color: p.textMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: p.surfaceHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                r.effort,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, color: p.textMuted, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _emptyHistory(AppPalette p) {
    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'No workouts logged yet',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Workout tab se exercises add karke apna pehla session shuru karo. History aur graphs yahin dikhenge.',
            style: TextStyle(color: p.textMuted, fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }

  String _relativeDate(DateTime d) {
    final now = DateTime.now();
    final hhmm =
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    if (SessionStore.sameDay(d, now)) return 'Today • $hhmm';
    final yesterday = now.subtract(const Duration(days: 1));
    if (SessionStore.sameDay(d, yesterday)) return 'Yesterday • $hhmm';
    return '${d.day} ${_months[d.month - 1]} • $hhmm';
  }
}
