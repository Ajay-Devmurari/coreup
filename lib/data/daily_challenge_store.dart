import 'package:flutter/foundation.dart';

import 'session_store.dart';

@immutable
class DailyBonus {
  final String title;
  final String tip;
  final int timerSeconds; // 0 ho to rep-based 1-tap challenge

  const DailyBonus({
    required this.title,
    required this.tip,
    this.timerSeconds = 0,
  });
}

class DailyChallengeStore {
  DailyChallengeStore._();

  static const List<DailyBonus> _weekly = [
    DailyBonus(
      title: '45s Plank Hold',
      tip: 'Core tight rakho, kamar ko neeche mat jhukne do.',
      timerSeconds: 45,
    ),
    DailyBonus(
      title: '20 Bodyweight Squats',
      tip: 'Chest up rakho, ghutne toes ke direction mein.',
    ),
    DailyBonus(
      title: '30s Wall Sit',
      tip: 'Peeth wall se laga kar 90° angle par hold karo.',
      timerSeconds: 30,
    ),
    DailyBonus(
      title: '15 Knee or Incline Push-ups',
      tip: 'Control ke saath neeche jao aur poora upar aao.',
    ),
    DailyBonus(
      title: '60s Spot March / Jacks',
      tip: 'Light pace par warm-up, saans normal rakho.',
      timerSeconds: 60,
    ),
    DailyBonus(
      title: '20 Glute Bridges',
      tip: 'Upar aate waqt 1 second hold karke glutes squeeze karo.',
    ),
    DailyBonus(
      title: '90s Full Body Stretch',
      tip: 'Neck, shoulders aur back ko dheere se stretch karo.',
      timerSeconds: 90,
    ),
  ];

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
