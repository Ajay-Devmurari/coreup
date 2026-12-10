import 'package:coreup/core/theme/app_theme.dart';
import 'package:coreup/data/body_store.dart';
import 'package:coreup/data/daily_challenge_store.dart';
import 'package:coreup/data/exercise_model.dart';
import 'package:coreup/data/exercise_store.dart';
import 'package:coreup/data/local_store.dart';
import 'package:coreup/data/profile_store.dart';
import 'package:coreup/data/progression_engine.dart';
import 'package:coreup/data/routine_store.dart';
import 'package:coreup/data/session_store.dart';
import 'package:coreup/data/settings_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('LocalStore saves and restores all user data across restarts', () async {
    SharedPreferences.setMockInitialValues({});
    LocalStore.resetForTest();
    await LocalStore.init();
    expect(LocalStore.isReady, isTrue);

    // Mutate all stores
    AppThemeController.mode.value = ThemeMode.light;
    SettingsStore.restSeconds.value = 90;
    SettingsStore.haptics.value = false;
    SettingsStore.onboardingDone.value = true;
    ProfileStore.profile.value = const UserProfile(
      name: 'Raj',
      motto: 'Ghar par fit',
      goal: FitnessGoal.strength,
      weeklyTarget: 5,
      avatarBase64: 'AQID',
    );
    ExerciseStore.toggleFavorite('Pushups');
    ExerciseStore.toggleToday('Pushups');
    ExerciseStore.toggleToday('Squats');

    final rec = WorkoutRecord(
      date: DateTime.now(),
      seconds: 320,
      sets: 3,
      reps: 30,
      volume: 300,
      exercises: const ['Pushups'],
      prs: const ['Pushups'],
      entries: const [
        ExerciseDay(
          name: 'Pushups',
          doneSets: 3,
          reps: 30,
          seconds: 120,
          maxWeight: 10,
          volume: 300,
        ),
      ],
    );
    SessionStore.save(
      rec,
      const {'Pushups': 12},
      bestWeights: const {'Pushups': 10},
    );
    SessionStore.updateEffort(rec, 'Hard');
    ExerciseStore.markDoneToday(const ['Pushups']);
    DailyChallengeStore.markDone();
    BodyStore.add(
      BodyEntry(
        date: DateTime.now(),
        weightKg: 68.5,
        waistCm: 82,
        armCm: 33,
      ),
    );
    RoutineStore.save(
      const CustomRoutine(
        id: 'r1',
        name: 'Morning Push',
        items: [
          RoutineItem(exerciseId: 'Pushups', sets: 4, targetReps: 15),
        ],
      ),
    );

    // Allow microtasks/async preference writes to flush
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // Simulate cold app restart by resetting all in-memory stores
    LocalStore.resetForTest();
    AppThemeController.mode.value = ThemeMode.dark;
    SettingsStore.restSeconds.value = 60;
    SettingsStore.haptics.value = true;
    SettingsStore.onboardingDone.value = false;
    ProfileStore.profile.value = const UserProfile(
      name: 'Athlete',
      motto: 'Small steps, every day.',
      goal: FitnessGoal.fitness,
      weeklyTarget: 3,
    );
    ExerciseStore.favorites.value = <String>{};
    ExerciseStore.todayPlan.value = <String>{};
    SessionStore.restore(
      savedHistory: const [],
      savedBestReps: const {},
      savedBestWeight: const {},
      savedPlans: const {},
    );
    DailyChallengeStore.restore(savedDate: null, savedTotal: 0);
    RoutineStore.restore(const []);
    BodyStore.restore(const []);

    // Re-initialize from SharedPreferences
    await LocalStore.init();

    expect(AppThemeController.mode.value, ThemeMode.light);
    expect(SettingsStore.restSeconds.value, 90);
    expect(SettingsStore.haptics.value, isFalse);
    expect(SettingsStore.onboardingDone.value, isTrue);
    expect(ProfileStore.profile.value.name, 'Raj');
    expect(ProfileStore.profile.value.goal, FitnessGoal.strength);
    expect(ProfileStore.profile.value.weeklyTarget, 5);
    expect(ProfileStore.profile.value.avatarBase64, 'AQID');
    expect(ExerciseStore.favorites.value, {'Pushups'});
    expect(ExerciseStore.todayPlan.value, {'Squats'});
    expect(SessionStore.history.value.length, 1);
    expect(SessionStore.history.value.first.effort, 'Hard');
    expect(SessionStore.history.value.first.volume, 300);
    expect(SessionStore.bestSnapshot()['Pushups'], 12);
    expect(SessionStore.bestWeightSnapshot()['Pushups'], 10);
    expect(SessionStore.plannedOn(DateTime.now()), ['Pushups', 'Squats']);
    expect(SessionStore.todayLog['Pushups']?.doneSets, 3);
    expect(DailyChallengeStore.doneToday.value, isTrue);
    expect(DailyChallengeStore.totalCompleted.value, 1);
    expect(RoutineStore.routines.value.length, 1);
    expect(RoutineStore.routines.value.first.name, 'Morning Push');
    expect(RoutineStore.routines.value.first.items.first.sets, 4);
    expect(RoutineStore.routines.value.first.items.first.targetReps, 15);
    expect(BodyStore.entries.value.length, 1);
    expect(BodyStore.entries.value.first.weightKg, 68.5);
    expect(BodyStore.entries.value.first.waistCm, 82);

    // Verify Smart Progression suggests +2 reps & carries 10kg weight forward
    const ex = Exercise(
      name: 'Pushups',
      level: 'beginner',
      equipment: 'body only',
      force: 'push',
      mechanic: 'compound',
      primaryMuscles: ['chest'],
      secondaryMuscles: [],
      instructions: [],
      imageUrls: [],
    );
    final nextPlan = ProgressionEngine.build(ex);
    expect(nextPlan.progressed, isTrue);
    expect(nextPlan.targetReps, 12);
    expect(nextPlan.logs.first.weight, 10);

    // Verify addAllToday preserves existing exercises and appends new ones
    final added1 = ExerciseStore.addAllToday(const ['Squats', 'Plank', 'Lunges']);
    expect(added1, 2); // Squats already present, Plank & Lunges added
    expect(ExerciseStore.todayPlan.value, {'Squats', 'Plank', 'Lunges'});
    final added2 = ExerciseStore.addAllToday(const ['Plank']);
    expect(added2, 0);
  });
}
