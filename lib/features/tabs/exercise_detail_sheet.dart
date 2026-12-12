import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/exercise_frames.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/exercise_model.dart';
import '../../data/exercise_store.dart';
import '../../data/session_models.dart';
import '../../data/session_store.dart';
import '../../data/settings_store.dart';

Future<void> showExerciseDetail(BuildContext context, Exercise exercise) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _ExerciseDetailSheet(exercise: exercise),
  );
}

Future<void> showExerciseNoteSheet(BuildContext context, String exerciseName) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _ExerciseNoteSheet(exerciseName: exerciseName),
  );
}

class _ExerciseDetailSheet extends StatelessWidget {
  final Exercise exercise;

  const _ExerciseDetailSheet({required this.exercise});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final maxH = MediaQuery.sizeOf(context).height * 0.92;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _SheetHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        exercise.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _FavButton(id: exercise.id),
                    const SizedBox(width: 8),
                    _CircleButton(
                      icon: Icons.close_rounded,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExerciseCarousel(urls: exercise.imageUrls, height: 260),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _Pill(text: exercise.levelLabel),
                          _Pill(text: exercise.equipmentLabel),
                          if (exercise.force != null)
                            _Pill(text: _cap(exercise.force!)),
                          if (exercise.mechanic != null)
                            _Pill(text: _cap(exercise.mechanic!)),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _ProgressAndNoteSection(exerciseName: exercise.id),
                      const SizedBox(height: 20),
                      _label(p, 'Muscles'),
                      const SizedBox(height: 6),
                      Text(
                        exercise.muscleLabel,
                        style: TextStyle(color: p.textPrimary, fontSize: 14),
                      ),
                      if (exercise.secondaryMuscles.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Also works: ${exercise.secondaryMuscles.map(_cap).join(', ')}',
                          style: TextStyle(color: p.textMuted, fontSize: 13),
                        ),
                      ],
                      const SizedBox(height: 22),
                      _label(p, 'How to do it'),
                      const SizedBox(height: 12),
                      if (exercise.instructions.isEmpty)
                        Text(
                          'Steps are not listed for this exercise.',
                          style: TextStyle(color: p.textMuted, fontSize: 13),
                        ),
                      for (var i = 0; i < exercise.instructions.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 22,
                                child: Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                    color: p.accent,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  exercise.instructions[i],
                                  style: TextStyle(
                                    color: p.textPrimary,
                                    fontSize: 14,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: _AddButton(id: exercise.id),
              ),
            ],
          ),
        ),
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
}

// Handle: tap ya neeche drag karne par sheet band hoti hai
class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).pop(),
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) > 150) Navigator.of(context).pop();
      },
      child: SizedBox(
        width: double.infinity,
        height: 32,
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
    );
  }
}

class _FavButton extends StatelessWidget {
  final String id;

