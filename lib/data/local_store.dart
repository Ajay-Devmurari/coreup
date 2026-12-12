import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_theme.dart';
import 'body_store.dart';
import 'daily_challenge_store.dart';
import 'exercise_repository.dart';
import 'exercise_store.dart';
import 'profile_store.dart';
import 'routine_store.dart';
import 'session_store.dart';
import 'settings_store.dart';

// App ka saara data local phone storage (SharedPreferences) mein save/restore karta hai.
class LocalStore {
  LocalStore._();

  static const String _kTheme = 'coreup.theme';
  static const String _kRestSeconds = 'coreup.restSeconds';
  static const String _kHaptics = 'coreup.haptics';
  static const String _kSoundEnabled = 'coreup.soundEnabled';
  static const String _kReminderEnabled = 'coreup.reminderEnabled';
  static const String _kReminderHour = 'coreup.reminderHour';
  static const String _kReminderMinute = 'coreup.reminderMinute';
  static const String _kUse24Hour = 'coreup.use24Hour';
  static const String _kOnboardingDone = 'coreup.onboardingDone';
  static const String _kGuestMode = 'coreup.guestMode';
  static const String _kProfile = 'coreup.profile';
  static const String _kFavorites = 'coreup.favorites';
  static const String _kTodayPlan = 'coreup.todayPlan';
  static const String _kTodayPlanDate = 'coreup.todayPlanDate';
  static const String _kHistory = 'coreup.history';
  static const String _kBestReps = 'coreup.bestReps';
  static const String _kBestWeight = 'coreup.bestWeight';
  static const String _kNotes = 'coreup.notes';
  static const String _kPlans = 'coreup.plans';
  static const String _kExercisesJson = 'coreup.exercisesJson';
  static const String _kBonusDate = 'coreup.bonusDate';
  static const String _kBonusTotal = 'coreup.bonusTotal';
  static const String _kRoutines = 'coreup.routines';
  static const String _kRoutinesDoneDate = 'coreup.routinesDoneDate';
  static const String _kRoutinesDoneIds = 'coreup.routinesDoneIds';
  static const String _kBodyLog = 'coreup.bodyLog';

  static SharedPreferences? _prefs;
  static bool _listenersAttached = false;
  static bool isReady = false;
  static String? initError;

