import 'exercise_model.dart';
import 'exercise_repository.dart';
import 'session_store.dart';

class MuscleGroupStat {
  final String group;
  final int sets;
  final int? daysAgo;

  const MuscleGroupStat({
    required this.group,
    required this.sets,
    this.daysAgo,
  });

  bool get fresh => sets == 0 || (daysAgo != null && daysAgo! >= 2);
}

class MuscleBalance {
  MuscleBalance._();

  static const List<String> groups = [
    'Chest',
    'Back',
    'Legs',
    'Core',
    'Arms',
    'Shoulders',
  ];

  static List<MuscleGroupStat> thisWeek(List<WorkoutRecord> hist) {
    final now = DateTime.now();
    final today = SessionStore.dayOf(now);
    final monday = today.subtract(Duration(days: now.weekday - 1));

    final all = ExerciseRepository.cached ?? const <Exercise>[];
    final byId = {for (final ex in all) ex.id: ex.group};

    final sets = <String, int>{for (final g in groups) g: 0};
    final lastDay = <String, DateTime>{};

    for (final r in hist) {
      if (r.date.isBefore(monday)) continue;
      final day = SessionStore.dayOf(r.date);
      for (final e in r.entries) {
        final g = byId[e.name];
        if (g == null || !sets.containsKey(g)) continue;
        sets[g] = (sets[g] ?? 0) + e.doneSets;
        final prev = lastDay[g];
        if (prev == null || day.isAfter(prev)) lastDay[g] = day;
      }
    }

    return groups.map((g) {
      final ld = lastDay[g];
      final ago = ld == null ? null : today.difference(ld).inDays;
      return MuscleGroupStat(
        group: g,
        sets: sets[g] ?? 0,
        daysAgo: ago,
      );
    }).toList();
  }
}
