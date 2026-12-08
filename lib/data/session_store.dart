import 'package:flutter/foundation.dart';

// Ek exercise ka progress (ek session ka, ya ek din ka total)
class ExerciseDay {
  final String name;
  final int doneSets;
  final int reps; // hold exercise mein seconds
  final int seconds;

  const ExerciseDay({
    required this.name,
    required this.doneSets,
    required this.reps,
    required this.seconds,
  });

  ExerciseDay plus(ExerciseDay o) => ExerciseDay(
    name: name,
    doneSets: doneSets + o.doneSets,
    reps: reps + o.reps,
    seconds: seconds + o.seconds,
  );
}

class WorkoutRecord {
  final DateTime date;
  final int seconds;
  final int sets;
  final int reps;
  final List<String> exercises;
  final List<String> prs;
  final List<ExerciseDay> entries;
  String effort;

  WorkoutRecord({
    required this.date,
    required this.seconds,
    required this.sets,
    required this.reps,
    required this.exercises,
    required this.prs,
    this.entries = const [],
    this.effort = 'Good',
  });
}

// Abhi memory mein. Database aane par yahan save hoga.
class SessionStore {
  SessionStore._();

  static final ValueNotifier<List<WorkoutRecord>> history =
  ValueNotifier<List<WorkoutRecord>>(const []);

  static final ValueNotifier<Map<String, ExerciseDay>> _today =
  ValueNotifier<Map<String, ExerciseDay>>(const {});

  static DateTime? _todayDate;

  static final Map<String, int> _bestReps = {};

  // Har din ka plan (key: yyyy-m-d). Missed days pehchanne ke liye.
  static final Map<String, List<String>> _plans = {};

  static Map<String, int> bestSnapshot() => Map<String, int>.from(_bestReps);

  static DateTime dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _key(DateTime d) => '${d.year}-${d.month}-${d.day}';

  // Aaj ka plan (order ke saath). Workout tab se har change par call hota hai.
  static void setPlanToday(List<String> ids) {
    _plans[_key(DateTime.now())] = List<String>.of(ids);
  }

  static List<String> plannedOn(DateTime day) =>
      List<String>.of(_plans[_key(day)] ?? const <String>[]);

  // Din badalne par aaj ka progress apne aap khali ho jata hai
  static void _rollToday() {
    final now = dayOf(DateTime.now());
    if (_todayDate != now) {
      _todayDate = now;
      if (_today.value.isNotEmpty) _today.value = const {};
    }
  }

  // Aaj ka exercise-wise progress (key: exercise id/naam)
  static Map<String, ExerciseDay> get todayLog {
    _rollToday();
    return _today.value;
  }

  static void save(WorkoutRecord r, Map<String, int> bests) {
    _bestReps
      ..clear()
      ..addAll(bests);

    _rollToday();
    if (sameDay(r.date, DateTime.now())) {
      final next = Map<String, ExerciseDay>.from(_today.value);
      for (final e in r.entries) {
        final prev = next[e.name];
        next[e.name] = prev == null ? e : prev.plus(e);
      }
      _today.value = next;
    }

    history.value = [r, ...history.value];
  }

  // Kisi bhi din ke sab sessions
  static List<WorkoutRecord> recordsOn(DateTime day) =>
      history.value.where((r) => sameDay(r.date, day)).toList();

  // Kisi bhi din ka exercise-wise total
  static Map<String, ExerciseDay> dayTotals(DateTime day) {
    final out = <String, ExerciseDay>{};
    for (final r in recordsOn(day)) {
      for (final e in r.entries) {
        final prev = out[e.name];
        out[e.name] = prev == null ? e : prev.plus(e);
      }
    }
    return out;
  }

  // Kisi din ek exercise ke sab sessions (time ke hisaab se)
  static List<(WorkoutRecord, ExerciseDay)> exerciseOn(
      DateTime day,
      String name,
      ) {
    final out = <(WorkoutRecord, ExerciseDay)>[];
    for (final r in recordsOn(day)) {
      for (final e in r.entries) {
        if (e.name == name) out.add((r, e));
      }
    }
    out.sort((a, b) => a.$1.date.compareTo(b.$1.date));
    return out;
  }

  // Aaj ya kal se shuru hokar lagatar din count karta hai
  static int get streak {
    final days = history.value.map((r) => dayOf(r.date)).toSet();
    var d = dayOf(DateTime.now());
    if (!days.contains(d)) d = d.subtract(const Duration(days: 1));
    var count = 0;
    while (days.contains(d)) {
      count++;
      d = d.subtract(const Duration(days: 1));
    }
    return count;
  }
}