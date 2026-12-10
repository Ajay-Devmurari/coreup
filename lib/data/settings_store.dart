import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// App-wide workout preferences (abhi memory mein; persistence ke saath save ho sakti hain)
class SettingsStore {
  SettingsStore._();

  static const List<int> restOptions = [30, 60, 90, 120];

  static final ValueNotifier<int> restSeconds = ValueNotifier<int>(60);
  static final ValueNotifier<bool> haptics = ValueNotifier<bool>(true);
  static final ValueNotifier<bool> onboardingDone = ValueNotifier<bool>(false);

  static void hapticSelection() {
    if (haptics.value) HapticFeedback.selectionClick();
  }

  static void hapticMedium() {
    if (haptics.value) HapticFeedback.mediumImpact();
  }

  static void hapticHeavy() {
    if (haptics.value) HapticFeedback.heavyImpact();
  }
}
