import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/circular_reveal_route.dart';
import '../../core/widgets/exercise_frames.dart';
import '../../core/widgets/glass_card.dart';
import '../../data/exercise_model.dart';
import '../../data/exercise_repository.dart';
import '../../data/session_models.dart';
import '../../data/session_store.dart';
import '../session/session_launcher.dart';
import '../tabs/exercise_detail_sheet.dart';

const List<String> _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> _months = [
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

String _dateLabel(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

String _hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

bool isTimedName(String n) {
  final s = n.toLowerCase();
  return s.contains('plank') || s.contains('hold') || s.contains('wall sit');
}

String unitFor(String name) => isTimedName(name) ? 'sec' : 'reps';

Exercise? _findExercise(String id) {
  final all = ExerciseRepository.cached;
  if (all == null) return null;
  for (final e in all) {
    if (e.id == id) return e;
  }
  return null;
}

Future<void> openDayDetail(BuildContext context, DateTime day, {Offset? origin}) {
  return Navigator.of(context).push<void>(
    CircularRevealRoute<void>(
      origin: origin,
      builder: (_) => DayDetailScreen(day: day),
    ),
  );
}

Future<void> openExerciseDay(BuildContext context, DateTime day, String name) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => ExerciseDayScreen(day: day, name: name),
    ),
  );
}

TextStyle _labelStyle(AppPalette p) => TextStyle(
  color: p.textMuted,
  fontSize: 11,
  fontWeight: FontWeight.w800,
  letterSpacing: 1.2,
);

class _Back extends StatelessWidget {
  const _Back();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: p.surfaceHigh, shape: BoxShape.circle),
        child: Icon(Icons.arrow_back_rounded, color: p.textPrimary, size: 20),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final String label;
  final String value;

  const _Tile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: p.textMuted, fontSize: 11)),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Din ka summary
// ---------------------------------------------------------------------------

class DayDetailScreen extends StatelessWidget {
  final DateTime day;

