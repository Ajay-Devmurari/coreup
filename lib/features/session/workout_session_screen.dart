import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/exercise_frames.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/exercise_store.dart';
import '../../data/routine_store.dart';
import '../../data/session_models.dart';
import '../../data/session_store.dart';
import '../../data/settings_store.dart';
import '../tabs/exercise_detail_sheet.dart';
import 'workout_session_controller.dart';
import 'workout_summary_screen.dart';

class WorkoutSessionScreen extends StatefulWidget {
  final List<PlannedExercise> plan;
  final String? routineId;
  final VoidCallback? onCompleted;

  const WorkoutSessionScreen({
    super.key,
    required this.plan,
    this.routineId,
    this.onCompleted,
  });

  @override
  State<WorkoutSessionScreen> createState() => _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends State<WorkoutSessionScreen> {
  late final WorkoutSessionController _c = WorkoutSessionController(
    plan: widget.plan,
    bestReps: SessionStore.bestSnapshot(),
    bestWeights: SessionStore.bestWeightSnapshot(),
  );
  final DateTime _startedAt = DateTime.now();
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(_onChange);
  }

  @override
  void dispose() {
    _c.removeListener(_onChange);
    _c.dispose();
    super.dispose();
  }

  void _onChange() {
    if (!_c.finished || _navigated) return;
    _navigated = true;

    final record = WorkoutRecord(
      date: _startedAt,
      seconds: _c.elapsedSeconds,
      sets: _c.doneSets,
      reps: _c.totalReps,
      volume: _c.totalVolume,
      exercises: widget.plan.map((p) => p.name).toList(),
      prs: List<String>.of(_c.newPrs),
      entries: _c.todayEntries(),
    );

    SessionStore.save(
      record,
      _c.bestAfter,
      bestWeights: _c.bestWeightAfter,
    );
    final completedIds = widget.plan
        .where((p) => p.doneSets >= p.logs.length)
        .map((p) => p.exercise.id)
        .toList();
    ExerciseStore.markDoneToday(completedIds);
    if (widget.routineId != null &&
        completedIds.length >= widget.plan.length) {
      RoutineStore.markDoneToday(widget.routineId!);
    }
    widget.onCompleted?.call();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) =>
            WorkoutSummaryScreen(record: record, planned: widget.plan),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  Future<void> _confirmEnd() async {
    if (!_c.started && _c.doneSets == 0) {
      Navigator.of(context).pop();
      return;
    }
    final p = context.pal;

    final end = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        title: Text(
          'End workout?',
          style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Progress for this session will not be saved.',
          style: TextStyle(color: p.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Keep going', style: TextStyle(color: p.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'End',
              style: TextStyle(color: p.accent, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    if (end == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: ListenableBuilder(
        listenable: _c,
        builder: (context, _) {
          final p = context.pal;

          return Column(
            children: [
              if (_c.resting)
                Padding(
                  padding: EdgeInsets.fromLTRB(20, topPad + 8, 20, 14),
                  child: Column(
                    children: [
                      _topBar(p),
                      const SizedBox(height: 14),
                      _progressBar(p),
                    ],
                  ),
                ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 360),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: child,
                  ),
                  child: _c.resting
                      ? Padding(
                          key: ValueKey('rest-${_c.exerciseIndex}-${_c.setIndex}'),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _restView(p),
                        )
                      : _workView(p, topPad: topPad),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20, 10, 20, bottomPad + 16),
                child: _bottom(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _topBar(AppPalette p, {bool overlay = false}) {
    final waitingStart = !_c.started;
    final badgeText = waitingStart
        ? 'READY'
        : (_c.paused ? 'PAUSED' : null);

    return Row(
      children: [
        _RoundIcon(
          icon: Icons.close_rounded,
          onTap: _confirmEnd,
          bgColor: overlay ? Colors.black.withValues(alpha: 0.45) : null,
          fgColor: overlay ? Colors.white : null,
        ),
        Expanded(
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: overlay
                    ? Colors.black.withValues(alpha: 0.48)
                    : p.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: overlay
                      ? Colors.white.withValues(alpha: 0.16)
                      : (waitingStart || _c.paused
                            ? p.track
                            : p.accent.withValues(alpha: 0.22)),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: overlay
                          ? (waitingStart || _c.paused
                                ? Colors.white54
                                : Colors.white)
                          : (waitingStart || _c.paused ? p.textDim : p.accent),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    mmss(_c.elapsedSeconds),
                    style: TextStyle(
                      color: overlay
                          ? Colors.white
                          : (waitingStart ? p.textMuted : p.textPrimary),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (badgeText != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      badgeText,
                      style: TextStyle(
                        color: overlay ? Colors.white70 : p.textMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        _RoundIcon(
          icon: waitingStart || _c.paused
              ? Icons.play_arrow_rounded
              : Icons.pause_rounded,
          onTap: _c.togglePause,
          bgColor: overlay ? Colors.black.withValues(alpha: 0.45) : null,
          fgColor: overlay ? Colors.white : null,
        ),
      ],
    );
  }

  // Har set ek segment: done accent, current halka accent, baaki dim
  Widget _progressBar(AppPalette p, {bool overlay = false}) {
    final total = _c.totalSets;
    final done = _c.doneSets;

    return Row(
      children: [
        for (var i = 0; i < total; i++) ...[
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              height: 5,
              decoration: BoxDecoration(
                color: overlay
                    ? (i < done
                          ? Colors.white
                          : (i == done
                                ? Colors.white.withValues(alpha: 0.55)
                                : Colors.white.withValues(alpha: 0.22)))
                    : (i < done
                          ? p.accent
                          : (i == done
                                ? p.accent.withValues(alpha: 0.4)
                                : p.surfaceHigh)),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          if (i < total - 1) const SizedBox(width: 4),
        ],
      ],
    );
  }

  Widget _workView(AppPalette p, {required double topPad}) {
    final ex = _c.current;
    final reps = _c.currentSet.reps;
    final heroHeight = (MediaQuery.sizeOf(context).height * 0.38).clamp(
      270.0,
      360.0,
    );

    return SingleChildScrollView(
      key: ValueKey('work-${_c.exerciseIndex}-${_c.setIndex}'),
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          _FullBleedExerciseHero(
            key: ValueKey('img-${_c.exerciseIndex}'),
            urls: ex.exercise.imageUrls,
            height: heroHeight + topPad,
            topOverlay: Padding(
              padding: EdgeInsets.fromLTRB(16, topPad + 8, 16, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _topBar(p, overlay: true),
                  const SizedBox(height: 12),
                  _progressBar(p, overlay: true),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
            child: Column(
              children: [
          Text(
            ex.name,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Set ${_c.setIndex + 1} of ${ex.logs.length}  •  Target ${ex.targetReps} ${ex.unit}',
                style: TextStyle(color: p.textMuted, fontSize: 13),
              ),
              const SizedBox(width: 8),
              PressScale(
                scale: 0.92,
                onTap: () {
                  SettingsStore.hapticSelection();
                  _c.addExtraSet();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceHigh,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '+ Set',
                    style: TextStyle(
                      color: p.accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (ex.lastHint != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: p.surfaceHigh,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ex.lastHint!,
                    style: TextStyle(
                      color: p.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (ex.progressed) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: p.accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        ex.timed ? '+5s up' : '+2 up',
                        style: TextStyle(
                          color: p.onAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RoundIcon(
                icon: Icons.remove_rounded,
                size: 52,
                onTap: () {
                  HapticFeedback.selectionClick();
                  if (ex.timed && _c.started) {
                    _c.adjustActiveSetSeconds(-5);
                  } else {
                    _c.adjustReps(-1);
                  }
                },
              ),
              const SizedBox(width: 26),
              SizedBox(
                width: 132,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Column(
                    key: ValueKey(
                      ex.timed && _c.started ? _c.setSecondsLeft : reps,
                    ),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        ex.timed
                            ? mmss(_c.started ? _c.setSecondsLeft : reps)
                            : '$reps',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: ex.timed ? 54 : 72,
                          fontWeight: FontWeight.w900,
                          height: 1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ex.timed
                            ? (_c.started ? 'remaining' : 'exercise time')
                            : ex.unit,
                        style: TextStyle(color: p.textMuted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 26),
              _RoundIcon(
                icon: Icons.add_rounded,
                size: 52,
                onTap: () {
                  HapticFeedback.selectionClick();
                  if (ex.timed && _c.started) {
                    _c.adjustActiveSetSeconds(5);
                  } else {
                    _c.adjustReps(1);
                  }
                },
              ),
            ],
          ),
          if (_c.isTimedSet && (_c.started || !ex.timed)) ...[
            const SizedBox(height: 14),
            _exerciseCountdownStrip(p, isHold: ex.timed),
          ],
          const SizedBox(height: 14),
          _weightStepper(p, _c.currentSet.weight),
          const SizedBox(height: 10),
          _timingControlsRow(context, p, ex),
          const SizedBox(height: 10),
          _noteChip(context, p, ex.name),
          const SizedBox(height: 18),
          _FormCues(steps: ex.exercise.instructions),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _exerciseCountdownStrip(AppPalette p, {required bool isHold}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.track),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.timer_outlined, size: 15, color: p.accent),
              const SizedBox(width: 6),
              Text(
                isHold ? 'Hold timer' : 'Set timer',
                style: TextStyle(
                  color: p.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (!isHold) ...[
                _miniStep(p, '-5s', () => _c.adjustActiveSetSeconds(-5)),
                const SizedBox(width: 6),
                Text(
                  mmss(_c.setSecondsLeft),
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 6),
                _miniStep(p, '+5s', () => _c.adjustActiveSetSeconds(5)),
              ] else
                Text(
                  'Auto-completes at 00:00',
                  style: TextStyle(color: p.textMuted, fontSize: 11),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _c.setCountdownProgress,
              minHeight: 5,
              backgroundColor: p.surfaceHigh,
              color: p.accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStep(AppPalette p, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        SettingsStore.hapticSelection();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: p.surfaceHigh,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: p.accent,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _timingControlsRow(
    BuildContext context,
    AppPalette p,
    PlannedExercise ex,
  ) {
    final timerVal = _c.setTimerTargetSeconds;
    final restVal = _c.restSeconds;

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        _timingPill(
          p,
          icon: Icons.timer_outlined,
          label: ex.timed
              ? 'Hold ${timerVal}s'
              : (timerVal > 0 ? 'Timer ${timerVal}s' : 'Set timer: Off'),
          active: _c.isTimedSet,
          onTap: () => _openTimerSheet(context, forExercise: true),
        ),
        _timingPill(
          p,
          icon: Icons.hourglass_bottom_rounded,
          label: restVal <= 0 ? 'Rest: Off' : 'Rest ${restVal}s',
          active: restVal > 0,
          onTap: () => _openTimerSheet(context, forExercise: false),
        ),
      ],
    );
  }

  Widget _timingPill(
    AppPalette p, {
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return PressScale(
      scale: 0.96,
      onTap: () {
        SettingsStore.hapticSelection();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: p.surfaceHigh,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? p.accent.withValues(alpha: 0.35) : p.track,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: active ? p.accent : p.textMuted),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openTimerSheet(
    BuildContext context, {
    required bool forExercise,
  }) async {
    final p = context.pal;
    final isHold = _c.current.timed;
    final minAllowed = forExercise && isHold ? 5 : 0;
    var temp = forExercise ? _c.setTimerTargetSeconds : _c.restSeconds;
    if (temp < minAllowed) temp = minAllowed;

    final presets = forExercise
        ? (isHold ? const [20, 30, 45, 60, 90] : const [0, 20, 30, 45, 60, 90])
        : const [0, 15, 30, 45, 60, 90, 120];

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(26),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  forExercise ? 'Exercise timer' : 'Rest duration',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  forExercise
                      ? 'Set apna custom countdown timer — 0 hone par auto set done.'
                      : 'Har set ke baad kitna rest chahiye (0s = koi rest nahi).',
                  style: TextStyle(color: p.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _RoundIcon(
                      icon: Icons.remove_rounded,
                      size: 42,
                      onTap: () {
                        SettingsStore.hapticSelection();
                        setSheet(() {
                          temp = (temp - 5).clamp(minAllowed, 300);
                        });
                      },
                    ),
                    SizedBox(
                      width: 110,
                      child: Center(
                        child: Text(
                          temp == 0 ? 'Off' : '${temp}s',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    _RoundIcon(
                      icon: Icons.add_rounded,
                      size: 42,
                      onTap: () {
                        SettingsStore.hapticSelection();
                        setSheet(() {
                          temp = (temp + 5).clamp(minAllowed, 300);
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final v in presets)
                      GestureDetector(
                        onTap: () {
                          SettingsStore.hapticSelection();
                          setSheet(() => temp = v);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: temp == v ? p.accent : p.surfaceHigh,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            v == 0 ? 'Off' : '${v}s',
                            style: TextStyle(
                              color: temp == v ? p.onAccent : p.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                _PressButton(
                  label: 'Apply',
                  onTap: () {
                    if (forExercise) {
                      _c.setExerciseTimerSeconds(temp);
                    } else {
                      _c.setRestDuration(temp);
                    }
                    Navigator.of(ctx).pop();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _weightStepper(AppPalette p, double weight) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RoundIcon(
            icon: Icons.remove_rounded,
            size: 32,
            onTap: () {
              HapticFeedback.selectionClick();
              _c.adjustWeight(weight <= 5 ? -1.0 : -2.5);
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(
              weight <= 0 ? 'Bodyweight (0 kg)' : '${fmtKg(weight)} kg',
              style: TextStyle(
                color: weight <= 0 ? p.textMuted : p.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          _RoundIcon(
            icon: Icons.add_rounded,
            size: 32,
            onTap: () {
              HapticFeedback.selectionClick();
              _c.adjustWeight(weight < 5 ? 1.0 : 2.5);
            },
          ),
        ],
      ),
    );
  }

  Widget _noteChip(BuildContext context, AppPalette p, String exerciseName) {
    return ValueListenableBuilder<Map<String, String>>(
      valueListenable: SessionStore.notes,
      builder: (context, _, _) {
        final note = SessionStore.noteFor(exerciseName);
        return PressScale(
          scale: 0.96,
          onTap: () {
            SettingsStore.hapticSelection();
            showExerciseNoteSheet(context, exerciseName);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: p.surfaceHigh,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.sticky_note_2_outlined,
                  size: 14,
                  color: note.isEmpty ? p.textMuted : p.accent,
                ),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 230),
                  child: Text(
                    note.isEmpty ? 'Add note' : note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: note.isEmpty ? p.textMuted : p.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _restView(AppPalette p) {
    final next = _c.current;

    return Column(
      key: ValueKey('rest-${_c.exerciseIndex}-${_c.setIndex}'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 1, end: _c.restProgress),
          duration: const Duration(milliseconds: 220),
          builder: (context, v, _) => SizedBox(
            width: 230,
            height: 230,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(230, 230),
                  painter: _RestRingPainter(
                    progress: v,
                    track: p.surfaceHigh,
                    fg: p.accent,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${_c.restSecondsLeft}',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 72,
                        fontWeight: FontWeight.w900,
                        height: 1,
                      ),
                    ),
                    Text(
                      'REST BETWEEN SETS',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text('Up next', style: TextStyle(color: p.textMuted, fontSize: 12)),
        const SizedBox(height: 4),
        Text(
          '${next.name}  •  set ${_c.setIndex + 1} of ${next.logs.length}',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 14),
        _timingPill(
          p,
          icon: Icons.tune_rounded,
          label: 'Edit rest (${_c.restSeconds}s)',
          active: false,
          onTap: () => _openTimerSheet(context, forExercise: false),
        ),
      ],
    );
  }

  Widget _bottom() {
    Widget child;
    if (!_c.started) {
      child = _PressButton(
        key: const ValueKey('btn-start'),
        label: 'Start workout',
        icon: Icons.play_arrow_rounded,
        onTap: _c.startSession,
      );
    } else if (_c.paused) {
      child = _PressButton(
        key: const ValueKey('btn-resume'),
        label: 'Resume',
        icon: Icons.play_arrow_rounded,
        onTap: _c.togglePause,
      );
    } else if (_c.resting) {
      child = Row(
        key: const ValueKey('btn-rest'),
        children: [
          Expanded(
            child: _PressButton(
              label: '-10s',
              secondary: true,
              onTap: () => _c.addRest(-10),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _PressButton(
              label: '+10s',
              secondary: true,
              onTap: () => _c.addRest(10),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: _PressButton(
              label: 'Next set',
              icon: Icons.skip_next_rounded,
              onTap: _c.skipRest,
            ),
          ),
        ],
      );
    } else {
      child = _PressButton(
        key: const ValueKey('btn-done'),
        label: 'Set done',
        icon: Icons.check_rounded,
        onTap: _c.completeSet,
      );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: child,
    );
  }
}

class _RoundIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final Color? bgColor;
  final Color? fgColor;

  const _RoundIcon({
    required this.icon,
    required this.onTap,
    this.size = 44,
    this.bgColor,
    this.fgColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bgColor ?? p.surfaceHigh,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: fgColor ?? p.textPrimary,
          size: size * 0.46,
        ),
      ),
    );
  }
}

// Tap par halka scale down, aur release par action
class _PressButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool secondary;

  const _PressButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.secondary = false,
  });

  @override
  State<_PressButton> createState() => _PressButtonState();
}

class _PressButtonState extends State<_PressButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final fg = widget.secondary ? p.textPrimary : p.onAccent;

    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _down ? 0.96 : 1,
        duration: const Duration(milliseconds: 120),
        child: Container(
          height: 58,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.secondary ? p.surfaceHigh : p.accent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: TextStyle(
                  color: fg,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (widget.icon != null) ...[
                const SizedBox(width: 8),
                Icon(widget.icon, color: fg, size: 22),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// Form cues: tap karne par steps khulte hain
class _FormCues extends StatefulWidget {
  final List<String> steps;

  const _FormCues({required this.steps});

  @override
  State<_FormCues> createState() => _FormCuesState();
}

class _FormCuesState extends State<_FormCues> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final preview = widget.steps.take(3).toList();

    return GestureDetector(
      onTap: () => setState(() => _open = !_open),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Form cues',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 280),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: p.textMuted,
                    ),
                  ),
                ],
              ),
              if (_open) ...[
                const SizedBox(height: 10),
                for (var i = 0; i < preview.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '${i + 1}. ${preview[i]}',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RestRingPainter extends CustomPainter {
  final double progress;
  final Color track;
  final Color fg;

  const _RestRingPainter({
    required this.progress,
    required this.track,
    required this.fg,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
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
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = fg
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RestRingPainter old) =>
      old.progress != progress || old.track != track || old.fg != fg;
}

class _FullBleedExerciseHero extends StatefulWidget {
  final List<String> urls;
  final double height;
  final Widget topOverlay;

  const _FullBleedExerciseHero({
    super.key,
    required this.urls,
    required this.height,
    required this.topOverlay,
  });

  @override
  State<_FullBleedExerciseHero> createState() => _FullBleedExerciseHeroState();
}

class _FullBleedExerciseHeroState extends State<_FullBleedExerciseHero> {
  final PageController _pc = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _openFullscreen(BuildContext context) {
    if (widget.urls.isEmpty) return;
    final modalPc = PageController(initialPage: _page);
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black.withValues(alpha: 0.94),
        pageBuilder: (ctx, _, _) => Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              PageView.builder(
                controller: modalPc,
                itemCount: widget.urls.length,
                itemBuilder: (_, i) => InteractiveViewer(
                  minScale: 1.0,
                  maxScale: 3.5,
                  child: Center(
                    child: ExerciseImage(
                      url: widget.urls[i],
                      cacheWidth: 1080,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: GestureDetector(
                    onTap: () => Navigator.of(ctx).pop(),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(modalPc.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final count = widget.urls.length;

    return SizedBox(
      width: double.infinity,
      height: widget.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (count == 0)
            ColoredBox(color: p.surfaceHigh)
          else
            PageView.builder(
              controller: _pc,
              itemCount: count,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) => ExerciseImage(
                url: widget.urls[i],
                cacheWidth: 960,
              ),
            ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.28, 0.65, 1.0],
                  colors: [
                    Colors.black.withValues(alpha: 0.45),
                    Colors.transparent,
                    p.background.withValues(alpha: 0.35),
                    p.background,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: widget.topOverlay,
          ),
          if (count > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(count, (i) {
                  final active = i == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: active ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: active ? p.accent : p.textDim,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),
          if (count > 0)
            Positioned(
              right: 14,
              bottom: 12,
              child: GestureDetector(
                onTap: () => _openFullscreen(context),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.fullscreen_rounded,
                    size: 19,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}