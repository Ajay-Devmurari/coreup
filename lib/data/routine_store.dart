import 'package:flutter/foundation.dart';

import 'session_store.dart';

@immutable
class RoutineItem {
  final String exerciseId;
  final int sets;
  final int targetReps; // hold exercises mein seconds

  const RoutineItem({
    required this.exerciseId,
    required this.sets,
    required this.targetReps,
  });

  RoutineItem copyWith({int? sets, int? targetReps}) => RoutineItem(
    exerciseId: exerciseId,
    sets: sets ?? this.sets,
    targetReps: targetReps ?? this.targetReps,
  );

  Map<String, dynamic> toJson() => {
    'exerciseId': exerciseId,
    'sets': sets,
    'targetReps': targetReps,
  };

  factory RoutineItem.fromJson(Map<String, dynamic> j) => RoutineItem(
    exerciseId: (j['exerciseId'] as String?) ?? '',
    sets: ((j['sets'] as num?)?.toInt() ?? 3).clamp(1, 10),
    targetReps: ((j['targetReps'] as num?)?.toInt() ?? 10).clamp(1, 300),
  );
}

@immutable
class CustomRoutine {
  final String id;
  final String name;
  final List<RoutineItem> items;

  const CustomRoutine({
    required this.id,
    required this.name,
    required this.items,
  });

  int get totalSets => items.fold<int>(0, (a, it) => a + it.sets);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'items': items.map((e) => e.toJson()).toList(),
  };

  factory CustomRoutine.fromJson(Map<String, dynamic> j) {
    final rawItems = j['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map((m) => RoutineItem.fromJson(Map<String, dynamic>.from(m)))
              .where((it) => it.exerciseId.isNotEmpty)
              .toList()
        : const <RoutineItem>[];

    return CustomRoutine(
      id: (j['id'] as String?) ?? '',
      name: (j['name'] as String?) ?? 'My Routine',
      items: items,
    );
  }
}

// Paid apps (Strong/Hevy) mein limited hoti hain; CoreUp mein unlimited & free routines.
class RoutineStore {
  RoutineStore._();

  static final ValueNotifier<List<CustomRoutine>> routines =
      ValueNotifier<List<CustomRoutine>>(const []);

  static final ValueNotifier<Set<String>> completedToday =
      ValueNotifier<Set<String>>(<String>{});

  static String? _doneDate;
  static VoidCallback? onPersistNeeded;

  static String? get doneDate => _doneDate;

  static void restore(
    List<CustomRoutine> saved, {
    String? savedDoneDate,
    List<String> savedDoneIds = const [],
  }) {
    routines.value = List<CustomRoutine>.unmodifiable(saved);
    final today = SessionStore.todayKey();
    if (savedDoneDate == today) {
      _doneDate = today;
      completedToday.value = savedDoneIds.toSet();
    } else {
      _doneDate = null;
      completedToday.value = <String>{};
    }
  }

  static void _rollToday() {
    final today = SessionStore.todayKey();
    if (_doneDate != today) {
      _doneDate = today;
      if (completedToday.value.isNotEmpty) {
        completedToday.value = <String>{};
      }
    }
  }

  static bool isDoneToday(CustomRoutine routine) {
    final today = SessionStore.todayKey();
    if (_doneDate == today && completedToday.value.contains(routine.id)) {
      return true;
    }
    if (routine.items.isEmpty) return false;
    final log = SessionStore.todayLog;
    return routine.items.every(
      (it) => (log[it.exerciseId]?.doneSets ?? 0) >= it.sets,
    );
  }

  static void markDoneToday(String routineId) {
    if (routineId.isEmpty) return;
    _rollToday();
    if (completedToday.value.contains(routineId)) return;
    completedToday.value = {...completedToday.value, routineId};
    onPersistNeeded?.call();
  }

  static void clearDoneToday() {
    _doneDate = null;
    if (completedToday.value.isNotEmpty) {
      completedToday.value = <String>{};
    }
    onPersistNeeded?.call();
  }

  static void save(CustomRoutine routine) {
    final list = List<CustomRoutine>.of(routines.value);
    final idx = list.indexWhere((r) => r.id == routine.id);
    if (idx >= 0) {
      list[idx] = routine;
    } else {
      list.insert(0, routine);
    }
    routines.value = List<CustomRoutine>.unmodifiable(list);
    onPersistNeeded?.call();
  }

  static void delete(String id) {
    final list = routines.value.where((r) => r.id != id).toList();
    routines.value = List<CustomRoutine>.unmodifiable(list);
    if (completedToday.value.contains(id)) {
      completedToday.value = {...completedToday.value}..remove(id);
    }
    onPersistNeeded?.call();
  }
}
