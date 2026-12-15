import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/daily_challenge_store.dart';
import '../../data/exercise_model.dart';
import '../../data/exercise_repository.dart';
import '../../data/routine_store.dart';
import '../../data/session_models.dart';
import '../../data/settings_store.dart';
import '../session/session_launcher.dart';

class DailyBonusCard extends StatefulWidget {
  const DailyBonusCard({super.key});

  @override
  State<DailyBonusCard> createState() => _DailyBonusCardState();
}

class _DailyBonusCardState extends State<DailyBonusCard>
    with WidgetsBindingObserver {
  Timer? _timer;
  Timer? _fadeTimer;
  Timer? _hideTimer;
  int _leftSeconds = 0;
  bool _running = false;
  bool _started = false;
  late bool _fadingOut;
  late bool _hidden;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    DailyChallengeStore.syncDate();
    _leftSeconds = DailyChallengeStore.todayBonus.timerSeconds;
    _hidden = DailyChallengeStore.doneToday.value;
    _fadingOut = _hidden;
    DailyChallengeStore.doneToday.addListener(_onDoneChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    DailyChallengeStore.doneToday.removeListener(_onDoneChanged);
    _timer?.cancel();
    _fadeTimer?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      DailyChallengeStore.syncDate();
    }
  }

  void _onDoneChanged() {
    if (!mounted) return;
    final isDone = DailyChallengeStore.doneToday.value;
    _fadeTimer?.cancel();
    _hideTimer?.cancel();
    if (isDone) {
      _fadeTimer = Timer(const Duration(milliseconds: 1200), () {
        if (!mounted || !DailyChallengeStore.doneToday.value) return;
        setState(() => _fadingOut = true);
        _hideTimer = Timer(const Duration(milliseconds: 260), () {
          if (!mounted || !DailyChallengeStore.doneToday.value) return;
          setState(() => _hidden = true);
        });
      });
    } else {
      setState(() {
        _fadingOut = false;
        _hidden = false;
        _running = false;
        _started = false;
        _leftSeconds = DailyChallengeStore.todayBonus.timerSeconds;
      });
    }
  }

  void _showCompleteToast(AppPalette p, DailyBonus bonus, int totalDone) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          backgroundColor: p.surfaceHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Row(
            children: [
              Icon(Icons.bolt_rounded, color: p.accent, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${bonus.title} complete! New bonus tomorrow ($totalDone done)',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  void _toggleTimer(int totalSeconds) {
    SettingsStore.hapticSelection();
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }

    if (!_started || _leftSeconds <= 0) {
      _leftSeconds = totalSeconds;
    }
    _started = true;
    setState(() => _running = true);

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_leftSeconds <= 1) {
        _timer?.cancel();
        setState(() {
          _leftSeconds = 0;
          _running = false;
          _started = false;
        });
        SettingsStore.hapticHeavy();
        DailyChallengeStore.markDone();
        _showCompleteToast(
          context.pal,
          DailyChallengeStore.todayBonus,
          DailyChallengeStore.totalCompleted.value,
        );
      } else {
        setState(() => _leftSeconds -= 1);
      }
    });
  }

  Future<Exercise?> _resolveBonusExercise(DailyBonus bonus) async {
    final cached = ExerciseRepository.cached;
    if (cached != null && cached.isNotEmpty) {
      return DailyChallengeStore.matchExercise(bonus, cached);
    }
    try {
      final loaded = await ExerciseRepository.load();
      return DailyChallengeStore.matchExercise(bonus, loaded);
    } catch (_) {
      return null;
    }
  }

  Future<void> _startBonusSession(DailyBonus bonus) async {
    SettingsStore.hapticSelection();
    final ex = await _resolveBonusExercise(bonus);
    if (!mounted) return;
    if (ex == null) {
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Exercises load ho rahi hain — internet check karo.'),
          ),
        );
      return;
    }
    await startWorkoutSession(
      context,
      customItems: [
        RoutineItem(
          exerciseId: ex.id,
          sets: 1,
          targetReps: bonus.targetReps,
        ),
      ],
      onCompleted: DailyChallengeStore.markDone,
    );
  }

  void _completeNow() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _started = false;
    });
    SettingsStore.hapticHeavy();
    DailyChallengeStore.markDone();
    _showCompleteToast(
      context.pal,
      DailyChallengeStore.todayBonus,
      DailyChallengeStore.totalCompleted.value,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bonus = DailyChallengeStore.todayBonus;

    return ValueListenableBuilder<bool>(
      valueListenable: DailyChallengeStore.doneToday,
      builder: (context, done, _) => ValueListenableBuilder<int>(
        valueListenable: DailyChallengeStore.totalCompleted,
        builder: (context, totalDone, _) {
          return AnimatedSize(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: !_hidden
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: AnimatedSlide(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeInCubic,
                      offset: _fadingOut
                          ? const Offset(0, -0.18)
                          : Offset.zero,
                      child: AnimatedScale(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeInCubic,
                        scale: _fadingOut ? 0.94 : 1,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 260),
                          opacity: _fadingOut ? 0 : 1,
                          child: GlassCard(
                            radius: 24,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              switchInCurve: Curves.easeOutCubic,
                              child: done
                                  ? _doneView(p, bonus, totalDone)
                                  : _activeView(p, bonus, totalDone),
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity, height: 0),
          );
        },
      ),
    );
  }

  Widget _activeView(AppPalette p, DailyBonus bonus, int totalDone) {
    final hasTimer = bonus.timerSeconds > 0;
    final progress = hasTimer && _started
        ? 1 - (_leftSeconds / bonus.timerSeconds).clamp(0.0, 1.0)
        : 0.0;

    return Column(
      key: const ValueKey<String>('bonus_active'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: p.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bolt_rounded, size: 13, color: p.accent),
                  const SizedBox(width: 4),
                  Text(
                    'DAILY BONUS',
                    style: TextStyle(
                      color: p.accent,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            if (totalDone > 0)
              Text(
                '$totalDone done',
                style: TextStyle(
                  color: p.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          bonus.title,
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          bonus.tip,
          style: TextStyle(color: p.textMuted, fontSize: 12, height: 1.35),
        ),
        if (hasTimer && _started) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                mmss(_leftSeconds),
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: p.track,
                    color: p.accent,
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        if (hasTimer)
          Row(
            children: [
              Expanded(
                flex: 2,
                child: PressScale(
                  scale: 0.96,
                  onTap: () => _toggleTimer(bonus.timerSeconds),
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.accent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _running
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: p.onAccent,
                          size: 19,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _running
                              ? 'Pause'
                              : _started
                              ? 'Resume'
                              : 'Start ${bonus.timerSeconds}s',
                          style: TextStyle(
                            color: p.onAccent,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PressScale(
                  scale: 0.96,
                  onTap: _completeNow,
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.surfaceHigh,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'Done',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )
        else
          Row(
            children: [
              Expanded(
                flex: 3,
                child: PressScale(
                  scale: 0.96,
                  onTap: () => _startBonusSession(bonus),
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.accent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.play_arrow_rounded,
                          color: p.onAccent,
                          size: 19,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Start',
                          style: TextStyle(
                            color: p.onAccent,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: PressScale(
                  scale: 0.96,
                  onTap: _completeNow,
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.surfaceHigh,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_rounded,
                          color: p.textPrimary,
                          size: 17,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Done',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 14,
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
      ],
    );
  }

  Widget _doneView(AppPalette p, DailyBonus bonus, int totalDone) {
    return Row(
      key: const ValueKey<String>('bonus_done'),
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.accent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(Icons.check_rounded, color: p.onAccent, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DAILY BONUS COMPLETE',
                style: TextStyle(
                  color: p.accent,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                bonus.title,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$totalDone bonus${totalDone == 1 ? '' : 'es'} completed  •  New tomorrow',
                style: TextStyle(color: p.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
