import 'exercise_model.dart';

String mmss(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

class SetLog {
  int reps;
  bool done = false;

  SetLog(this.reps);
}

class PlannedExercise {
  final Exercise exercise;
  final bool timed;
  final int targetReps;
  final List<SetLog> logs;

  PlannedExercise._({
    required this.exercise,
    required this.timed,
    required this.targetReps,
    required this.logs,
  });

  // Plank jaisi hold exercises seconds mein track hoti hain
  factory PlannedExercise.from(Exercise ex) {
    final n = ex.name.toLowerCase();
    final timed =
        n.contains('plank') || n.contains('hold') || n.contains('wall sit');
    final sets = timed ? 2 : 3;
    final target = timed ? 30 : 10;
    return PlannedExercise._(
      exercise: ex,
      timed: timed,
      targetReps: target,
      logs: List.generate(sets, (_) => SetLog(target)),
    );
  }

  String get name => exercise.name;
  String get unit => timed ? 'sec' : 'reps';
  int get doneSets => logs.where((s) => s.done).length;
  int get doneReps => logs.where((s) => s.done).fold(0, (a, s) => a + s.reps);
}