  const DayDetailScreen({super.key, required this.day});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final now = DateTime.now();
    final isFuture = SessionStore.dayOf(day).isAfter(SessionStore.dayOf(now));

    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder<List<WorkoutRecord>>(
          valueListenable: SessionStore.history,
          builder: (context, _, __) {
            final records = SessionStore.recordsOn(day);
            final totals = SessionStore.dayTotals(day);
            final planned = SessionStore.plannedOn(day);
            final sets = totals.values.fold<int>(0, (a, e) => a + e.doneSets);
            final reps = totals.values
                .where((e) => !isTimedName(e.name))
                .fold<int>(0, (a, e) => a + e.reps);
            final secs = records.fold<int>(0, (a, r) => a + r.seconds);
            final prs = records.expand((r) => r.prs).toSet().toList();

            final String subtitle;
            if (isFuture) {
              subtitle = 'Ye din abhi nahi aaya';
            } else if (records.isNotEmpty) {
              subtitle =
                  '${records.length} session${records.length == 1 ? '' : 's'}';
            } else if (planned.isNotEmpty) {
              subtitle =
                  'Missed: ${planned.length} exercise${planned.length == 1 ? '' : 's'}';
            } else {
              subtitle = 'Koi plan ya workout nahi';
            }

            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Row(
                  children: [
                    const _Back(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _dateLabel(day),
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: TextStyle(color: p.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (!isFuture && planned.isNotEmpty) ...[
                  Text('PLAN', style: _labelStyle(p)),
                  const SizedBox(height: 10),
                  for (final id in planned)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _PlanRow(day: day, id: id),
                    ),
                  const SizedBox(height: 18),
                ],
                if (records.isEmpty)
                  GlassCard(
                    radius: 20,
                    child: Text(
                      isFuture
                          ? 'Ye din abhi nahi aaya.'
                          : planned.isEmpty
                          ? 'Is din koi plan ya workout nahi tha.'
                          : 'Is din koi workout save nahi hua. Upar plan dekho.',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  )
                else ...[
                  Row(
                    children: [
                      Expanded(
                        child: _Tile(
                          label: 'Sessions',
                          value: '${records.length}',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Tile(label: 'Sets', value: '$sets'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _Tile(label: 'Reps', value: '$reps'),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Tile(label: 'Time', value: mmss(secs)),
                      ),
                    ],
                  ),
                  if (prs.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.emoji_events_rounded, color: p.accent),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'New record: ${prs.join(', ')}',
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  Text('EXERCISES', style: _labelStyle(p)),
                  const SizedBox(height: 10),
                  for (final e in totals.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _DayExerciseRow(day: day, data: e),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

// Plan ka ek exercise: Done / Partial / Missed
class _PlanRow extends StatelessWidget {
  final DateTime day;
  final String id;

  const _PlanRow({required this.day, required this.id});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ex = _findExercise(id);
    final name = ex?.name ?? id;
    final target = ex == null ? 0 : PlannedExercise.from(ex).logs.length;
    final done = SessionStore.dayTotals(day)[id]?.doneSets ?? 0;

    final isDone = target > 0 ? done >= target : done > 0;
    final isPartial = !isDone && done > 0;

    final label = isDone
        ? 'Done'
        : isPartial
        ? 'Partial $done/$target'
        : 'Missed';
    final color = isDone
        ? p.accent
        : isPartial
        ? p.textPrimary
        : p.textDim;
    final icon = isDone
        ? Icons.check_circle_rounded
        : isPartial
        ? Icons.timelapse_rounded
        : Icons.cancel_outlined;

    return GestureDetector(
      onTap: () => openExerciseDay(context, day, id),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayExerciseRow extends StatelessWidget {
  final DateTime day;
  final ExerciseDay data;

  const _DayExerciseRow({required this.day, required this.data});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ex = _findExercise(data.name);
    final url = (ex != null && ex.imageUrls.isNotEmpty)
        ? ex.imageUrls.first
        : null;
    final unit = unitFor(data.name);

    return GestureDetector(
      onTap: () => openExerciseDay(context, day, data.name),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 56,
                height: 56,
                child: ExerciseImage(url: url, cacheWidth: 160),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${data.doneSets} sets  •  ${data.reps} $unit'
                    '${data.seconds > 0 ? '  •  ${mmss(data.seconds)}' : ''}',
                    style: TextStyle(color: p.textMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.textMuted),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ek exercise ka us din ka detail
// ---------------------------------------------------------------------------

class ExerciseDayScreen extends StatelessWidget {
  final DateTime day;
  final String name;

  const ExerciseDayScreen({super.key, required this.day, required this.name});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final ex = _findExercise(name);
    final unit = unitFor(name);

    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder<List<WorkoutRecord>>(
          valueListenable: SessionStore.history,
          builder: (context, _, __) {
            final sessions = SessionStore.exerciseOn(day, name);
            final sets = sessions.fold<int>(0, (a, s) => a + s.$2.doneSets);
            final reps = sessions.fold<int>(0, (a, s) => a + s.$2.reps);
            final secs = sessions.fold<int>(0, (a, s) => a + s.$2.seconds);
            final target = ex == null
                ? 0
                : PlannedExercise.from(ex).logs.length;
            final complete = target > 0 && sets >= target;
            final isToday = SessionStore.sameDay(day, DateTime.now());

            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Row(
                  children: [
                    const _Back(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _dateLabel(day),
                        style: TextStyle(color: p.textMuted, fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (ex != null) ...[
                  ExerciseCarousel(urls: ex.imageUrls, height: 200),
                  const SizedBox(height: 16),
                ],
                Text(
                  name,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                _statusPill(
                  p,
                  complete: complete,
                  started: sessions.isNotEmpty,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _Tile(
                        label: 'Sets',
                        value: target > 0 ? '$sets / $target' : '$sets',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Tile(
                        label: unit == 'sec' ? 'Hold' : 'Reps',
                        value: '$reps',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Tile(label: 'Time', value: mmss(secs)),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                if (sessions.isEmpty)
                  GlassCard(
                    radius: 20,
                    child: Text(
                      'Is din ye exercise nahi hua.',
                      style: TextStyle(color: p.textMuted, fontSize: 13),
                    ),
                  )
                else ...[
                  Text('SESSIONS', style: _labelStyle(p)),
                  const SizedBox(height: 10),
                  for (final s in sessions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _sessionRow(p, s.$1, s.$2, unit),
                    ),
                ],
                const SizedBox(height: 22),
                _actionButton(
                  context,
                  p,
                  ex: ex,
                  complete: complete,
                  isToday: isToday,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _statusPill(
    AppPalette p, {
    required bool complete,
    required bool started,
  }) {
    final text = complete
        ? 'Complete'
        : started
        ? 'In progress'
        : 'Not done';
    final bg = complete ? p.accent : p.surfaceHigh;
    final fg = complete ? p.onAccent : p.textMuted;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _sessionRow(
    AppPalette p,
    WorkoutRecord r,
    ExerciseDay e,
    String unit,
  ) {
    final isPr = r.prs.contains(name);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Text(
            _hhmm(r.date),
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${e.doneSets} sets  •  ${e.reps} $unit  •  ${mmss(e.seconds)}',
              style: TextStyle(color: p.textMuted, fontSize: 12),
            ),
          ),
          if (isPr)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: p.accent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'PR',
                style: TextStyle(
                  color: p.onAccent,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Complete: exercise detail khulta hai. Incomplete: sirf is exercise ka session.
  Widget _actionButton(
    BuildContext context,
    AppPalette p, {
    required Exercise? ex,
    required bool complete,
    required bool isToday,
  }) {
    if (ex == null) return const SizedBox.shrink();

    final label = complete
        ? 'Open exercise'
        : (isToday ? 'Continue exercise' : 'Start this exercise');

    return GestureDetector(
      onTap: () {
        if (complete) {
          showExerciseDetail(context, ex);
        } else {
          startWorkoutSession(context, onlyIds: [ex.id]);
        }
      },
      child: Container(
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.accent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: p.onAccent,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
