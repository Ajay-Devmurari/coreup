import 'exercise_model.dart';
import 'session_models.dart';
import 'session_store.dart';

// Rule-based progression: pichle session ke base par agle workout ka target suggest karta hai.
class ProgressionEngine {
  ProgressionEngine._();

  static PlannedExercise build(
    Exercise ex, {
    int? sets,
    int? targetReps,
  }) {
    final timed = PlannedExercise.isTimedExercise(ex.name);
    final baseSets = sets ?? (timed ? 2 : 3);
    final baseTarget = targetReps ?? (timed ? 30 : 10);
    final prev = SessionStore.lastEntryFor(ex.name);

    if (prev == null) {
      return PlannedExercise.custom(
        ex,
        sets: baseSets,
        targetReps: baseTarget,
      );
    }

    final unit = timed ? 'sec' : 'reps';
    final wTag = prev.maxWeight > 0 ? ' • ${fmtKg(prev.maxWeight)} kg' : '';
    final hint = 'Last: ${prev.doneSets} sets • ${prev.reps} $unit$wTag';

    var nextTarget = baseTarget;
    var progressed = false;

    final prevAvg = prev.doneSets > 0 ? (prev.reps / prev.doneSets).floor() : 0;
    if (prev.doneSets >= baseSets && prevAvg >= baseTarget) {
      final step = timed ? 5 : 2;
      final cap = timed ? 120 : 40;
      if (prevAvg < cap) {
        final bumped = prevAvg + step;
        nextTarget = bumped > cap ? cap : bumped;
        progressed = nextTarget > baseTarget;
      }
    }

    return PlannedExercise.custom(
      ex,
      sets: baseSets,
      targetReps: nextTarget,
      initialWeight: prev.maxWeight,
      lastHint: hint,
      progressed: progressed,
    );
  }
}
