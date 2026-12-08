import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/profile_store.dart';
import '../../data/session_models.dart';
import '../../data/session_store.dart';

class WorkoutSessionController extends ChangeNotifier {
  final List<PlannedExercise> plan;
  final Map<String, int> _best;
  final Stopwatch _clock = Stopwatch();

  // Sirf kaam (set) ka time. Rest, pause aur end par ruk jaata hai.
  final Stopwatch _workWatch = Stopwatch();
  final List<int> _exerciseMs;

  Timer? _ticker;

  static const int restSeconds = 60;

  int exerciseIndex = 0;
  int setIndex = 0;
  bool resting = false;
  bool paused = false;
  bool finished = false;
  final List<String> newPrs = [];

  int _restMs = 0;
  int _restTotalMs = restSeconds * 1000;

  WorkoutSessionController({
    required this.plan,
    required Map<String, int> bestReps,
  })  : _best = Map<String, int>.from(bestReps),
        _exerciseMs = List<int>.filled(plan.length, 0) {
    _clock.start();
    _syncWork();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) => _tick());
  }

  PlannedExercise get current => plan[exerciseIndex];

  SetLog get currentSet => current.logs[setIndex];

  int get totalSets => plan.fold(0, (a, p) => a + p.logs.length);

  int get doneSets => plan.fold(0, (a, p) => a + p.doneSets);

  int get totalReps => plan.fold(0, (a, p) => a + p.doneReps);

  int get elapsedSeconds => _clock.elapsed.inSeconds;

  int get restSecondsLeft => (_restMs / 1000).ceil();

  double get restProgress => _restTotalMs == 0 ? 0 : _restMs / _restTotalMs;

  Map<String, int> get bestAfter => Map<String, int>.from(_best);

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
        HapticFeedback.mediumImpact();
      }
    }
    notifyListeners();
  }

  // Work watch chalao ya roko. Chalne ki condition: rest nahi, pause nahi, khatam nahi.
  void _syncWork() {
    final shouldRun = !resting && !paused && !finished;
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
    final v = currentSet.reps + delta * step;
    currentSet.reps = v < 0 ? 0 : (v > 999 ? 999 : v);
    notifyListeners();
  }

  void completeSet() {
    if (resting || paused || finished) return;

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

    if (setIndex < ex.logs.length - 1) {
      setIndex++;
      _startRest();
    } else if (exerciseIndex < plan.length - 1) {
      exerciseIndex++;
      setIndex = 0;
      _startRest();
    } else {
      _finish();
    }

    HapticFeedback.heavyImpact();
    _syncWork();
    notifyListeners();
  }

  void _startRest() {
    resting = true;
    _restTotalMs = restSeconds * 1000;
    _restMs = _restTotalMs;
  }

  void addRest(int seconds) {
    _restMs += seconds * 1000;
    _restTotalMs += seconds * 1000;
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