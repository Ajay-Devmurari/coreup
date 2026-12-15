import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_service.dart';
import 'body_store.dart';
import 'local_store.dart';
import 'profile_store.dart';
import 'reminder_service.dart';
import 'routine_store.dart';
import 'session_store.dart';
import 'settings_store.dart';

enum CloudSyncStatus {
  signedOut,
  syncing,
  synced,
  offline,
  setupRequired,
  error,
}

class CloudSyncService {
  CloudSyncService._();

  static const String tableName = 'user_sync_state';

  static const String setupSql = '''
create table if not exists public.user_sync_state (
  user_id uuid primary key references auth.users(id) on delete cascade,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.user_sync_state enable row level security;

drop policy if exists "Users read own sync state" on public.user_sync_state;
create policy "Users read own sync state"
  on public.user_sync_state for select
  using (auth.uid() = user_id);

drop policy if exists "Users insert own sync state" on public.user_sync_state;
create policy "Users insert own sync state"
  on public.user_sync_state for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users update own sync state" on public.user_sync_state;
create policy "Users update own sync state"
  on public.user_sync_state for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);''';

  static final ValueNotifier<CloudSyncStatus> status =
      ValueNotifier<CloudSyncStatus>(CloudSyncStatus.signedOut);
  static final ValueNotifier<DateTime?> lastSyncedAt = ValueNotifier<DateTime?>(
    null,
  );
  static String? lastError;

  static bool _initialized = false;
  static bool _syncing = false;
  static bool _pendingPush = false;
  static Timer? _debounce;
  static AppLifecycleListener? _lifecycle;

  static void init() {
    if (_initialized) return;
    _initialized = true;

    lastSyncedAt.value = LocalStore.lastCloudSyncAt;
    AuthService.currentUser.addListener(_onUserChanged);
    LocalStore.onLocalMutation = schedulePush;
    _lifecycle?.dispose();
    _lifecycle = AppLifecycleListener(onResume: _onResumed);

    if (AuthService.isSignedIn) {
      status.value = lastSyncedAt.value != null
          ? CloudSyncStatus.synced
          : CloudSyncStatus.syncing;
      unawaited(syncNow());
    } else {
      status.value = CloudSyncStatus.signedOut;
    }
  }

  static void _onResumed() {
    if (!AuthService.isSignedIn) return;
    final last = lastSyncedAt.value;
    if (last == null || DateTime.now().difference(last).inSeconds >= 30) {
      unawaited(syncNow());
    }
  }

  static void _onUserChanged() {
    final user = AuthService.currentUser.value;
    if (user == null) {
      _debounce?.cancel();
      _pendingPush = false;
      lastError = null;
      lastSyncedAt.value = null;
      status.value = CloudSyncStatus.signedOut;
      return;
    }

    final prevUid = LocalStore.lastSyncedUid;
    if (prevUid != null && prevUid.isNotEmpty && prevUid != user.id) {
      LocalStore.clearUserDataForAccountSwitch();
      lastSyncedAt.value = null;
    }
    unawaited(syncNow());
  }

