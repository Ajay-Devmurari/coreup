import 'package:flutter/foundation.dart';

import 'session_store.dart';

class ExerciseStore {
  ExerciseStore._();

  // Abhi memory mein. Database aane par yahan save hoga.
  static final ValueNotifier<Set<String>> favorites =
  ValueNotifier<Set<String>>(<String>{});

  // Set ka insertion order hi priority hai: pehle add kiya, pehle start hoga.
  static final ValueNotifier<Set<String>> todayPlan =
  ValueNotifier<Set<String>>(<String>{});

  static void toggleFavorite(String id) {
    final next = {...favorites.value};
    next.contains(id) ? next.remove(id) : next.add(id);
    favorites.value = next;
  }

  static void toggleToday(String id) {
    final next = {...todayPlan.value};
    next.contains(id) ? next.remove(id) : next.add(id);
    _commit(next);
  }

  // Drag karke order badalna. ReorderableListView ke indexes milte hain.
  static void moveToday(int oldIndex, int newIndex) {
    final list = todayPlan.value.toList();
    if (newIndex > oldIndex) newIndex -= 1;
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    _commit(list.toSet());
  }

  static void _commit(Set<String> next) {
    todayPlan.value = next;
    SessionStore.setPlanToday(next.toList());
  }
}