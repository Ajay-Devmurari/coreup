import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// App-wide workout preferences (LocalStore se phone par save hoti hain).
class SettingsStore {
  SettingsStore._();

  static const List<int> restOptions = [30, 60, 90, 120];

  static final ValueNotifier<int> restSeconds = ValueNotifier<int>(60);
  static final ValueNotifier<bool> haptics = ValueNotifier<bool>(true);
  static final ValueNotifier<bool> soundEnabled = ValueNotifier<bool>(true);
  static final ValueNotifier<bool> reminderEnabled = ValueNotifier<bool>(false);
  static final ValueNotifier<int> reminderHour = ValueNotifier<int>(19);
  static final ValueNotifier<int> reminderMinute = ValueNotifier<int>(0);
  static final ValueNotifier<bool> use24Hour = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> onboardingDone = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> guestMode = ValueNotifier<bool>(false);

  static void hapticSelection() {
    if (haptics.value) HapticFeedback.selectionClick();
  }

  static void hapticMedium() {
    if (haptics.value) HapticFeedback.mediumImpact();
  }

  static void hapticHeavy() {
    if (haptics.value) HapticFeedback.heavyImpact();
  }

  static void playRestAlert() {
    if (soundEnabled.value) {
      SystemSound.play(SystemSoundType.alert);
    }
  }
}