  static Future<void> init() async {
    if (isReady && _prefs != null) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      _prefs = prefs;
      isReady = true;
      initError = null;

      _restoreTheme(prefs);
      _restoreSettings(prefs);
      _restoreProfile(prefs);
      _restoreExercises(prefs);
      _restoreSessions(prefs);
      _restoreExerciseCatalog(prefs);
      _restoreDailyBonus(prefs);
      _restoreRoutines(prefs);
      _restoreBodyLog(prefs);

      _attachListeners();
    } catch (e) {
      // Hot-restart ke baad bina native rebuild ke plugin missing ho sakta hai;
      // app ko crash hone se bachao aur error record karo.
      isReady = false;
      initError = e.toString();
      debugPrint('LocalStore init failed: $e');
    }
  }

  @visibleForTesting
  static void resetForTest() {
    _prefs = null;
    isReady = false;
    initError = null;
  }

  static void _restoreTheme(SharedPreferences prefs) {
    final v = prefs.getString(_kTheme);
    if (v == 'light') {
      AppThemeController.mode.value = ThemeMode.light;
    } else if (v == 'dark') {
      AppThemeController.mode.value = ThemeMode.dark;
    }
  }

  static void _restoreSettings(SharedPreferences prefs) {
    final rest = prefs.getInt(_kRestSeconds);
    if (rest != null && SettingsStore.restOptions.contains(rest)) {
      SettingsStore.restSeconds.value = rest;
    }
    final haptics = prefs.getBool(_kHaptics);
    if (haptics != null) {
      SettingsStore.haptics.value = haptics;
    }
    final sound = prefs.getBool(_kSoundEnabled);
    if (sound != null) {
      SettingsStore.soundEnabled.value = sound;
    }
    final remOn = prefs.getBool(_kReminderEnabled);
    if (remOn != null) {
      SettingsStore.reminderEnabled.value = remOn;
    }
    final remH = prefs.getInt(_kReminderHour);
    if (remH != null && remH >= 0 && remH <= 23) {
      SettingsStore.reminderHour.value = remH;
    }
    final remM = prefs.getInt(_kReminderMinute);
    if (remM != null && remM >= 0 && remM <= 59) {
      SettingsStore.reminderMinute.value = remM;
    }
    final use24 = prefs.getBool(_kUse24Hour);
    if (use24 != null) {
      SettingsStore.use24Hour.value = use24;
    }
    final onboarded = prefs.getBool(_kOnboardingDone);
    if (onboarded != null) {
      SettingsStore.onboardingDone.value = onboarded;
    }
    final guest = prefs.getBool(_kGuestMode);
    if (guest != null) {
      SettingsStore.guestMode.value = guest;
    }
  }

  static void _restoreProfile(SharedPreferences prefs) {
    final raw = prefs.getString(_kProfile);
    if (raw == null || raw.isEmpty) return;
    try {
      final map = jsonDecode(raw);
      if (map is Map) {
        ProfileStore.profile.value = UserProfile.fromJson(
          Map<String, dynamic>.from(map),
        );
      }
    } catch (_) {
      // Purana/corrupt data ignore karo
    }
  }

  static void _restoreExercises(SharedPreferences prefs) {
    final favs = prefs.getStringList(_kFavorites);
    if (favs != null) {
      ExerciseStore.favorites.value = favs.toSet();
    }

    final savedDate = prefs.getString(_kTodayPlanDate);
    if (savedDate == SessionStore.todayKey()) {
      final plan = prefs.getStringList(_kTodayPlan);
      if (plan != null) {
        ExerciseStore.todayPlan.value = plan.toSet();
      }
    }
  }

  static void _restoreExerciseCatalog(SharedPreferences prefs) {
    final cachedJson = prefs.getString(_kExercisesJson);
    if (cachedJson != null && cachedJson.isNotEmpty) {
      ExerciseRepository.seedOfflineJson(cachedJson);
    }
  }

  static void _restoreDailyBonus(SharedPreferences prefs) {
    DailyChallengeStore.restore(
      savedDate: prefs.getString(_kBonusDate),
      savedTotal: prefs.getInt(_kBonusTotal) ?? 0,
    );
  }

  static void _restoreBodyLog(SharedPreferences prefs) {
    final raw = prefs.getString(_kBodyLog);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw);
      if (list is List) {
        final out = list
            .whereType<Map>()
            .map((m) => BodyEntry.fromJson(Map<String, dynamic>.from(m)))
            .where((e) => e.weightKg > 0)
            .toList();
        BodyStore.restore(out);
      }
    } catch (_) {}
  }

  static void _restoreRoutines(SharedPreferences prefs) {
    final raw = prefs.getString(_kRoutines);
    final doneDate = prefs.getString(_kRoutinesDoneDate);
    final doneIds = prefs.getStringList(_kRoutinesDoneIds) ?? const <String>[];
    if (raw == null || raw.isEmpty) {
      RoutineStore.restore(
        const [],
        savedDoneDate: doneDate,
        savedDoneIds: doneIds,
      );
      return;
    }
    try {
      final list = jsonDecode(raw);
      if (list is List) {
        final out = list
            .whereType<Map>()
            .map((m) => CustomRoutine.fromJson(Map<String, dynamic>.from(m)))
            .where((r) => r.id.isNotEmpty && r.items.isNotEmpty)
            .toList();
        RoutineStore.restore(
          out,
          savedDoneDate: doneDate,
          savedDoneIds: doneIds,
        );
      }
    } catch (_) {}
  }

  static void _restoreSessions(SharedPreferences prefs) {
    final savedHistory = <WorkoutRecord>[];
    final rawHist = prefs.getString(_kHistory);
    if (rawHist != null && rawHist.isNotEmpty) {
      try {
        final list = jsonDecode(rawHist);
        if (list is List) {
          for (final item in list) {
            if (item is Map) {
              savedHistory.add(
                WorkoutRecord.fromJson(Map<String, dynamic>.from(item)),
              );
            }
          }
        }
      } catch (_) {}
    }

    final savedBests = <String, int>{};
    final rawBests = prefs.getString(_kBestReps);
    if (rawBests != null && rawBests.isNotEmpty) {
      try {
        final map = jsonDecode(rawBests);
        if (map is Map) {
          for (final e in map.entries) {
            if (e.value is num) {
              savedBests[e.key.toString()] = (e.value as num).toInt();
            }
          }
        }
      } catch (_) {}
    }

    final savedWeights = <String, double>{};
    final rawWeights = prefs.getString(_kBestWeight);
    if (rawWeights != null && rawWeights.isNotEmpty) {
      try {
        final map = jsonDecode(rawWeights);
        if (map is Map) {
          for (final e in map.entries) {
            if (e.value is num) {
              savedWeights[e.key.toString()] = (e.value as num).toDouble();
            }
          }
        }
      } catch (_) {}
    }

    final savedNotes = <String, String>{};
    final rawNotes = prefs.getString(_kNotes);
    if (rawNotes != null && rawNotes.isNotEmpty) {
      try {
        final map = jsonDecode(rawNotes);
        if (map is Map) {
          for (final e in map.entries) {
            final v = e.value?.toString().trim() ?? '';
            if (v.isNotEmpty) savedNotes[e.key.toString()] = v;
          }
        }
      } catch (_) {}
    }

    final savedPlans = <String, List<String>>{};
    final rawPlans = prefs.getString(_kPlans);
    if (rawPlans != null && rawPlans.isNotEmpty) {
      try {
        final map = jsonDecode(rawPlans);
        if (map is Map) {
          for (final e in map.entries) {
            if (e.value is List) {
              savedPlans[e.key.toString()] = (e.value as List)
                  .map((v) => v.toString())
                  .toList();
            }
          }
        }
      } catch (_) {}
    }

    SessionStore.restore(
      savedHistory: savedHistory,
      savedBestReps: savedBests,
      savedBestWeight: savedWeights,
      savedNotes: savedNotes,
      savedPlans: savedPlans,
    );
  }

  static void _attachListeners() {
    SessionStore.onPersistNeeded = _saveSessions;
    DailyChallengeStore.onPersistNeeded = _saveDailyBonus;
    RoutineStore.onPersistNeeded = _saveRoutines;
    BodyStore.onPersistNeeded = _saveBodyLog;
    ExerciseRepository.onJsonFetched = (rawJson) {
      _prefs?.setString(_kExercisesJson, rawJson);
    };

    if (_listenersAttached) return;
    _listenersAttached = true;

    AppThemeController.mode.addListener(() {
      _prefs?.setString(
        _kTheme,
        AppThemeController.mode.value == ThemeMode.light ? 'light' : 'dark',
      );
    });

    SettingsStore.restSeconds.addListener(() {
      _prefs?.setInt(_kRestSeconds, SettingsStore.restSeconds.value);
    });

    SettingsStore.haptics.addListener(() {
      _prefs?.setBool(_kHaptics, SettingsStore.haptics.value);
    });

    SettingsStore.soundEnabled.addListener(() {
      _prefs?.setBool(_kSoundEnabled, SettingsStore.soundEnabled.value);
    });

    SettingsStore.reminderEnabled.addListener(() {
      _prefs?.setBool(_kReminderEnabled, SettingsStore.reminderEnabled.value);
    });

    SettingsStore.reminderHour.addListener(() {
      _prefs?.setInt(_kReminderHour, SettingsStore.reminderHour.value);
    });

    SettingsStore.reminderMinute.addListener(() {
      _prefs?.setInt(_kReminderMinute, SettingsStore.reminderMinute.value);
    });

    SettingsStore.use24Hour.addListener(() {
      _prefs?.setBool(_kUse24Hour, SettingsStore.use24Hour.value);
    });

    SettingsStore.onboardingDone.addListener(() {
      _prefs?.setBool(_kOnboardingDone, SettingsStore.onboardingDone.value);
    });

    SettingsStore.guestMode.addListener(() {
      _prefs?.setBool(_kGuestMode, SettingsStore.guestMode.value);
    });

    ProfileStore.profile.addListener(() {
      _prefs?.setString(
        _kProfile,
        jsonEncode(ProfileStore.profile.value.toJson()),
      );
    });

    ExerciseStore.favorites.addListener(() {
      _prefs?.setStringList(
        _kFavorites,
        ExerciseStore.favorites.value.toList(),
      );
    });

    ExerciseStore.todayPlan.addListener(() {
      _prefs?.setString(_kTodayPlanDate, SessionStore.todayKey());
      _prefs?.setStringList(
        _kTodayPlan,
        ExerciseStore.todayPlan.value.toList(),
      );
    });
  }

  static void _saveSessions() {
    final prefs = _prefs;
    if (prefs == null) return;

    prefs.setString(
      _kHistory,
      jsonEncode(SessionStore.history.value.map((r) => r.toJson()).toList()),
    );
    prefs.setString(_kBestReps, jsonEncode(SessionStore.bestSnapshot()));
    prefs.setString(_kBestWeight, jsonEncode(SessionStore.bestWeightSnapshot()));
    prefs.setString(_kNotes, jsonEncode(SessionStore.notes.value));
    prefs.setString(_kPlans, jsonEncode(SessionStore.plansSnapshot()));
  }

  /// Complete JSON backup string banata hai (Export / Restore ke liye).
  static String exportBackupJson() {
    final data = {
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'profile': ProfileStore.profile.value.toJson(),
      'history': SessionStore.history.value.map((r) => r.toJson()).toList(),
      'bestReps': SessionStore.bestSnapshot(),
      'bestWeight': SessionStore.bestWeightSnapshot(),
      'notes': SessionStore.notes.value,
      'plans': SessionStore.plansSnapshot(),
      'routines': RoutineStore.routines.value.map((r) => r.toJson()).toList(),
      'bodyLog': BodyStore.entries.value.map((e) => e.toJson()).toList(),
      'favorites': ExerciseStore.favorites.value.toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Exported JSON se data wapas restore karta hai. Returns restored workout count.
  static int restoreBackupJson(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Invalid backup format');
    }
    final root = Map<String, dynamic>.from(decoded);

    final rawHist = root['history'];
    final history = rawHist is List
        ? rawHist
              .whereType<Map>()
              .map((m) => WorkoutRecord.fromJson(Map<String, dynamic>.from(m)))
              .toList()
        : <WorkoutRecord>[];

    final bestReps = <String, int>{};
    if (root['bestReps'] is Map) {
      for (final e in (root['bestReps'] as Map).entries) {
        if (e.value is num) {
          bestReps[e.key.toString()] = (e.value as num).toInt();
        }
      }
    }

    final bestWeight = <String, double>{};
    if (root['bestWeight'] is Map) {
      for (final e in (root['bestWeight'] as Map).entries) {
        if (e.value is num) {
          bestWeight[e.key.toString()] = (e.value as num).toDouble();
        }
      }
    }

    final notes = <String, String>{};
    if (root['notes'] is Map) {
      for (final e in (root['notes'] as Map).entries) {
        final v = e.value?.toString().trim() ?? '';
        if (v.isNotEmpty) notes[e.key.toString()] = v;
      }
    }

    final plans = <String, List<String>>{};
    if (root['plans'] is Map) {
      for (final e in (root['plans'] as Map).entries) {
        if (e.value is List) {
          plans[e.key.toString()] =
              (e.value as List).map((v) => v.toString()).toList();
        }
      }
    }

    SessionStore.restore(
      savedHistory: history,
      savedBestReps: bestReps,
      savedBestWeight: bestWeight,
      savedNotes: notes,
      savedPlans: plans,
    );

    if (root['profile'] is Map) {
      ProfileStore.profile.value = UserProfile.fromJson(
        Map<String, dynamic>.from(root['profile'] as Map),
      );
    }

    if (root['routines'] is List) {
      final routines = (root['routines'] as List)
          .whereType<Map>()
          .map((m) => CustomRoutine.fromJson(Map<String, dynamic>.from(m)))
          .where((r) => r.id.isNotEmpty && r.items.isNotEmpty)
          .toList();
      RoutineStore.restore(routines);
      _saveRoutines();
    }

    if (root['bodyLog'] is List) {
      final body = (root['bodyLog'] as List)
          .whereType<Map>()
          .map((m) => BodyEntry.fromJson(Map<String, dynamic>.from(m)))
          .where((e) => e.weightKg > 0)
          .toList();
      BodyStore.restore(body);
      _saveBodyLog();
    }

    if (root['favorites'] is List) {
      ExerciseStore.favorites.value = (root['favorites'] as List)
          .map((e) => e.toString())
          .toSet();
    }

    _saveSessions();
    return history.length;
  }

  static void _saveDailyBonus() {
    final prefs = _prefs;
    if (prefs == null) return;
    final date = DailyChallengeStore.doneDate;
    if (date != null) prefs.setString(_kBonusDate, date);
    prefs.setInt(_kBonusTotal, DailyChallengeStore.totalCompleted.value);
  }

  static void _saveRoutines() {
    final prefs = _prefs;
    if (prefs == null) return;
    prefs.setString(
      _kRoutines,
      jsonEncode(RoutineStore.routines.value.map((r) => r.toJson()).toList()),
    );
    final doneDate = RoutineStore.doneDate;
    if (doneDate != null) {
      prefs.setString(_kRoutinesDoneDate, doneDate);
    } else {
      prefs.remove(_kRoutinesDoneDate);
    }
    prefs.setStringList(
      _kRoutinesDoneIds,
      RoutineStore.completedToday.value.toList(),
    );
  }

  static void _saveBodyLog() {
    final prefs = _prefs;
    if (prefs == null) return;
    prefs.setString(
      _kBodyLog,
      jsonEncode(BodyStore.entries.value.map((e) => e.toJson()).toList()),
    );
  }
}
