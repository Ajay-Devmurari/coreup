import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/session_models.dart';
import '../../data/session_store.dart';
import '../../data/settings_store.dart';

class WorkoutSessionController extends ChangeNotifier {
  final List<PlannedExercise> plan;
  final Map<String, int> _best;
  final Map<String, double> _bestWeight;
  final Stopwatch _clock = Stopwatch();

  // Sirf kaam (set) ka time. Rest, pause aur end par ruk jaata hai.
  final Stopwatch _workWatch = Stopwatch();
  final List<int> _exerciseMs;

  Timer? _ticker;

  int get restSeconds => SettingsStore.restSeconds.value;

  int exerciseIndex = 0;
  int setIndex = 0;
  bool started = false;
  bool resting = false;
  bool paused = false;
  bool finished = false;
  final List<String> newPrs = [];

  int _restMs = 0;
  int _restTotalMs = SettingsStore.restSeconds.value * 1000;

  // Per-set exercise countdown timer (timed holds ya optional custom timer)
  bool setTimed = false;
  int _customTimerSec = 0;
  int _setLeftMs = 0;
  int _setTotalMs = 0;

  WorkoutSessionController({
    required this.plan,
    required Map<String, int> bestReps,
    Map<String, double> bestWeights = const {},
  })  : _best = Map<String, int>.from(bestReps),
        _bestWeight = Map<String, double>.from(bestWeights),
        _exerciseMs = List<int>.filled(plan.length, 0) {
    _prepareCurrentSetTimer();
  }

  PlannedExercise get current => plan[exerciseIndex];

  SetLog get currentSet => current.logs[setIndex];

  bool get isTimedSet => setTimed;

  int get setTimerTargetSeconds =>
      current.timed ? currentSet.reps : _customTimerSec;

  int get setSecondsLeft => (_setLeftMs / 1000).ceil();

  double get setCountdownProgress =>
      _setTotalMs <= 0 ? 0 : (_setLeftMs / _setTotalMs).clamp(0.0, 1.0);

  int get totalSets => plan.fold(0, (a, p) => a + p.logs.length);

  int get doneSets => plan.fold(0, (a, p) => a + p.doneSets);

  int get totalReps => plan.fold(0, (a, p) => a + p.doneReps);

  double get totalVolume => plan.fold(0, (a, p) => a + p.doneVolume);

  int get elapsedSeconds => _clock.elapsed.inSeconds;

  int get restSecondsLeft => (_restMs / 1000).ceil();

  double get restProgress => _restTotalMs == 0 ? 0 : _restMs / _restTotalMs;

  Map<String, int> get bestAfter => Map<String, int>.from(_best);

  Map<String, double> get bestWeightAfter => Map<String, double>.from(_bestWeight);

  // Har exercise ka aaj ka session data (save ke liye)
  List<ExerciseDay> todayEntries() {
    final out = <ExerciseDay>[];
    for (var i = 0; i < plan.length; i++) {
      final p = plan[i];
      if (p.doneSets == 0 && _exerciseMs[i] == 0) continue;
      out.add(
        ExerciseDay(
          name: p.name,
          doneSets: p.doneSets,
          reps: p.doneReps,
          seconds: _exerciseMs[i] ~/ 1000,
          maxWeight: p.maxWeight,
          volume: p.doneVolume,
        ),
      );
    }
    return out;
  }

  void _tick() {
    if (finished) return;
    if (resting && !paused) {
      _restMs -= 200;
      if (_restMs <= 0) {
        _restMs = 0;
        resting = false;
        _syncWork();
        SettingsStore.hapticMedium();
        SettingsStore.playRestAlert();
      }
    } else if (started && !resting && !paused && setTimed && _setLeftMs > 0) {
      _setLeftMs -= 200;
      if (_setLeftMs <= 0) {
        _setLeftMs = 0;
        SettingsStore.playRestAlert();
        completeSet();
        return;
      }
    }
    notifyListeners();
  }

  void _prepareCurrentSetTimer() {
    if (plan.isEmpty) return;
    if (current.timed) {
      setTimed = true;
      _setTotalMs = (currentSet.reps * 1000).clamp(0, 300000);
      _setLeftMs = _setTotalMs;
    } else if (_customTimerSec > 0) {
      setTimed = true;
      _setTotalMs = _customTimerSec * 1000;
      _setLeftMs = _setTotalMs;
    } else {
      setTimed = false;
      _setTotalMs = 0;
      _setLeftMs = 0;
    }
  }

  // Work watch chalao ya roko. Chalne ki condition: started, rest nahi, pause nahi, khatam nahi.
  void _syncWork() {
    final shouldRun = started && !resting && !paused && !finished;
    if (shouldRun) {
      if (!_workWatch.isRunning) _workWatch.start();
    } else {
      _flushWork();
    }
  }

  // Ab tak ka work time current exercise mein jodo
  void _flushWork() {
    if (_workWatch.isRunning) _workWatch.stop();
    _exerciseMs[exerciseIndex] += _workWatch.elapsedMilliseconds;
    _workWatch.reset();
  }

