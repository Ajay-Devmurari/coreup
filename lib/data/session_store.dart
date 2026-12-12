import 'package:flutter/foundation.dart';

// Ek exercise ka progress (ek session ka, ya ek din ka total)
class ExerciseDay {
  final String name;
  final int doneSets;
  final int reps; // hold exercise mein seconds
  final int seconds;
  final double maxWeight;
  final double volume;

  const ExerciseDay({
    required this.name,
    required this.doneSets,
    required this.reps,
    required this.seconds,
    this.maxWeight = 0,
    this.volume = 0,
  });

  ExerciseDay plus(ExerciseDay o) => ExerciseDay(
    name: name,
    doneSets: doneSets + o.doneSets,
    reps: reps + o.reps,
    seconds: seconds + o.seconds,
    maxWeight: o.maxWeight > maxWeight ? o.maxWeight : maxWeight,
    volume: volume + o.volume,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'doneSets': doneSets,
    'reps': reps,
    'seconds': seconds,
    if (maxWeight > 0) 'maxWeight': maxWeight,
    if (volume > 0) 'volume': volume,
  };

  factory ExerciseDay.fromJson(Map<String, dynamic> j) => ExerciseDay(
    name: (j['name'] as String?) ?? '',
    doneSets: (j['doneSets'] as num?)?.toInt() ?? 0,
    reps: (j['reps'] as num?)?.toInt() ?? 0,
    seconds: (j['seconds'] as num?)?.toInt() ?? 0,
    maxWeight: (j['maxWeight'] as num?)?.toDouble() ?? 0,
    volume: (j['volume'] as num?)?.toDouble() ?? 0,
  );
}

class WorkoutRecord {
  final DateTime date;
  final int seconds;
  final int sets;
  final int reps;
  final double volume;
  final List<String> exercises;
  final List<String> prs;
  final List<ExerciseDay> entries;
  String effort;

  WorkoutRecord({
    required this.date,
    required this.seconds,
    required this.sets,
    required this.reps,
    this.volume = 0,
    required this.exercises,
    required this.prs,
    this.entries = const [],
    this.effort = 'Good',
  });

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'seconds': seconds,
    'sets': sets,
    'reps': reps,
    if (volume > 0) 'volume': volume,
    'exercises': exercises,
    'prs': prs,
    'entries': entries.map((e) => e.toJson()).toList(),
    'effort': effort,
  };

  factory WorkoutRecord.fromJson(Map<String, dynamic> j) {
    List<String> strList(String k) {
      final v = j[k];
      if (v is List) return v.map((e) => e.toString()).toList();
      return const [];
    }

    final rawEntries = j['entries'];
    final entries = rawEntries is List
        ? rawEntries
              .whereType<Map>()
              .map((m) => ExerciseDay.fromJson(Map<String, dynamic>.from(m)))
              .toList()
        : const <ExerciseDay>[];

    return WorkoutRecord(
      date:
          DateTime.tryParse((j['date'] as String?) ?? '') ?? DateTime.now(),
      seconds: (j['seconds'] as num?)?.toInt() ?? 0,
      sets: (j['sets'] as num?)?.toInt() ?? 0,
      reps: (j['reps'] as num?)?.toInt() ?? 0,
      volume: (j['volume'] as num?)?.toDouble() ?? 0,
      exercises: strList('exercises'),
      prs: strList('prs'),
      entries: entries,
      effort: (j['effort'] as String?) ?? 'Good',
    );
  }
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
  static final Map<String, double> _bestWeight = {};
  static final ValueNotifier<Map<String, String>> notes =
      ValueNotifier<Map<String, String>>(const {});

  // Har din ka plan (key: yyyy-m-d). Missed days pehchanne ke liye.
  static final Map<String, List<String>> _plans = {};

  static VoidCallback? onPersistNeeded;

  static Map<String, int> bestSnapshot() => Map<String, int>.from(_bestReps);

  static Map<String, double> bestWeightSnapshot() =>
      Map<String, double>.from(_bestWeight);

  static String noteFor(String name) => notes.value[name] ?? '';

  static void setNote(String name, String text) {
    final trimmed = text.trim();
    final next = Map<String, String>.from(notes.value);
    if (trimmed.isEmpty) {
      next.remove(name);
    } else {
      next[name] = trimmed;
    }
    notes.value = Map<String, String>.unmodifiable(next);
    onPersistNeeded?.call();
  }

  static List<({DateTime date, ExerciseDay entry, String effort})> historyFor(
    String name,
  ) {
    final out = <({DateTime date, ExerciseDay entry, String effort})>[];
    for (final r in history.value) {
      for (final e in r.entries) {
        if (e.name == name && e.doneSets > 0) {
          out.add((date: r.date, entry: e, effort: r.effort));
        }
      }
    }
    out.sort((a, b) => a.date.compareTo(b.date));
    return out;
  }

  static ExerciseDay? lastEntryFor(String name) {
    for (final r in history.value) {
      for (final e in r.entries) {
        if (e.name == name && e.doneSets > 0) return e;
      }
    }
    return null;
  }

  static Map<String, List<String>> plansSnapshot() => {
    for (final e in _plans.entries) e.key: List<String>.of(e.value),
  };

  static DateTime dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String todayKey() => _key(DateTime.now());

  static String _key(DateTime d) => '${d.year}-${d.month}-${d.day}';

  static void restore({
    required List<WorkoutRecord> savedHistory,
    required Map<String, int> savedBestReps,
    Map<String, double> savedBestWeight = const {},
    Map<String, String> savedNotes = const {},
    required Map<String, List<String>> savedPlans,
  }) {
    _bestReps
      ..clear()
      ..addAll(savedBestReps);
    _bestWeight
      ..clear()
      ..addAll(savedBestWeight);
    notes.value = Map<String, String>.unmodifiable(savedNotes);
    _plans
      ..clear()
      ..addAll(savedPlans);
    history.value = List<WorkoutRecord>.unmodifiable(savedHistory);

    final now = DateTime.now();
    _todayDate = dayOf(now);
    _today.value = dayTotals(now);
  }

  // Aaj ka plan (order ke saath). Workout tab se har change par call hota hai.
  // Jo exercises aaj pehle hi complete/log ho chuki hain unhe history plan mein rakha jata hai.
  static void setPlanToday(List<String> ids) {
    final key = _key(DateTime.now());
    final log = todayLog;
    final pendingSet = ids.toSet();
    final preserved = (_plans[key] ?? const <String>[])
        .where((id) => !pendingSet.contains(id) && log.containsKey(id))
        .toList();
    _plans[key] = [...preserved, ...ids];
    onPersistNeeded?.call();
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

  static void save(
    WorkoutRecord r,
    Map<String, int> bests, {
    Map<String, double>? bestWeights,
  }) {
    _bestReps
      ..clear()
      ..addAll(bests);
    if (bestWeights != null) {
      _bestWeight
        ..clear()
        ..addAll(bestWeights);
    }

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
    onPersistNeeded?.call();
  }

  static void updateEffort(WorkoutRecord r, String effort) {
    r.effort = effort;
    onPersistNeeded?.call();
  }

  static void clearHistory({List<String> keepTodayPlan = const []}) {
    _bestReps.clear();
    _bestWeight.clear();
    _today.value = const {};
    _plans.clear();
    if (keepTodayPlan.isNotEmpty) {
      _plans[_key(DateTime.now())] = List<String>.of(keepTodayPlan);
    }
    history.value = const [];
    onPersistNeeded?.call();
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