  const _FavButton({required this.id});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return ValueListenableBuilder<Set<String>>(
      valueListenable: ExerciseStore.favorites,
      builder: (context, favs, _) {
        final isFav = favs.contains(id);
        return _CircleButton(
          icon: isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          color: isFav ? p.accent : p.textPrimary,
          onTap: () => ExerciseStore.toggleFavorite(id),
        );
      },
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;

  const _CircleButton({required this.icon, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: p.surfaceHigh, shape: BoxShape.circle),
        child: Icon(icon, size: 20, color: color ?? p.textPrimary),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final String id;

  const _AddButton({required this.id});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return ValueListenableBuilder<Set<String>>(
      valueListenable: ExerciseStore.todayPlan,
      builder: (context, plan, _) {
        final added = plan.contains(id);
        return GestureDetector(
          onTap: () => ExerciseStore.toggleToday(id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: added ? p.surfaceHigh : p.accent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              added ? 'Added to today  •  Remove' : 'Add to today',
              style: TextStyle(
                color: added ? p.textPrimary : p.onAccent,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        );
      },
    );
  }
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class _Pill extends StatelessWidget {
  final String text;

  const _Pill({required this.text});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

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
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ProgressAndNoteSection extends StatelessWidget {
  final String exerciseName;

  const _ProgressAndNoteSection({required this.exerciseName});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final timed = PlannedExercise.isTimedExercise(exerciseName);
    final unit = timed ? 'sec' : 'reps';

    return AnimatedBuilder(
      animation: Listenable.merge([SessionStore.history, SessionStore.notes]),
      builder: (context, _) {
        final entries = SessionStore.historyFor(exerciseName);
        final bestReps = SessionStore.bestSnapshot()[exerciseName] ?? 0;
        final bestWeight = SessionStore.bestWeightSnapshot()[exerciseName] ?? 0;
        final note = SessionStore.noteFor(exerciseName);
        final recent = entries.reversed.take(4).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (entries.isNotEmpty) ...[
              Text(
                'YOUR PROGRESS',
                style: TextStyle(
                  color: p.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surfaceHigh,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _statChip(
                          p,
                          'Best',
                          bestReps > 0 ? '$bestReps $unit' : '-',
                        ),
                        const SizedBox(width: 8),
                        if (bestWeight > 0) ...[
                          _statChip(p, 'Max kg', '${fmtKg(bestWeight)} kg'),
                          const SizedBox(width: 8),
                        ],
                        _statChip(p, 'Sessions', '${entries.length}'),
                      ],
                    ),
                    if (entries.length >= 2) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 68,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: _ExerciseTrendPainter(
                            values: entries
                                .map((e) => e.entry.reps.toDouble())
                                .toList(),
                            lineColor: p.accent,
                            trackColor: p.track,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    for (var i = 0; i < recent.length; i++) ...[
                      if (i > 0) const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            _shortDate(recent[i].date),
                            style: TextStyle(
                              color: p.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${recent[i].entry.doneSets} sets • ${recent[i].entry.reps} $unit'
                            '${recent[i].entry.maxWeight > 0 ? ' • ${fmtKg(recent[i].entry.maxWeight)} kg' : ''}',
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            PressScale(
              scale: 0.98,
              onTap: () {
                SettingsStore.hapticSelection();
                showExerciseNoteSheet(context, exerciseName);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surfaceHigh,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.sticky_note_2_outlined,
                      size: 18,
                      color: note.isEmpty ? p.textMuted : p.accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        note.isEmpty
                            ? 'Add personal note (weight, form cue...)'
                            : note,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: note.isEmpty ? p.textMuted : p.textPrimary,
                          fontSize: 13,
                          fontWeight: note.isEmpty
                              ? FontWeight.w500
                              : FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.edit_rounded, size: 15, color: p.textMuted),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _statChip(AppPalette p, String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: p.textMuted, fontSize: 10)),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _shortDate(DateTime d) {
    const m = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day} ${m[d.month - 1]}';
  }
}

class _ExerciseTrendPainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;
  final Color trackColor;

  const _ExerciseTrendPainter({
    required this.values,
    required this.lineColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final recent =
        values.length > 10 ? values.sublist(values.length - 10) : values;
    var minV = recent.reduce((a, b) => a < b ? a : b);
    var maxV = recent.reduce((a, b) => a > b ? a : b);
    if ((maxV - minV).abs() < 0.1) {
      minV -= 1;
      maxV += 1;
    }

    const pad = 6.0;
    final w = size.width - pad * 2;
    final h = size.height - pad * 2;

    canvas.drawLine(
      Offset(pad, size.height - pad),
      Offset(size.width - pad, size.height - pad),
      Paint()
        ..color = trackColor
        ..strokeWidth = 1,
    );

    final pts = <Offset>[];
    for (var i = 0; i < recent.length; i++) {
      final x = pad + (w * i) / (recent.length - 1);
      final y = pad + h * (1 - (recent[i] - minV) / (maxV - minV));
      pts.add(Offset(x, y));
    }

    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final prev = pts[i - 1];
      final cur = pts[i];
      final midX = (prev.dx + cur.dx) / 2;
      path.cubicTo(midX, prev.dy, midX, cur.dy, cur.dx, cur.dy);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    for (var i = 0; i < pts.length; i++) {
      canvas.drawCircle(
        pts[i],
        i == pts.length - 1 ? 4.0 : 2.5,
        Paint()..color = lineColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ExerciseTrendPainter old) =>
      old.values != values || old.lineColor != lineColor;
}

class _ExerciseNoteSheet extends StatefulWidget {
  final String exerciseName;

  const _ExerciseNoteSheet({required this.exerciseName});

  @override
  State<_ExerciseNoteSheet> createState() => _ExerciseNoteSheetState();
}

class _ExerciseNoteSheetState extends State<_ExerciseNoteSheet> {
  late final TextEditingController _c = TextEditingController(
    text: SessionStore.noteFor(widget.exerciseName),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() {
    SettingsStore.hapticSelection();
    SessionStore.setNote(widget.exerciseName, _c.text);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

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
              const _SheetHandle(),
              const SizedBox(height: 4),
              Text(
                'Exercise note',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                widget.exerciseName,
                style: TextStyle(color: p.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _c,
                autofocus: true,
                maxLines: 3,
                style: TextStyle(color: p.textPrimary, fontSize: 14),
                cursorColor: p.accent,
                decoration: InputDecoration(
                  hintText: 'e.g. Use 7.5kg dumbbells, slow on the way down',
                  hintStyle: TextStyle(color: p.textMuted, fontSize: 13),
                  filled: true,
                  fillColor: p.surfaceHigh,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              PressScale(
                scale: 0.96,
                onTap: _save,
                child: Container(
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'Save note',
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
}