  /// Har local edit ke 2s baad cloud push schedule karta hai (offline-first).
  static void schedulePush() {
    if (!AuthService.isSignedIn) return;
    _pendingPush = true;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () {
      unawaited(syncNow(forcePush: true));
    });
  }

  /// Turant cloud se pull + merge + push karta hai.
  static Future<bool> syncNow({bool forcePush = false}) async {
    final user = AuthService.currentUser.value;
    if (user == null) {
      status.value = CloudSyncStatus.signedOut;
      return false;
    }
    if (!AuthService.isReady) {
      await AuthService.init();
      if (!AuthService.isReady) {
        status.value = CloudSyncStatus.offline;
        lastError = 'Supabase connection unavailable.';
        return false;
      }
    }
    if (_syncing) {
      if (forcePush) _pendingPush = true;
      return false;
    }

    _syncing = true;
    _pendingPush = false;
    _debounce?.cancel();
    status.value = CloudSyncStatus.syncing;
    lastError = null;

    try {
      final client = Supabase.instance.client;
      final row = await client
          .from(tableName)
          .select('payload, updated_at')
          .eq('user_id', user.id)
          .maybeSingle();

      final nowUtc = DateTime.now().toUtc();
      final localPayload = LocalStore.exportSyncPayload();
      final localEditAt = LocalStore.lastLocalEditAt;
      final lastSync = LocalStore.lastCloudSyncAt;

      Map<String, dynamic> finalPayload = localPayload;
      var shouldPush = row == null || forcePush;
      var shouldApplyLocally = false;

      if (row != null && row['payload'] is Map) {
        final remotePayload = Map<String, dynamic>.from(row['payload'] as Map);
        final remoteUpdatedAt = DateTime.tryParse(
          row['updated_at']?.toString() ??
              remotePayload['updatedAt']?.toString() ??
              '',
        )?.toUtc();

        final freshReinstall =
            lastSync == null && _hasNoWorkoutData(localPayload);

        final onlyRemoteChanged =
            freshReinstall ||
            ((localEditAt == null ||
                    (lastSync != null && !localEditAt.isAfter(lastSync))) &&
                (remoteUpdatedAt != null &&
                    (lastSync == null || remoteUpdatedAt.isAfter(lastSync))));

        final onlyLocalChanged =
            !freshReinstall &&
            lastSync != null &&
            localEditAt != null &&
            localEditAt.isAfter(lastSync) &&
            (remoteUpdatedAt == null || !remoteUpdatedAt.isAfter(lastSync));

        if (onlyRemoteChanged && !forcePush) {
          finalPayload = remotePayload;
          shouldApplyLocally = true;
          shouldPush = false;
        } else if (onlyLocalChanged) {
          finalPayload = localPayload;
          shouldPush = true;
        } else {
          finalPayload = mergeSyncPayloads(
            localPayload,
            remotePayload,
            localEditAt: localEditAt,
            remoteUpdatedAt: remoteUpdatedAt,
            lastSyncAt: lastSync,
          );
          shouldApplyLocally = true;
          shouldPush = true;
        }
      }

      if (shouldPush) {
        finalPayload = {
          ...finalPayload,
          'updatedAt': nowUtc.toIso8601String(),
        };
        await client.from(tableName).upsert({
          'user_id': user.id,
          'payload': finalPayload,
          'updated_at': nowUtc.toIso8601String(),
        });
      }

      if (shouldApplyLocally) {
        LocalStore.applySyncPayload(finalPayload, syncedAt: nowUtc);
        if (ReminderService.isReady) {
          unawaited(_restoreReminderPermissionAndSchedule());
        }
      } else {
        LocalStore.setLastCloudSyncAt(nowUtc);
      }

      LocalStore.setLastSyncedUid(user.id);
      lastSyncedAt.value = nowUtc;
      status.value = CloudSyncStatus.synced;
      return true;
    } catch (e) {
      debugPrint('CloudSyncService error: $e');
      lastError = _friendlySyncError(e);
      if (_isMissingTableError(e)) {
        status.value = CloudSyncStatus.setupRequired;
      } else if (_isNetworkError(e)) {
        status.value = CloudSyncStatus.offline;
      } else {
        status.value = CloudSyncStatus.error;
      }
      return false;
    } finally {
      _syncing = false;
      if (_pendingPush && AuthService.isSignedIn) {
        schedulePush();
      }
    }
  }

  /// Local aur cloud snapshots ko bina kisi workout/PR ke loss ke merge karta hai.
  @visibleForTesting
  static Map<String, dynamic> mergeSyncPayloads(
    Map<String, dynamic> local,
    Map<String, dynamic> remote, {
    DateTime? localEditAt,
    DateTime? remoteUpdatedAt,
    DateTime? lastSyncAt,
  }) {
    if (remote.isEmpty) return Map<String, dynamic>.from(local);
    if (local.isEmpty) return Map<String, dynamic>.from(remote);

    final remoteNewer =
        remoteUpdatedAt != null &&
        (localEditAt == null || remoteUpdatedAt.isAfter(localEditAt));

    // 1. Workout history union (dedupe by timestamp + duration + sets + reps)
    final histMap = <String, WorkoutRecord>{};
    for (final src in [remote['history'], local['history']]) {
      if (src is! List) continue;
      for (final item in src.whereType<Map>()) {
        final rec = WorkoutRecord.fromJson(Map<String, dynamic>.from(item));
        final key =
            '${rec.date.toUtc().millisecondsSinceEpoch}_${rec.seconds}_${rec.sets}_${rec.reps}';
        final existing = histMap[key];
        if (existing == null || rec.entries.length > existing.entries.length) {
          histMap[key] = rec;
        }
      }
    }
    final mergedHistory = histMap.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    // 2. Best reps & best weights -> max value per exercise
    final bestReps = <String, int>{};
    for (final src in [remote['bestReps'], local['bestReps']]) {
      if (src is! Map) continue;
      for (final e in src.entries) {
        if (e.value is num) {
          final k = e.key.toString();
          final v = (e.value as num).toInt();
          if (v > (bestReps[k] ?? 0)) bestReps[k] = v;
        }
      }
    }

    final bestWeight = <String, double>{};
    for (final src in [remote['bestWeight'], local['bestWeight']]) {
      if (src is! Map) continue;
      for (final e in src.entries) {
        if (e.value is num) {
          final k = e.key.toString();
          final v = (e.value as num).toDouble();
          if (v > (bestWeight[k] ?? 0)) bestWeight[k] = v;
        }
      }
    }

    // 3. Notes -> merge (newer wins on conflict)
    final notes = <String, String>{};
    final orderedNotes = remoteNewer
        ? [local['notes'], remote['notes']]
        : [remote['notes'], local['notes']];
    for (final src in orderedNotes) {
      if (src is! Map) continue;
      for (final e in src.entries) {
        final v = e.value?.toString().trim() ?? '';
        if (v.isNotEmpty) notes[e.key.toString()] = v;
      }
    }

    // 4. Day plans -> union IDs per date
    final plans = <String, List<String>>{};
    for (final src in [remote['plans'], local['plans']]) {
      if (src is! Map) continue;
      for (final e in src.entries) {
        if (e.value is! List) continue;
        final k = e.key.toString();
        final set = <String>{...?plans[k]};
        for (final id in (e.value as List)) {
          set.add(id.toString());
        }
        plans[k] = set.toList();
      }
    }

    // 5. Custom routines -> merge by id (newer wins on same id)
    final routineMap = <String, CustomRoutine>{};
    final orderedRoutines = remoteNewer
        ? [local['routines'], remote['routines']]
        : [remote['routines'], local['routines']];
    for (final src in orderedRoutines) {
      if (src is! List) continue;
      for (final item in src.whereType<Map>()) {
        final r = CustomRoutine.fromJson(Map<String, dynamic>.from(item));
        if (r.id.isNotEmpty && r.items.isNotEmpty) {
          routineMap[r.id] = r;
        }
      }
    }

    final today = SessionStore.todayKey();
    final routinesDoneIds = <String>{};
    for (final src in [local, remote]) {
      if (src['routinesDoneDate']?.toString() == today &&
          src['routinesDoneIds'] is List) {
        for (final id in (src['routinesDoneIds'] as List)) {
          routinesDoneIds.add(id.toString());
        }
      }
    }

    // 6. Body log -> dedupe by timestamp + weight
    final bodyMap = <String, BodyEntry>{};
    for (final src in [remote['bodyLog'], local['bodyLog']]) {
      if (src is! List) continue;
      for (final item in src.whereType<Map>()) {
        final entry = BodyEntry.fromJson(Map<String, dynamic>.from(item));
        if (entry.weightKg <= 0) continue;
        final key =
            '${entry.date.toUtc().millisecondsSinceEpoch}_${entry.weightKg}';
        bodyMap[key] = entry;
      }
    }
    final mergedBody = bodyMap.values.toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    // 7. Favorites & Today's plan -> union
    final favorites = <String>{};
    for (final src in [remote['favorites'], local['favorites']]) {
      if (src is! List) continue;
      for (final id in src) {
        favorites.add(id.toString());
      }
    }

    final todayPlan = <String>{};
    for (final src in [local, remote]) {
      if (src['todayPlanDate']?.toString() == today &&
          src['todayPlan'] is List) {
        for (final id in (src['todayPlan'] as List)) {
          todayPlan.add(id.toString());
        }
      }
    }

    // 8. Daily challenge bonus
    final localBonus = (local['bonusTotal'] as num?)?.toInt() ?? 0;
    final remoteBonus = (remote['bonusTotal'] as num?)?.toInt() ?? 0;
    final bonusTotal = localBonus >= remoteBonus ? localBonus : remoteBonus;
    final bonusDate =
        (local['bonusDate']?.toString() == today ||
            remote['bonusDate']?.toString() == today)
        ? today
        : (local['bonusDate']?.toString() ?? remote['bonusDate']?.toString());

    // 9. Profile & Settings -> prefer customized profile, otherwise newer timestamp
    final localProf = local['profile'] is Map
        ? UserProfile.fromJson(Map<String, dynamic>.from(local['profile'] as Map))
        : ProfileStore.profile.value;
    final remoteProf = remote['profile'] is Map
        ? UserProfile.fromJson(
            Map<String, dynamic>.from(remote['profile'] as Map),
          )
        : localProf;

    final localIsDefault =
        localProf.motto == 'Small steps, every day.' &&
        localProf.weeklyTarget == 3 &&
        localProf.goal == FitnessGoal.fitness &&
        localProf.avatarBase64 == null;
    final remoteIsDefault =
        remoteProf.name == 'Athlete' &&
        remoteProf.motto == 'Small steps, every day.' &&
        remoteProf.weeklyTarget == 3 &&
        remoteProf.goal == FitnessGoal.fitness &&
        remoteProf.avatarBase64 == null;

    var chosenProf = (localIsDefault && !remoteIsDefault)
        ? remoteProf
        : ((!remoteIsDefault && remoteNewer) ? remoteProf : localProf);
    if ((chosenProf.avatarBase64 == null || chosenProf.avatarBase64!.isEmpty)) {
      final fallbackAvatar =
          localProf.avatarBase64 ?? remoteProf.avatarBase64;
      if (fallbackAvatar != null && fallbackAvatar.isNotEmpty) {
        chosenProf = chosenProf.copyWith(avatarBase64: fallbackAvatar);
      }
    }

    final localSettings = local['settings'] is Map
        ? Map<String, dynamic>.from(local['settings'] as Map)
        : <String, dynamic>{};
    final remoteSettings = remote['settings'] is Map
        ? Map<String, dynamic>.from(remote['settings'] as Map)
        : <String, dynamic>{};
    final chosenSettings =
        remoteSettings.isNotEmpty && (localSettings.isEmpty || remoteNewer)
        ? remoteSettings
        : localSettings;

    return {
      'version': 1,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
      'profile': chosenProf.toJson(),
      'settings': chosenSettings,
      'history': mergedHistory.map((r) => r.toJson()).toList(),
      'bestReps': bestReps,
      'bestWeight': bestWeight,
      'notes': notes,
      'plans': plans,
      'routines': routineMap.values.map((r) => r.toJson()).toList(),
      'routinesDoneDate': routinesDoneIds.isNotEmpty ? today : null,
      'routinesDoneIds': routinesDoneIds.toList(),
      'bodyLog': mergedBody.map((e) => e.toJson()).toList(),
      'favorites': favorites.toList(),
      'todayPlan': todayPlan.toList(),
      'todayPlanDate': today,
      'bonusDate': bonusDate,
      'bonusTotal': bonusTotal,
    };
  }

  static Future<void> _restoreReminderPermissionAndSchedule() async {
    await ReminderService.refreshAllStatuses();
    if (SettingsStore.reminderEnabled.value &&
        !ReminderService.notificationsAllowed.value) {
      await ReminderService.requestPermission();
    }
    await ReminderService.syncFromSettings();
  }

  static bool _hasNoWorkoutData(Map<String, dynamic> p) {
    bool emptyList(dynamic v) => v is! List || v.isEmpty;
    bool emptyMap(dynamic v) => v is! Map || v.isEmpty;
    return emptyList(p['history']) &&
        emptyMap(p['bestReps']) &&
        emptyMap(p['bestWeight']) &&
        emptyList(p['routines']) &&
        emptyList(p['bodyLog']) &&
        emptyList(p['favorites']) &&
        emptyMap(p['notes']) &&
        ((p['bonusTotal'] as num?)?.toInt() ?? 0) == 0;
  }

  static bool _isMissingTableError(Object err) {
    final s = err.toString().toLowerCase();
    return s.contains('pgrst205') ||
        s.contains('42p01') ||
        s.contains('could not find the table') ||
        s.contains('does not exist');
  }

  static bool _isNetworkError(Object err) {
    final s = err.toString().toLowerCase();
    return s.contains('socketexception') ||
        s.contains('failed host lookup') ||
        s.contains('clientexception') ||
        s.contains('network') ||
        s.contains('timed out');
  }

  static String _friendlySyncError(Object err) {
    if (_isMissingTableError(err)) {
      return 'Run user_sync_state SQL in Supabase first.';
    }
    if (_isNetworkError(err)) {
      return 'Offline — changes saved on device.';
    }
    final line = err.toString().trim().split('\n').first;
    return line.length <= 72 ? line : '${line.substring(0, 69)}...';
  }
}