  void adjustReps(int delta) {
    final step = current.timed ? 5 : 1;
    final minVal = current.timed ? 5 : 0;
    final maxVal = current.timed ? 300 : 999;
    final v = (currentSet.reps + delta * step).clamp(minVal, maxVal);
    currentSet.reps = v;
    if (current.timed) {
      _setTotalMs = v * 1000;
      _setLeftMs = _setTotalMs;
    }
    notifyListeners();
  }

  void setExerciseTimerSeconds(int seconds) {
    final safe = seconds.clamp(0, 300);
    if (current.timed) {
      final holdSec = safe < 5 ? 5 : safe;
      currentSet.reps = holdSec;
      setTimed = true;
      _setTotalMs = holdSec * 1000;
      _setLeftMs = _setTotalMs;
    } else {
      _customTimerSec = safe;
      setTimed = safe > 0;
      _setTotalMs = safe * 1000;
      _setLeftMs = _setTotalMs;
    }
    notifyListeners();
  }

  void adjustActiveSetSeconds(int delta) {
    if (!setTimed) return;
    final nextSec = (setSecondsLeft + delta).clamp(5, 300);
    if (current.timed) currentSet.reps = nextSec;
    if (!current.timed) _customTimerSec = nextSec;
    _setLeftMs = nextSec * 1000;
    if (_setLeftMs > _setTotalMs) _setTotalMs = _setLeftMs;
    notifyListeners();
  }

  void adjustWeight(double delta) {
    final next = (currentSet.weight + delta).clamp(0.0, 200.0);
    // Agle incomplete sets par bhi same weight carry-over karo
    for (var i = setIndex; i < current.logs.length; i++) {
      if (!current.logs[i].done) current.logs[i].weight = next;
    }
    notifyListeners();
  }

  void addExtraSet() {
    if (finished) return;
    final ex = current;
    ex.logs.add(SetLog(ex.targetReps, weight: currentSet.weight));
    notifyListeners();
  }

  void startSession() {
    if (started || finished) return;
    started = true;
    paused = false;
    _clock.start();
    _syncWork();
    _ticker ??= Timer.periodic(
      const Duration(milliseconds: 200),
      (_) => _tick(),
    );
    SettingsStore.hapticMedium();
    notifyListeners();
  }

  void completeSet() {
    if (!started || resting || paused || finished) return;

    // Index badalne se pehle is set ka time current exercise mein jodo
    _flushWork();

    final ex = current;
    final set = currentSet;
    set.done = true;

    final prev = _best[ex.name] ?? 0;
    if (set.reps > 0 && set.reps > prev) {
      _best[ex.name] = set.reps;
      if (prev > 0 && !newPrs.contains(ex.name)) newPrs.add(ex.name);
    }
    final prevW = _bestWeight[ex.name] ?? 0;
    if (set.weight > 0 && set.weight > prevW) {
      _bestWeight[ex.name] = set.weight;
      if (prevW > 0 && !newPrs.contains(ex.name)) newPrs.add(ex.name);
    }

    if (setIndex < ex.logs.length - 1) {
      setIndex++;
      _prepareCurrentSetTimer();
      _startRestOrContinue();
    } else if (exerciseIndex < plan.length - 1) {
      exerciseIndex++;
      setIndex = 0;
      _customTimerSec = 0;
      _prepareCurrentSetTimer();
      _startRestOrContinue();
    } else {
      _finish();
    }

    SettingsStore.hapticHeavy();
    _syncWork();
    notifyListeners();
  }

  void _startRestOrContinue() {
    if (restSeconds <= 0) {
      resting = false;
      _restTotalMs = 0;
      _restMs = 0;
      return;
    }
    resting = true;
    _restTotalMs = restSeconds * 1000;
    _restMs = _restTotalMs;
  }

  void setRestDuration(int seconds) {
    final safe = seconds.clamp(0, 300);
    SettingsStore.restSeconds.value = safe;
    if (resting) {
      if (safe <= 0) {
        skipRest();
        return;
      }
      _restTotalMs = safe * 1000;
      _restMs = _restTotalMs;
    }
    notifyListeners();
  }

  void addRest(int seconds) {
    if (!resting) return;
    final nextMs = _restMs + seconds * 1000;
    if (nextMs <= 0) {
      skipRest();
      return;
    }
    _restMs = nextMs.clamp(1000, 600000);
    if (_restMs > _restTotalMs) _restTotalMs = _restMs;
    notifyListeners();
  }

  void skipRest() {
    _restMs = 0;
    resting = false;
    _syncWork();
    notifyListeners();
  }

  void togglePause() {
    if (finished) return;
    if (!started) {
      startSession();
      return;
    }
    paused = !paused;
    if (paused) {
      _clock.stop();
    } else {
      _clock.start();
    }
    _syncWork();
    notifyListeners();
  }

  void _finish() {
    finished = true;
    _flushWork();
    _clock.stop();
    _ticker?.cancel();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}