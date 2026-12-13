import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/press_scale.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../data/exercise_model.dart';
import '../../data/exercise_repository.dart';
import '../../data/exercise_store.dart';
import '../../data/profile_store.dart';
import '../../data/session_models.dart';
import '../../data/session_store.dart';
import '../../data/settings_store.dart';
import '../history/day_detail_screen.dart';
import '../profile/profile_screen.dart';
import 'daily_bonus_card.dart';

double _c01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

double _seg(double v, double s, double e, [Curve curve = Curves.easeOutCubic]) {
  if (e <= s) return _c01(v) >= 1 ? 1.0 : 0.0;
  return curve.transform(_c01((v - s) / (e - s)));
}

Widget _rise(double t, Widget child) {
  return Opacity(
    opacity: _c01(t),
    child: Transform.translate(offset: Offset(0, (1 - t) * 16), child: child),
  );
}

String _greeting() {
  final hour = DateTime.now().hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

// Plan ka ek exercise + aaj ka progress
class _TodayItem {
  final PlannedExercise plan;
  final ExerciseDay? day;

  const _TodayItem(this.plan, this.day);

  int get total => plan.logs.length;

  int get doneSets {
    final v = day?.doneSets ?? 0;
    return v > total ? total : v;
  }

  bool get done => total > 0 && doneSets >= total;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final AnimationController _entry = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..forward();

  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  AppPalette get p =>
      Theme.of(context).extension<AppPalette>() ?? AppPalette.dark;

  @override
  void dispose() {
    _entry.dispose();
    _loop.dispose();
    super.dispose();
  }

  DateTime _monday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.subtract(Duration(days: now.weekday - 1));
  }

  List<WorkoutRecord> _thisWeek(List<WorkoutRecord> hist) {
    final m = _monday();
    return hist.where((r) => !r.date.isBefore(m)).toList();
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // Workout tab ke "Today" plan se exercises, aaj ke progress ke saath
  List<_TodayItem> _todayItems(Set<String> pendingIds) {
    final all = ExerciseRepository.cached ?? const <Exercise>[];
    final byId = {for (final ex in all) ex.id: ex};
    final log = SessionStore.todayLog;
    final planned = SessionStore.plannedOn(DateTime.now());
    final orderedIds = <String>{...planned, ...pendingIds};

    final out = <_TodayItem>[];
    for (final id in orderedIds) {
      final ex = byId[id];
      if (ex == null) continue;
      out.add(_TodayItem(PlannedExercise.from(ex), log[id]));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: ValueListenableBuilder<List<WorkoutRecord>>(
            valueListenable: SessionStore.history,
            builder: (context, hist, _) => ValueListenableBuilder<UserProfile>(
              valueListenable: ProfileStore.profile,
              builder: (context, prof, _) => AnimatedBuilder(
                animation: Listenable.merge([_entry, _loop]),
                builder: (context, _) {
                  final e = _entry.value;
                  final l = _loop.value;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _header(e, l, prof),
                      const SizedBox(height: 18),
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 120),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _upNextCard(e),
                              _heroCard(e, hist, prof),
                              const SizedBox(height: 14),
                              _weekStrip(e, hist),
                              const SizedBox(height: 14),
                              _planCard(e),
                              const SizedBox(height: 14),
                              _challengeCard(e, hist, prof),
                              const SizedBox(height: 14),
                              _tipCard(e),
                              const SizedBox(height: 14),
                              _progressRow(e, hist),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(double e, double l, UserProfile prof) {
    final flame = 1 + 0.06 * math.sin(l * math.pi * 2);

    return Opacity(
      opacity: _seg(e, 0.0, 0.3),
      child: Row(
        children: [
          PressScale(
            scale: 0.92,
            onTapUp: (d) {
              SettingsStore.hapticSelection();
              openProfile(context, origin: d.globalPosition);
            },
            child: ProfileAvatar(
              profile: prof,
              size: 44,
              fontSize: 18,
              radius: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting(),
                  style: TextStyle(color: p.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  prof.name,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: flame,
            child: GlassCard(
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
                    '${SessionStore.streak} ${SessionStore.streak == 1 ? 'day' : 'days'}',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _upNextCard(double e) {
    return Opacity(
      opacity: _seg(e, 0.05, 0.35),
      child: const DailyBonusCard(),
    );
  }

  Widget _heroCard(double e, List<WorkoutRecord> hist, UserProfile prof) {
    final week = _thisWeek(hist);
    final target = prof.weeklyTarget;
    final weekMinutes = week.fold<int>(0, (a, r) => a + r.seconds) ~/ 60;
    final ratio = target == 0 ? 0.0 : _c01(week.length / target);
    final p0 = _seg(e, 0.1, 0.8);
    final goal = (ratio * 100 * p0).round();

    return Opacity(
      opacity: _seg(e, 0.05, 0.35),
      child: PressScale(
        scale: 0.98,
        onTap: () {
          SettingsStore.hapticSelection();
          _showWeeklyGoalSheet(context, prof);
        },
        child: GlassCard(
          child: Row(
            children: [
              SizedBox(
                width: 120,
                height: 120,
                child: CustomPaint(
                  painter: _RingPainter(
                    progress: ratio * p0,
                    color: p.accent,
                    track: p.track,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$goal%',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'weekly goal',
                          style: TextStyle(color: p.textMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _stat(p, 'Workouts', '${week.length} / $target'),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: p.surfaceHigh,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.tune_rounded, size: 12, color: p.accent),
                              const SizedBox(width: 4),
                              Text(
                                'Edit',
                                style: TextStyle(
                                  color: p.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _stat(p, 'Minutes', '$weekMinutes'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showWeeklyGoalSheet(BuildContext context, UserProfile prof) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _WeeklyGoalSheet(initialTarget: prof.weeklyTarget),
    );
  }

  Widget _stat(AppPalette p, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: p.textMuted, fontSize: 12)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  // Har din ek circle: complete = check, missed = red cross, today = outline + dot, future = dim.
  // Har din par tap: us din ka poora summary khulta hai.
  Widget _weekStrip(double e, List<WorkoutRecord> hist) {
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    const missedRed = Color(0xFFE5484D);
    final monday = _monday();
    final todayIndex = DateTime.now().weekday - 1;
    final week = _thisWeek(hist);

    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(days.length, (i) {
              final day = monday.add(Duration(days: i));
              final isFuture = i > todayIndex;
              final isToday = i == todayIndex;
              final done = !isFuture && week.any((r) => _sameDay(r.date, day));
              final planned = SessionStore.plannedOn(day);
              final missed = i < todayIndex && !done;
              final plannedMissed = missed && planned.isNotEmpty;

              final appear = _seg(e, 0.25 + i * 0.04, 0.5 + i * 0.04);
              final pop = done
                  ? Curves.elasticOut.transform(
                      _seg(e, 0.4 + i * 0.05, 0.7 + i * 0.05, Curves.linear),
                    )
                  : 1.0;

              final Color bgColor = done
                  ? p.accent
                  : missed
                  ? missedRed.withValues(alpha: plannedMissed ? 0.16 : 0.10)
                  : p.track;

              final BoxBorder? border = (isToday && !done)
                  ? Border.all(color: p.accent, width: 1.8)
                  : missed
                  ? Border.all(
                      color: missedRed.withValues(
                        alpha: plannedMissed ? 0.85 : 0.35,
                      ),
                      width: 1.3,
                    )
                  : null;

              return PressScale(
                scale: 0.92,
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) {
                  SettingsStore.hapticSelection();
                  openDayDetail(context, day, origin: d.globalPosition);
                },
                child: Opacity(
                  opacity: appear,
                  child: Transform.scale(
                    scale: math.max(0.01, pop),
                    child: Column(
                      children: [
                        Text(
                          days[i],
                          style: TextStyle(
                            color: isToday
                                ? p.textPrimary
                                : missed
                                ? missedRed.withValues(alpha: 0.85)
                                : p.textMuted,
                            fontSize: 11,
                            fontWeight:
                                isToday ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: bgColor,
                            border: border,
                            boxShadow: (done && isToday)
                                ? [
                                    BoxShadow(
                                      color: p.accent.withValues(alpha: 0.35),
                                      blurRadius: 12,
                                    ),
                                  ]
                                : null,
                          ),
                          child: done
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 17,
                                  color: p.onAccent,
                                )
                              : missed
                              ? Icon(
                                  Icons.close_rounded,
                                  size: 15,
                                  color: missedRed.withValues(
                                    alpha: plannedMissed ? 1.0 : 0.75,
                                  ),
                                )
                              : isToday
                              ? Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: p.accent,
                                    shape: BoxShape.circle,
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendDot(p.accent, 'Done', p),
              const SizedBox(width: 14),
              _legendDot(missedRed, 'Missed', p),
              const SizedBox(width: 14),
              _legendDot(p.accent, 'Today', p, outlined: true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(
    Color color,
    String label,
    AppPalette p, {
    bool outlined = false,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: outlined ? Colors.transparent : color,
            border: outlined ? Border.all(color: color, width: 1.4) : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: p.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // Today card: Workout tab ka plan + aaj ka actual progress
  Widget _planCard(double e) {
    return Opacity(
      opacity: _seg(e, 0.3, 0.55),
      child: ValueListenableBuilder<List<Exercise>?>(
        valueListenable: ExerciseRepository.listNotifier,
        builder: (context, _, _) => ValueListenableBuilder<Set<String>>(
          valueListenable: ExerciseStore.todayPlan,
          builder: (context, ids, _) {
            final items = _todayItems(ids);
            final doneCount = items.where((it) => it.done).length;

            return GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'TODAY',
                          style: TextStyle(
                            color: p.accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                      if (items.isNotEmpty)
                        Text(
                          '$doneCount / ${items.length}',
                          style: TextStyle(
                            color: p.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    items.isEmpty ? 'Aaj ka plan khali hai' : "Today's workout",
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (items.isEmpty)
                    Text(
                      'Workout tab par exercises "Add to today" karo. Unka progress yahan dikhega.',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    )
                  else
                    for (var i = 0; i < items.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _rise(
                          _seg(e, 0.4 + i * 0.1, 0.75 + i * 0.1),
                          _todayRow(items[i], e, i),
                        ),
                      ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _todayRow(_TodayItem it, double e, int rowIndex) {
    final day = it.day;
    final unit = it.plan.unit;
    final hasProgress = day != null && (day.reps > 0 || day.seconds > 0);

    final subtitle = hasProgress
        ? '${day.reps} $unit${day.seconds > 0 ? '  •  ${mmss(day.seconds)}' : ''}'
        : '${it.total} x ${it.plan.targetReps} $unit';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.glass,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  it.plan.name,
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
                  subtitle,
                  style: TextStyle(
                    color: it.done ? p.accent : p.textMuted,
                    fontSize: 12,
                    fontWeight: it.done ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: List.generate(it.total, (j) {
              final filled = j < it.doneSets;
              final t = _seg(
                e,
                0.5 + rowIndex * 0.1 + j * 0.06,
                0.7 + rowIndex * 0.1 + j * 0.06,
                Curves.elasticOut,
              );

              return Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Transform.scale(
                  scale: math.max(0.01, t),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? p.accent : Colors.transparent,
                      border: Border.all(
                        color: filled ? p.accent : p.textMuted,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _challengeCard(double e, List<WorkoutRecord> hist, UserProfile prof) {
    final done = _thisWeek(hist).length;
    final target = prof.weeklyTarget;
    final p0 = _seg(e, 0.5, 0.9);
    final ratio = target == 0 ? 0.0 : _c01(done / target);

    return Opacity(
      opacity: _seg(e, 0.45, 0.7),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.bolt_rounded, color: p.onAccent, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Weekly challenge',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Finish $target workouts this week',
                        style: TextStyle(color: p.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${(done > target ? target : done)} / $target',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio * p0,
                minHeight: 8,
                backgroundColor: p.track,
                color: p.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tipCard(double e) {
    return Opacity(
      opacity: _seg(e, 0.55, 0.8),
      child: GlassCard(
        radius: 18,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.lightbulb_rounded, color: p.accent, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Keep your core tight on every rep. Slow reps build more strength.',
                style: TextStyle(color: p.textMuted, fontSize: 13, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _progressRow(double e, List<WorkoutRecord> hist) {
    final reps = hist.fold<int>(0, (a, r) => a + r.reps);

    return Opacity(
      opacity: _seg(e, 0.6, 0.85),
      child: Row(
        children: [
          Expanded(child: _statCard(p, 'Total reps', '$reps', '')),
          const SizedBox(width: 10),
          Expanded(child: _statCard(p, 'Sessions', '${hist.length}', '')),
        ],
      ),
    );
  }

  Widget _statCard(AppPalette p, String label, String value, String suffix) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: p.textMuted, fontSize: 11)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (suffix.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(
                  suffix,
                  style: TextStyle(color: p.textMuted, fontSize: 12),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color track;

  const _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.085;
    final rect = (Offset.zero & size).deflate(stroke / 2);

    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}

class _WeeklyGoalSheet extends StatefulWidget {
  final int initialTarget;

  const _WeeklyGoalSheet({required this.initialTarget});

  @override
  State<_WeeklyGoalSheet> createState() => _WeeklyGoalSheetState();
}

class _WeeklyGoalSheetState extends State<_WeeklyGoalSheet> {
  late int _target = widget.initialTarget.clamp(1, 7);

  String _paceHint(int days) {
    if (days <= 2) return 'Light start — easy to stay consistent';
    if (days <= 4) return 'Balanced habit — great for steady progress';
    if (days <= 6) return 'High consistency — strong weekly momentum';
    return 'Daily movement — stay active every day';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pop(),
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Weekly goal',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: p.surfaceHigh,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$_target ${_target == 1 ? 'day' : 'days'} / wk',
                      style: TextStyle(
                        color: p.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _paceHint(_target),
                style: TextStyle(color: p.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: p.surfaceHigh,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    for (var day = 1; day <= 7; day++) ...[
                      if (day > 1) const SizedBox(width: 4),
                      Expanded(
                        child: PressScale(
                          scale: 0.92,
                          onTap: () {
                            SettingsStore.hapticSelection();
                            setState(() => _target = day);
                            ProfileStore.profile.value = ProfileStore
                                .profile
                                .value
                                .copyWith(weeklyTarget: day);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOutCubic,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: day <= _target
                                  ? p.accent
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$day',
                              style: TextStyle(
                                color: day <= _target
                                    ? p.onAccent
                                    : p.textMuted,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              PressScale(
                scale: 0.97,
                onTap: () {
                  SettingsStore.hapticHeavy();
                  Navigator.of(context).pop();
                },
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'Done',
                    style: TextStyle(
                      color: p.onAccent,
                      fontSize: 14,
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
}
