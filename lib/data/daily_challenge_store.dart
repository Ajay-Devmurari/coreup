import 'package:flutter/foundation.dart';

import 'exercise_model.dart';
import 'session_store.dart';

@immutable
class DailyBonus {
  final String title;
  final String tip;
  final int timerSeconds; // 0 ho to rep-based challenge
  final int targetReps;
  final List<String> keywords;

  const DailyBonus({
    required this.title,
    required this.tip,
    this.timerSeconds = 0,
    this.targetReps = 15,
    this.keywords = const [],
  });
}

class DailyChallengeStore {
  DailyChallengeStore._();

  static const List<DailyBonus> _weekly = [
    DailyBonus(
      title: '45s Plank Hold',
      tip: 'Core tight rakho, kamar ko neeche mat jhukne do.',
      timerSeconds: 45,
      targetReps: 45,
      keywords: ['plank'],
    ),
    DailyBonus(
      title: '20 Bodyweight Squats',
      tip: 'Chest up rakho, ghutne toes ke direction mein.',
      targetReps: 20,
      keywords: ['bodyweight squat', 'squat'],
    ),
    DailyBonus(
      title: '30s Wall Sit',
      tip: 'Peeth wall se laga kar 90° angle par hold karo.',
      timerSeconds: 30,
      targetReps: 30,
      keywords: ['wall sit', 'squat'],
    ),
    DailyBonus(
      title: '15 Knee or Incline Push-ups',
      tip: 'Control ke saath neeche jao aur poora upar aao.',
      targetReps: 15,
      keywords: ['incline push', 'pushup', 'push-up'],
    ),
    DailyBonus(
      title: '60s Spot March / Jacks',
      tip: 'Light pace par warm-up, saans normal rakho.',
      timerSeconds: 60,
      targetReps: 60,
      keywords: ['jumping jack', 'jack', 'burpee'],
    ),
    DailyBonus(
      title: '20 Glute Bridges',
      tip: 'Upar aate waqt 1 second hold karke glutes squeeze karo.',
      targetReps: 20,
      keywords: ['glute bridge', 'bridge'],
    ),
    DailyBonus(
      title: '90s Full Body Stretch',
      tip: 'Neck, shoulders aur back ko dheere se stretch karo.',
      timerSeconds: 90,
      targetReps: 90,
      keywords: ['stretch', 'child'],
    ),
  ];

  /// Catalog mein se bonus exercise se match hone wali exercise dhundhta hai.
  static Exercise? matchExercise(DailyBonus bonus, List<Exercise> all) {
    if (all.isEmpty || bonus.keywords.isEmpty) return null;
    for (final kw in bonus.keywords) {
      for (final ex in all) {
        if (ex.bodyOnly && ex.name.toLowerCase().contains(kw)) return ex;
      }
    }
    for (final kw in bonus.keywords) {
      for (final ex in all) {
        if (ex.name.toLowerCase().contains(kw)) return ex;
      }
    }
    return null;
  }

  static final ValueNotifier<bool> doneToday = ValueNotifier<bool>(false);
  static final ValueNotifier<int> totalCompleted = ValueNotifier<int>(0);
  static String? _doneDate;
  static VoidCallback? onPersistNeeded;

  static DailyBonus get todayBonus {
    final idx = (DateTime.now().weekday - 1).clamp(0, _weekly.length - 1);
    return _weekly[idx];
  }

  static String? get doneDate => _doneDate;

  static void restore({String? savedDate, required int savedTotal}) {
    _doneDate = savedDate;
    doneToday.value = savedDate == SessionStore.todayKey();
    totalCompleted.value = savedTotal;
  }

  static void markDone() {
    final today = SessionStore.todayKey();
    if (_doneDate == today && doneToday.value) return;
    _doneDate = today;
    doneToday.value = true;
    totalCompleted.value = totalCompleted.value + 1;
    onPersistNeeded?.call();
  }

  static void syncDate() {
    final today = SessionStore.todayKey();
    if (doneToday.value && _doneDate != today) {
      doneToday.value = false;
    }
  }
}
