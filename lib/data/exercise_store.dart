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

  // Ready home plan / routine ko maujooda Today queue mein bina override kiye add karo
  static int addAllToday(Iterable<String> ids) {
    final next = {...todayPlan.value};
    var added = 0;
    for (final id in ids) {
      if (next.add(id)) added++;
    }
    if (added > 0) _commit(next);
    return added;
  }

  // Ready home plan ko ek tap mein Today queue mein load karne ke liye
  static void replaceToday(Iterable<String> ids) {
    _commit(ids.toSet());
  }

  // Session poora hone par completed exercises ko pending Today queue se hatao,
  // bina aaj ke historical plan (SessionStore._plans) ko mitaye.
  static void markDoneToday(Iterable<String> ids) {
    final doneSet = ids.toSet();
    if (doneSet.isEmpty) return;
    final next = todayPlan.value.where((id) => !doneSet.contains(id)).toSet();
    if (next.length != todayPlan.value.length) {
      todayPlan.value = next;
    }
  }

  // Drag karke order badalna. onReorderItem ke adjusted index ya legacy onReorder dono support.
  static void moveToday(int oldIndex, int newIndex, {bool adjusted = false}) {
    final list = todayPlan.value.toList();
    if (!adjusted && newIndex > oldIndex) newIndex -= 1;
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    _commit(list.toSet());
  }

  static void _commit(Set<String> next) {
    todayPlan.value = next;
    SessionStore.setPlanToday(next.toList());
  }
}