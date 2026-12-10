import 'exercise_model.dart';

String mmss(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

String fmtKg(double kg) {
  if (kg <= 0) return '0';
  final rounded = kg.roundToDouble();
  return (kg - rounded).abs() < 0.01
      ? '${rounded.toInt()}'
      : kg.toStringAsFixed(1);
}

class SetLog {
  int reps;
  double weight; // kg (0 = bodyweight)
  bool done = false;

  SetLog(this.reps, {this.weight = 0});
}

class PlannedExercise {
  final Exercise exercise;
  final bool timed;
  final int targetReps;
  final List<SetLog> logs;
  final String? lastHint;
  final bool progressed;

  PlannedExercise._({
    required this.exercise,
    required this.timed,
    required this.targetReps,
    required this.logs,
    this.lastHint,
    this.progressed = false,
  });

  // Plank jaisi hold exercises seconds mein track hoti hain
  factory PlannedExercise.from(Exercise ex) {
    final timed = isTimedExercise(ex.name);
    final sets = timed ? 2 : 3;
    final target = timed ? 30 : 10;
    return PlannedExercise._(
      exercise: ex,
      timed: timed,
      targetReps: target,
      logs: List.generate(sets, (_) => SetLog(target)),
    );
  }

  factory PlannedExercise.custom(
    Exercise ex, {
    required int sets,
    required int targetReps,
    double initialWeight = 0,
    String? lastHint,
    bool progressed = false,
  }) {
    final timed = isTimedExercise(ex.name);
    final safeSets = sets.clamp(1, 10);
    final safeTarget = targetReps.clamp(1, 300);
    return PlannedExercise._(
      exercise: ex,
      timed: timed,
      targetReps: safeTarget,
      lastHint: lastHint,
      progressed: progressed,
      logs: List.generate(
        safeSets,
        (_) => SetLog(safeTarget, weight: initialWeight),
      ),
    );
  }

  static bool isTimedExercise(String name) {
    final n = name.toLowerCase();
    return n.contains('plank') || n.contains('hold') || n.contains('wall sit');
  }

  String get name => exercise.name;
  String get unit => timed ? 'sec' : 'reps';
  int get doneSets => logs.where((s) => s.done).length;
  int get doneReps => logs.where((s) => s.done).fold(0, (a, s) => a + s.reps);
  double get maxWeight => logs
      .where((s) => s.done)
      .fold<double>(0, (m, s) => s.weight > m ? s.weight : m);
  double get doneVolume => logs
      .where((s) => s.done)
      .fold<double>(0, (a, s) => a + s.weight * s.reps);
}
