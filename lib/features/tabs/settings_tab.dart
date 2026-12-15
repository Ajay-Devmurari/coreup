import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/circular_reveal_route.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/press_scale.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../data/auth_service.dart';
import '../../data/cloud_sync_service.dart';
import '../../data/exercise_store.dart';
import '../../data/local_store.dart';
import '../../data/profile_store.dart';
import '../../data/reminder_service.dart';
import '../../data/routine_store.dart';
import '../../data/session_store.dart';
import '../../data/settings_store.dart';
import '../auth/auth_screen.dart';
import '../profile/profile_screen.dart';
import 'export_backup_sheet.dart';
import 'reminder_time_sheet.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        children: [
          _FadeUp(
            delayMs: 0,
            child: Text(
              'Settings',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 18),
          _FadeUp(delayMs: 60, child: _section(p, 'Account')),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 100, child: _profileTile(context, p)),
          const SizedBox(height: 24),
          _FadeUp(delayMs: 140, child: _section(p, 'Schedule & Alerts')),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 180, child: const _ReminderCard()),
          const SizedBox(height: 24),
          _FadeUp(delayMs: 220, child: _section(p, 'Workout')),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 260, child: const _RestTimerCard()),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 320, child: _feedbackGroupCard(p)),
          const SizedBox(height: 24),
          _FadeUp(delayMs: 380, child: _section(p, 'Appearance')),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 420, child: const _ThemeSwitch()),
          const SizedBox(height: 24),
          _FadeUp(delayMs: 450, child: _section(p, 'Data & Storage')),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 480, child: _dataGroupCard(context, p)),
          const SizedBox(height: 24),
          _FadeUp(delayMs: 510, child: _section(p, 'About')),
          const SizedBox(height: 10),
          _FadeUp(delayMs: 540, child: _aboutGroupCard(p)),
          const SizedBox(height: 20),
          _FadeUp(delayMs: 580, child: const _AuthActionCard()),
        ],
      ),
    );
  }

  Widget _section(AppPalette p, String text) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        color: p.textMuted,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _profileTile(BuildContext context, AppPalette p) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        ProfileStore.profile,
        AuthService.currentUser,
      ]),
      builder: (context, _) {
        final prof = ProfileStore.profile.value;
        final user = AuthService.currentUser.value;
        final email = user?.email;

        return PressScale(
          scale: 0.97,
          onTapUp: (d) {
            SettingsStore.hapticSelection();
            openProfile(context, origin: d.globalPosition);
          },
          child: GlassCard(
            radius: 22,
            child: Row(
              children: [
                ProfileAvatar(profile: prof, size: 52, fontSize: 20),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              prof.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (email != null) ...[
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.verified_rounded,
                              size: 15,
                              color: Color(0xFF22C55E),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email ?? '${prof.goal.label}  •  ${prof.weeklyTarget}d / week',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: p.textMuted),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _feedbackGroupCard(AppPalette p) {
    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          _groupedToggleRow(
            p,
            icon: Icons.volume_up_rounded,
            title: 'Rest sound',
            subtitle: 'Play alert tone when rest timer ends',
            listenable: SettingsStore.soundEnabled,
            onToggle: (next) {
              SettingsStore.soundEnabled.value = next;
              SettingsStore.hapticSelection();
              if (next) SettingsStore.playRestAlert();
            },
          ),
          Divider(height: 1, color: p.track),
          _groupedToggleRow(
            p,
            icon: Icons.vibration_rounded,
            title: 'Haptic feedback',
            subtitle: 'Vibration on sets and rest',
            listenable: SettingsStore.haptics,
            onToggle: (next) {
              SettingsStore.haptics.value = next;
              if (next) HapticFeedback.selectionClick();
            },
          ),
        ],
      ),
    );
  }

  Widget _groupedToggleRow(
    AppPalette p, {
    required IconData icon,
    required String title,
    required String subtitle,
    required ValueNotifier<bool> listenable,
    required ValueChanged<bool> onToggle,
  }) {
    return ValueListenableBuilder<bool>(
      valueListenable: listenable,
      builder: (context, enabled, _) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onToggle(!enabled),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 18, color: p.textMuted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(color: p.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _PillSwitch(enabled: enabled),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dataGroupCard(BuildContext context, AppPalette p) {
    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          _groupedActionRow(
            p,
            icon: Icons.ios_share_rounded,
            text: 'Export workout history',
            onTap: () => showExportSheet(context),
          ),
          Divider(height: 1, color: p.track),
          _groupedActionRow(
            p,
            icon: Icons.restore_rounded,
            text: 'Restore backup',
            onTap: () => showRestoreBackupSheet(context),
          ),
          Divider(height: 1, color: p.track),
          _groupedActionRow(
            p,
            icon: Icons.delete_outline_rounded,
            text: 'Reset workout history',
            danger: true,
            onTap: () => _confirmReset(context),
          ),
          Divider(height: 1, color: p.track),
          _groupedInfoRow(
            p,
            'Local save',
            LocalStore.isReady
                ? 'Active (on device)'
                : 'Inactive — rebuild app',
          ),
          Divider(height: 1, color: p.track),
          _cloudSyncRow(context, p),
        ],
      ),
    );
  }

  Widget _cloudSyncRow(BuildContext context, AppPalette p) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        CloudSyncService.status,
        CloudSyncService.lastSyncedAt,
        AuthService.currentUser,
      ]),
      builder: (context, _) {
        final st = CloudSyncService.status.value;
        final syncedAt = CloudSyncService.lastSyncedAt.value;
        final signedIn = AuthService.isSignedIn;

        final IconData icon;
        final Color iconColor;
        final String subtitle;

        if (!signedIn || st == CloudSyncStatus.signedOut) {
          icon = IconsaxPlusLinear.cloud_change;
          iconColor = p.textMuted;
          subtitle = 'Sign in to sync across devices';
        } else {
          switch (st) {
            case CloudSyncStatus.syncing:
              icon = IconsaxPlusLinear.cloud_change;
              iconColor = p.accent;
              subtitle = 'Syncing with cloud...';
            case CloudSyncStatus.synced:
              icon = IconsaxPlusBold.cloud_connection;
              iconColor = p.accent;
              subtitle = syncedAt == null
                  ? 'Synced'
                  : 'Synced • ${_agoLabel(syncedAt)}';
            case CloudSyncStatus.setupRequired:
              icon = IconsaxPlusBold.cloud_cross;
              iconColor = const Color(0xFFE5A00D);
              subtitle = 'Setup needed — tap for SQL';
            case CloudSyncStatus.offline:
              icon = IconsaxPlusLinear.cloud_cross;
              iconColor = p.textMuted;
              subtitle = 'Offline — saved on device';
            case CloudSyncStatus.error:
              icon = IconsaxPlusBold.cloud_cross;
              iconColor = const Color(0xFFE5484D);
              subtitle = CloudSyncService.lastError ?? 'Sync failed — tap to retry';
            case CloudSyncStatus.signedOut:
              icon = IconsaxPlusLinear.cloud_change;
              iconColor = p.textMuted;
              subtitle = 'Sign in to sync across devices';
          }
        }

        return PressScale(
          scale: 0.98,
          behavior: HitTestBehavior.opaque,
          onTap: () {
            SettingsStore.hapticSelection();
            if (!signedIn) {
              Navigator.of(context, rootNavigator: true).push(
                CircularRevealRoute(
                  builder: (_) => const AuthScreen(),
                  origin: Offset(
                    MediaQuery.sizeOf(context).width / 2,
                    MediaQuery.sizeOf(context).height * 0.65,
                  ),
                ),
              );
            } else if (st == CloudSyncStatus.setupRequired) {
              _showSyncSqlDialog(context, p);
            } else {
              CloudSyncService.syncNow(forcePush: true);
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Icon(icon, size: 19, color: iconColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cloud sync',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  st == CloudSyncStatus.syncing
                      ? Icons.sync_rounded
                      : Icons.chevron_right_rounded,
                  size: 18,
                  color: p.textMuted,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _agoLabel(DateTime dt) {
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.inSeconds < 45) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  Future<void> _showSyncSqlDialog(BuildContext context, AppPalette p) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        title: Text(
          '1-step Supabase sync setup',
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Supabase Dashboard -> SQL Editor mein neeche diya SQL copy karke Run karo, phir Sync tap karo.',
              style: TextStyle(color: p.textMuted, fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 10),
            Container(
              constraints: const BoxConstraints(maxHeight: 160),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.surfaceHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  CloudSyncService.setupSql,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 10.5,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Close', style: TextStyle(color: p.textMuted)),
          ),
          TextButton(
            onPressed: () async {
              await Clipboard.setData(
                const ClipboardData(text: CloudSyncService.setupSql),
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                  const SnackBar(
                    content: Text('SQL copied — run it in Supabase SQL Editor!'),
                  ),
                );
              }
            },
            child: Text(
              'Copy SQL',
              style: TextStyle(color: p.accent, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _aboutGroupCard(AppPalette p) {
    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        children: [
          _groupedInfoRow(p, 'Version', '1.0.0'),
          Divider(height: 1, color: p.track),
          _groupedInfoRow(p, 'Exercise data', 'Free Exercise DB (public domain)'),
        ],
      ),
    );
  }

  Widget _groupedActionRow(
    AppPalette p, {
    required IconData icon,
    required String text,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    final fg = danger ? const Color(0xFFE5484D) : p.textPrimary;
    return PressScale(
      scale: 0.98,
      behavior: HitTestBehavior.opaque,
      onTap: () {
        SettingsStore.hapticSelection();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: fg,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.textMuted, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _groupedInfoRow(AppPalette p, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Text(label, style: TextStyle(color: p.textMuted, fontSize: 13)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final p = context.pal;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        title: Text(
          'Reset history?',
          style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'All workouts and your streak will be removed.',
          style: TextStyle(color: p.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: p.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Reset',
              style: TextStyle(
                color: Color(0xFFE5484D),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok == true) {
      SessionStore.clearHistory(
        keepTodayPlan: ExerciseStore.todayPlan.value.toList(),
      );
      RoutineStore.clearDoneToday();
    }
  }
}

class _RestTimerCard extends StatelessWidget {
  const _RestTimerCard();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return ValueListenableBuilder<int>(
      valueListenable: SettingsStore.restSeconds,
      builder: (context, current, _) => GlassCard(
        radius: 20,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Default rest timer',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Rest duration between sets',
                        style: TextStyle(color: p.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceHigh,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${current}s',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var i = 0; i < SettingsStore.restOptions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _chip(
                      p,
                      SettingsStore.restOptions[i],
                      SettingsStore.restOptions[i] == current,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(AppPalette p, int sec, bool selected) {
    return GestureDetector(
      onTap: () {
        SettingsStore.hapticSelection();
        SettingsStore.restSeconds.value = sec;
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.accent : p.surfaceHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '${sec}s',
          style: TextStyle(
            color: selected ? p.onAccent : p.textMuted,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _ReminderCard extends StatefulWidget {
  const _ReminderCard();

  @override
  State<_ReminderCard> createState() => _ReminderCardState();
}

class _ReminderCardState extends State<_ReminderCard>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ReminderService.refreshAllStatuses();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ReminderService.refreshAllStatuses().then((_) {
        ReminderService.syncFromSettings();
      });
    }
  }

  void _showMsg(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _pickTime() async {
    final picked = await showReminderTimeSheet(
      context,
      initial: TimeOfDay(
        hour: SettingsStore.reminderHour.value,
        minute: SettingsStore.reminderMinute.value,
      ),
    );
    if (picked == null) return;
    SettingsStore.hapticSelection();
    SettingsStore.reminderHour.value = picked.hour;
    SettingsStore.reminderMinute.value = picked.minute;
    if (!SettingsStore.reminderEnabled.value) {
      final granted = await ReminderService.requestPermission();
      SettingsStore.reminderEnabled.value = true;
      if (!granted) {
        _showMsg(
          ReminderService.isReady
              ? 'Allow notifications in Phone Settings to receive reminders.'
              : 'Full app rebuild needed (stop & run flutter run).',
        );
      }
    }
    final ok = await ReminderService.syncFromSettings();
    if (!ok) {
      _showMsg('Could not schedule reminder yet — rebuild & reinstall app.');
    }
  }

  Future<void> _enableWithPermission({bool openSettingsIfDenied = false}) async {
    final granted = await ReminderService.requestPermission();
    if (!granted) {
      if (openSettingsIfDenied) {
        await ReminderService.openNotificationSettings();
      } else {
        _showMsg(
          ReminderService.isReady
              ? 'Allow notifications in Phone Settings to receive reminders.'
              : 'Full app rebuild needed (stop & run flutter run).',
        );
      }
      return;
    }
    SettingsStore.reminderEnabled.value = true;
    final scheduled = await ReminderService.syncFromSettings();
    if (!scheduled) {
      _showMsg('Could not schedule reminder yet — rebuild & reinstall app.');
    }
  }

  Future<void> _toggle(bool next) async {
    SettingsStore.hapticSelection();
    if (next) {
      await _enableWithPermission(openSettingsIfDenied: true);
      return;
    }
    SettingsStore.reminderEnabled.value = false;
    await ReminderService.syncFromSettings();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return AnimatedBuilder(
      animation: Listenable.merge([
        SettingsStore.reminderEnabled,
        SettingsStore.reminderHour,
        SettingsStore.reminderMinute,
        SettingsStore.use24Hour,
        ReminderService.notificationsAllowed,
      ]),
      builder: (context, _) {
        final enabled = SettingsStore.reminderEnabled.value;
        final notifOk = ReminderService.notificationsAllowed.value;
        final isOn = enabled && notifOk;
        final hour = SettingsStore.reminderHour.value;
        final minute = SettingsStore.reminderMinute.value;
        final use24 = SettingsStore.use24Hour.value;
        final timeLabel = formatReminderTime(hour, minute, use24Hour: use24);
        final cd = ReminderService.nextCountdown(hour, minute);

        return GlassCard(
          radius: 22,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isOn
                          ? p.accent.withValues(alpha: 0.14)
                          : p.surfaceHigh,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOutBack,
                      transitionBuilder: (child, anim) =>
                          ScaleTransition(scale: anim, child: child),
                      child: Icon(
                        isOn
                            ? IconsaxPlusBold.notification
                            : IconsaxPlusLinear.notification,
                        key: ValueKey<bool>(isOn),
                        size: 19,
                        color: isOn ? p.accent : p.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily workout nudge',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        GestureDetector(
                          onTap: !notifOk
                              ? () => _enableWithPermission(
                                    openSettingsIfDenied: true,
                                  )
                              : null,
                          child: Text(
                            !enabled
                                ? 'Never miss your daily home session'
                                : (!notifOk
                                    ? 'Tap switch or here to allow notifications'
                                    : '${cd.dayLabel} • in ${cd.inLabel}'),
                            style: TextStyle(
                              color: p.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _toggle(!isOn),
                    child: _PillSwitch(enabled: isOn),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              PressScale(
                scale: 0.98,
                onTap: _pickTime,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceHigh,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          timeLabel,
                          style: TextStyle(
                            color: isOn ? p.textPrimary : p.textMuted,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 14,
                              color: p.accent,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Change',
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PillSwitch extends StatelessWidget {
  final bool enabled;

  const _PillSwitch({required this.enabled});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: 48,
      height: 28,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: enabled ? p.accent : p.surfaceHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        alignment: enabled ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: enabled ? p.onAccent : p.textMuted,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

// Light / Dark segmented switch: pill slide karti hai
// Light / Dark switch: pill slide karti hai, aur tap ki jagah se theme reveal hota hai
class _ThemeSwitch extends StatelessWidget {
  const _ThemeSwitch();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppThemeController.mode,
      builder: (context, mode, _) {
        final isDark = mode == ThemeMode.dark;

        return Container(
          height: 54,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: p.surfaceHigh,
            borderRadius: BorderRadius.circular(27),
          ),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutBack,
                alignment: isDark ? Alignment.centerRight : Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.accent,
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  _option(context, p, 'Light', !isDark, ThemeMode.light),
                  _option(context, p, 'Dark', isDark, ThemeMode.dark),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _option(
      BuildContext context,
      AppPalette p,
      String text,
      bool selected,
      ThemeMode mode,
      ) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          SettingsStore.hapticSelection();
          AppThemeController.switchTo(context, mode, d.globalPosition);
        },
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: TextStyle(
              color: selected ? p.onAccent : p.textMuted,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
            child: Text(text),
          ),
        ),
      ),
    );
  }
}

// Ek baar slide-up + fade entrance, delay ke saath
class _FadeUp extends StatefulWidget {
  final int delayMs;
  final Widget child;

  const _FadeUp({required this.delayMs, required this.child});

  @override
  State<_FadeUp> createState() => _FadeUpState();
}

class _FadeUpState extends State<_FadeUp> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _curve.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(_curve),
        child: widget.child,
      ),
    );
  }
}

enum _AuthBtnPhase { idle, loading, done }

class _AuthActionCard extends StatefulWidget {
  const _AuthActionCard();

  @override
  State<_AuthActionCard> createState() => _AuthActionCardState();
}

class _AuthActionCardState extends State<_AuthActionCard> {
  _AuthBtnPhase _phase = _AuthBtnPhase.idle;

  Future<void> _onLogout(Offset origin) async {
    if (_phase != _AuthBtnPhase.idle) return;
    SettingsStore.hapticMedium();
    setState(() => _phase = _AuthBtnPhase.loading);

    await Future.wait([
      AuthService.signOut(),
      Future<void>.delayed(const Duration(milliseconds: 380)),
    ]);
    if (!mounted) return;

    SettingsStore.hapticHeavy();
    setState(() => _phase = _AuthBtnPhase.done);
    await Future<void>.delayed(const Duration(milliseconds: 260));
    if (!mounted) return;

    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      CircularRevealRoute<void>(
        origin: origin,
        builder: (_) => const AuthScreen(),
      ),
      (_) => false,
    );
  }

  void _onSignIn(Offset origin) {
    SettingsStore.hapticSelection();
    Navigator.of(context, rootNavigator: true).push(
      CircularRevealRoute<void>(
        origin: origin,
        builder: (_) => const AuthScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    const danger = Color(0xFFE5484D);
    const success = Color(0xFF22C55E);

    return ValueListenableBuilder(
      valueListenable: AuthService.currentUser,
      builder: (context, user, _) {
        final signedIn = user != null;
        if (!signedIn && _phase == _AuthBtnPhase.idle) {
          return PressScale(
            scale: 0.97,
            onTapUp: (d) => _onSignIn(d.globalPosition),
            child: GlassCard(
              radius: 20,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: p.accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(Icons.login_rounded, size: 18, color: p.accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sign in or create account',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Back up & sync your CoreUp profile',
                          style: TextStyle(color: p.textMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: p.textMuted),
                ],
              ),
            ),
          );
        }

        final bg = _phase == _AuthBtnPhase.done
            ? success.withValues(alpha: 0.16)
            : danger.withValues(alpha: 0.12);
        final fg = _phase == _AuthBtnPhase.done ? success : danger;

        return PressScale(
          scale: 0.96,
          onTapUp: (d) => _onLogout(d.globalPosition),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: fg.withValues(alpha: 0.28),
                width: 1,
              ),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) => ScaleTransition(
                scale: anim,
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: switch (_phase) {
                _AuthBtnPhase.idle => Row(
                    key: const ValueKey<String>('logout_idle'),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.logout_rounded, size: 18, color: fg),
                      const SizedBox(width: 8),
                      Text(
                        'Log out',
                        style: TextStyle(
                          color: fg,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                _AuthBtnPhase.loading => Row(
                    key: const ValueKey<String>('logout_loading'),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: fg,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Logging out...',
                        style: TextStyle(
                          color: fg,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                _AuthBtnPhase.done => Row(
                    key: const ValueKey<String>('logout_done'),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_rounded, size: 20, color: fg),
                      const SizedBox(width: 8),
                      Text(
                        'Logged out',
                        style: TextStyle(
                          color: fg,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
              },
            ),
          ),
        );
      },
    );
  }
}     