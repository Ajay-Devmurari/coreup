import 'package:coreup/core/theme/app_theme.dart';
import 'package:coreup/data/auth_service.dart';
import 'package:coreup/data/auth_validator.dart';
import 'package:coreup/data/cloud_sync_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:coreup/data/body_store.dart';
import 'package:coreup/data/daily_challenge_store.dart';
import 'package:coreup/data/exercise_model.dart';
import 'package:coreup/data/exercise_store.dart';
import 'package:coreup/data/home_plans.dart';
import 'package:coreup/data/local_store.dart';
import 'package:coreup/data/profile_store.dart';
import 'package:coreup/data/progression_engine.dart';
import 'package:coreup/data/reminder_service.dart';
import 'package:coreup/data/routine_store.dart';
import 'package:coreup/data/session_store.dart';
import 'package:coreup/data/settings_store.dart';
import 'package:coreup/features/tabs/reminder_time_sheet.dart';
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
    SettingsStore.soundEnabled.value = false;
    SettingsStore.reminderEnabled.value = true;
    SettingsStore.reminderHour.value = 7;
    SettingsStore.reminderMinute.value = 30;
    SettingsStore.use24Hour.value = true;
    SettingsStore.onboardingDone.value = true;
    SettingsStore.guestMode.value = true;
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
    SessionStore.setNote('Pushups', 'Slow eccentric, 10kg vest');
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
    RoutineStore.markDoneToday('r1');

    // Allow microtasks/async preference writes to flush
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // Simulate cold app restart by resetting all in-memory stores
    LocalStore.resetForTest();
    AppThemeController.mode.value = ThemeMode.dark;
    SettingsStore.restSeconds.value = 60;
    SettingsStore.haptics.value = true;
    SettingsStore.soundEnabled.value = true;
    SettingsStore.reminderEnabled.value = false;
    SettingsStore.reminderHour.value = 19;
    SettingsStore.reminderMinute.value = 0;
    SettingsStore.use24Hour.value = false;
    SettingsStore.onboardingDone.value = false;
    SettingsStore.guestMode.value = false;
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
    expect(SettingsStore.soundEnabled.value, isFalse);
    expect(SettingsStore.reminderEnabled.value, isTrue);
    expect(SettingsStore.reminderHour.value, 7);
    expect(SettingsStore.reminderMinute.value, 30);
    expect(SettingsStore.use24Hour.value, isTrue);
    expect(SettingsStore.onboardingDone.value, isTrue);
    expect(SettingsStore.guestMode.value, isTrue);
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
    expect(SessionStore.noteFor('Pushups'), 'Slow eccentric, 10kg vest');
    expect(SessionStore.historyFor('Pushups').length, 1);
    expect(SessionStore.plannedOn(DateTime.now()), ['Pushups', 'Squats']);
    expect(SessionStore.todayLog['Pushups']?.doneSets, 3);
    expect(DailyChallengeStore.doneToday.value, isTrue);
    expect(DailyChallengeStore.totalCompleted.value, 1);
    expect(RoutineStore.routines.value.length, 1);
    expect(RoutineStore.routines.value.first.name, 'Morning Push');
    expect(RoutineStore.routines.value.first.items.first.sets, 4);
    expect(RoutineStore.routines.value.first.items.first.targetReps, 15);
    expect(RoutineStore.isDoneToday(RoutineStore.routines.value.first), isTrue);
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

    // Verify full JSON backup export & restore
    final backupJson = LocalStore.exportBackupJson();
    SessionStore.clearHistory();
    SessionStore.setNote('Pushups', '');
    RoutineStore.restore(const []);
    BodyStore.clear();
    expect(SessionStore.history.value, isEmpty);

    final restoredCount = LocalStore.restoreBackupJson(backupJson);
    expect(restoredCount, 1);
    expect(SessionStore.history.value.length, 1);
    expect(SessionStore.noteFor('Pushups'), 'Slow eccentric, 10kg vest');
    expect(RoutineStore.routines.value.length, 1);
    expect(BodyStore.entries.value.length, 1);
  });

  test('ReminderService.nextTrigger and formatReminderTime work for 12h/24h', () {
    final morning = DateTime(2026, 12, 10, 9, 15);
    final laterToday = ReminderService.nextTrigger(18, 30, from: morning);
    expect(laterToday, DateTime(2026, 12, 10, 18, 30));

    final passedToday = ReminderService.nextTrigger(9, 15, from: morning);
    expect(passedToday, DateTime(2026, 12, 11, 9, 15));

    final pastHour = ReminderService.nextTrigger(7, 0, from: morning);
    expect(pastHour, DateTime(2026, 12, 11, 7, 0));

    expect(formatReminderTime(0, 5, use24Hour: false), '12:05 AM');
    expect(formatReminderTime(19, 0, use24Hour: false), '7:00 PM');
    expect(formatReminderTime(0, 5, use24Hour: true), '00:05');
    expect(formatReminderTime(19, 0, use24Hour: true), '19:00');

    final cdLater = ReminderService.nextCountdown(
      11,
      0,
      from: DateTime(2026, 12, 10, 9, 15, 20),
    );
    expect(cdLater.dayLabel, 'Today');
    expect(cdLater.inLabel, '1h 45m');

    final cdTomorrow = ReminderService.nextCountdown(
      7,
      0,
      from: DateTime(2026, 12, 31, 21, 0),
    );
    expect(cdTomorrow.dayLabel, 'Tomorrow');
    expect(cdTomorrow.inLabel, '10h');
  });

  test('HomePlans.generateQuick builds unique balanced quick sessions', () {
    Exercise ex(String name, String muscle, {String eq = 'body only'}) =>
        Exercise(
          name: name,
          level: 'beginner',
          equipment: eq,
          force: 'push',
          mechanic: 'compound',
          primaryMuscles: [muscle],
          secondaryMuscles: const [],
          instructions: const [],
          imageUrls: const [],
        );

    final list = [
      ex('Pushups', 'chest'),
      ex('Air Squats', 'quadriceps'),
      ex('Plank', 'abdominals'),
      ex('Superman', 'lower back'),
      ex('Pike Pushups', 'shoulders'),
      ex('Dumbbell Curl', 'biceps', eq: 'dumbbell'),
    ];

    final body10 = HomePlans.generateQuick(
      list,
      focus: QuickFocus.fullBody,
      minutes: 10,
      bodyOnly: true,
      seed: 3,
    );
    expect(body10, isNotNull);
    expect(body10!.exercises.length, 3);
    expect(body10.exercises.every((e) => e.bodyOnly), isTrue);

    final full20 = HomePlans.generateQuick(
      list,
      focus: QuickFocus.fullBody,
      minutes: 20,
      bodyOnly: false,
      seed: 7,
    );
    expect(full20, isNotNull);
    expect(full20!.exercises.length, 5);
    expect(full20.exercises.map((e) => e.id).toSet().length, 5);

    // DailyChallengeStore resets doneToday when date rolls over
    DailyChallengeStore.restore(savedDate: '2026-01-01', savedTotal: 4);
    expect(DailyChallengeStore.doneToday.value, isFalse);
    DailyChallengeStore.doneToday.value = true;
    DailyChallengeStore.syncDate();
    expect(DailyChallengeStore.doneToday.value, isFalse);
    expect(DailyChallengeStore.totalCompleted.value, 4);
  });

  test('AuthValidator checks name, email domains, password, and strength', () {
    expect(AuthValidator.validateName(''), isNotNull);
    expect(AuthValidator.validateName('12345'), isNotNull);
    expect(AuthValidator.validateName('Ajay Dev'), isNull);

    expect(AuthValidator.validateEmail(''), isNotNull);
    expect(AuthValidator.validateEmail('Ajay'), isNotNull);
    expect(AuthValidator.validateEmail('a b@gmail.com'), isNotNull);
    expect(AuthValidator.validateEmail('.ajay@gmail.com'), isNotNull);
    expect(AuthValidator.validateEmail('ajay@gmail..com'), isNotNull);
    expect(AuthValidator.validateEmail('ajay@-gmail.com'), isNotNull);
    expect(AuthValidator.validateEmail('tempmail@gl.com'), contains('gmail.com'));
    expect(AuthValidator.validateEmail('ajay@gamil.com'), contains('gmail.com'));
    expect(AuthValidator.validateEmail('user@tempmail.com'), isNotNull);
    expect(AuthValidator.validateEmail('user@example.com'), isNotNull);
    expect(AuthValidator.validateEmail('ajay@gmail.com'), isNull);

    // Sign-in password: non-empty & >= 6 chars
    expect(AuthValidator.validatePassword('', isSignUp: false), isNotNull);
    expect(AuthValidator.validatePassword('12345', isSignUp: false), isNotNull);
    expect(AuthValidator.validatePassword('123456', isSignUp: false), isNull);

    // Sign-up password: no spaces, letters + digits, >= 6 chars
    expect(AuthValidator.validatePassword('abcdef', isSignUp: true), isNotNull);
    expect(AuthValidator.validatePassword('123456', isSignUp: true), isNotNull);
    expect(AuthValidator.validatePassword('abc 123', isSignUp: true), isNotNull);
    expect(AuthValidator.validatePassword('CoreUp1', isSignUp: true), isNull);

    expect(AuthValidator.passwordStrength('').level, 0);
    expect(AuthValidator.passwordStrength('abc').level, 1);
    expect(AuthValidator.passwordStrength('abc 123456').level, 1);
    expect(AuthValidator.passwordStrength('coreup1').level, 2);
    expect(AuthValidator.passwordStrength('CoreUp@2026').level, 3);
  });

  test('AuthService.friendlyError separates invalid email from OTP errors', () {
    const badEmailErr = AuthException(
      '{"code":"email_address_invalid","message":"Email address \\"a@gl.com\\" is invalid"}',
    );
    expect(
      AuthService.friendlyError(badEmailErr),
      equals('Please enter a valid email address.'),
    );

    const badOtpErr = AuthException('Token has expired or is invalid');
    expect(
      AuthService.friendlyError(badOtpErr, isOtp: true),
      equals('Code is invalid or expired. Try resending.'),
    );
  });

  test('CloudSyncService merges workout history, PRs, routines, and favorites', () {
    final t1 = DateTime.utc(2026, 12, 10, 8, 30);
    final t2 = DateTime.utc(2026, 12, 11, 9, 0);
    final local = {
      'version': 1,
      'profile': const UserProfile(
        name: 'Athlete',
        motto: 'Small steps, every day.',
        goal: FitnessGoal.fitness,
        weeklyTarget: 3,
      ).toJson(),
      'history': [
        WorkoutRecord(
          date: t1,
          seconds: 180,
          sets: 3,
          reps: 30,
          exercises: const ['Pushups'],
          prs: const [],
          entries: const [
            ExerciseDay(name: 'Pushups', doneSets: 3, reps: 30, seconds: 180),
          ],
        ).toJson(),
      ],
      'bestReps': {'Pushups': 12},
      'bestWeight': {'Pushups': 5.0},
      'favorites': ['Pushups'],
      'routines': const [
        CustomRoutine(
          id: 'r1',
          name: 'Morning',
          items: [RoutineItem(exerciseId: 'Pushups', sets: 3, targetReps: 12)],
        ),
      ].map((r) => r.toJson()).toList(),
      'bonusTotal': 2,
    };

    final remote = {
      'version': 1,
      'profile': const UserProfile(
        name: 'Ajay',
        motto: 'Stronger daily',
        goal: FitnessGoal.strength,
        weeklyTarget: 5,
      ).toJson(),
      'history': [
        WorkoutRecord(
          date: t1,
          seconds: 180,
          sets: 3,
          reps: 30,
          exercises: const ['Pushups'],
          prs: const [],
        ).toJson(),
        WorkoutRecord(
          date: t2,
          seconds: 240,
          sets: 4,
          reps: 40,
          exercises: const ['Squats'],
          prs: const [],
        ).toJson(),
      ],
      'bestReps': {'Pushups': 15, 'Squats': 20},
      'bestWeight': {'Pushups': 2.5, 'Squats': 10.0},
      'favorites': ['Squats'],
      'routines': const [
        CustomRoutine(
          id: 'r2',
          name: 'Leg Day',
          items: [RoutineItem(exerciseId: 'Squats', sets: 4, targetReps: 15)],
        ),
      ].map((r) => r.toJson()).toList(),
      'bonusTotal': 4,
    };

    final merged = CloudSyncService.mergeSyncPayloads(
      local,
      remote,
      localEditAt: t1,
      remoteUpdatedAt: t2,
    );

    final prof = UserProfile.fromJson(
      Map<String, dynamic>.from(merged['profile'] as Map),
    );
    expect(prof.name, equals('Ajay'));
    expect(prof.weeklyTarget, equals(5));
    expect((merged['history'] as List).length, equals(2));
    expect((merged['bestReps'] as Map)['Pushups'], equals(15));
    expect((merged['bestReps'] as Map)['Squats'], equals(20));
    expect((merged['bestWeight'] as Map)['Pushups'], equals(5.0));
    expect((merged['bestWeight'] as Map)['Squats'], equals(10.0));
    expect(
      (merged['favorites'] as List).toSet(),
      equals({'Pushups', 'Squats'}),
    );
    expect((merged['routines'] as List).length, equals(2));
    expect(merged['bonusTotal'], equals(4));
  });
}
