import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/exercise_frames.dart';
import '../../core/widgets/press_scale.dart';
import '../../data/exercise_model.dart';
import '../../data/exercise_store.dart';
import '../../data/home_plans.dart';
import '../../data/session_models.dart';
import '../../data/settings_store.dart';
import '../tabs/exercise_detail_sheet.dart';
import 'session_launcher.dart';

Future<void> showHomePlanSheet(BuildContext parent, HomePlan plan) {
  return showModalBottomSheet<void>(
    context: parent,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _HomePlanSheet(parent: parent, plan: plan),
  );
}

Future<void> showQuickMixSheet(
  BuildContext parent,
  List<Exercise> all, {
  bool initialBodyOnly = false,
}) {
  return showModalBottomSheet<void>(
    context: parent,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _QuickMixSheet(
      parent: parent,
      all: all,
      initialBodyOnly: initialBodyOnly,
    ),
  );
}

class _HomePlanSheet extends StatelessWidget {
  final BuildContext parent;
  final HomePlan plan;

  const _HomePlanSheet({required this.parent, required this.plan});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final maxH = MediaQuery.sizeOf(context).height * 0.85;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SheetHandle(),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _tagPill(p, plan.equipmentTag),
                    const SizedBox(width: 8),
                    Text(
                      '${plan.exercises.length} exercises  •  ~${plan.approxMinutes} min',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  plan.title,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  plan.subtitle,
                  style: TextStyle(color: p.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: _ExercisePreviewList(exercises: plan.exercises),
                ),
                const SizedBox(height: 16),
                _PlanActionBar(parent: parent, plan: plan),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickMixSheet extends StatefulWidget {
  final BuildContext parent;
  final List<Exercise> all;
  final bool initialBodyOnly;

  const _QuickMixSheet({
    required this.parent,
    required this.all,
    required this.initialBodyOnly,
  });

  @override
  State<_QuickMixSheet> createState() => _QuickMixSheetState();
}

class _QuickMixSheetState extends State<_QuickMixSheet> {
  static const List<int> _durations = [10, 15, 20];

  late bool _bodyOnly = widget.initialBodyOnly;
  QuickFocus _focus = QuickFocus.fullBody;
  int _minutes = 10;
  int _seed = 1;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final maxH = MediaQuery.sizeOf(context).height * 0.88;
    final plan = HomePlans.generateQuick(
      widget.all,
      focus: _focus,
      minutes: _minutes,
      bodyOnly: _bodyOnly,
      seed: _seed,
    );

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SheetHandle(),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Quick Mix',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    PressScale(
                      scale: 0.94,
                      onTap: () {
                        SettingsStore.hapticSelection();
                        setState(() => _seed += 1);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: p.surfaceHigh,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.shuffle_rounded,
                              size: 14,
                              color: p.accent,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Shuffle',
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: p.surfaceHigh,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final m in _durations)
                            GestureDetector(
                              onTap: () {
                                if (_minutes == m) return;
                                SettingsStore.hapticSelection();
                                setState(() => _minutes = m);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _minutes == m
                                      ? p.accent
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${m}m',
                                  style: TextStyle(
                                    color: _minutes == m
                                        ? p.onAccent
                                        : p.textMuted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () {
                        SettingsStore.hapticSelection();
                        setState(() => _bodyOnly = !_bodyOnly);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: _bodyOnly
                              ? p.accent.withValues(alpha: 0.16)
                              : p.surfaceHigh,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: _bodyOnly ? p.accent : Colors.transparent,
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          'No equipment',
                          style: TextStyle(
                            color: _bodyOnly ? p.accent : p.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      for (var i = 0; i < QuickFocus.values.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        _focusChip(p, QuickFocus.values[i]),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (plan != null) ...[
                  Flexible(
                    child: _ExercisePreviewList(exercises: plan.exercises),
                  ),
                  const SizedBox(height: 16),
                  _PlanActionBar(parent: widget.parent, plan: plan),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _focusChip(AppPalette p, QuickFocus f) {
    final active = _focus == f;
    return GestureDetector(
      onTap: () {
        if (active) return;
        SettingsStore.hapticSelection();
        setState(() => _focus = f);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? p.accent : p.surfaceHigh,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          f.label,
          style: TextStyle(
            color: active ? p.onAccent : p.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).pop(),
      child: SizedBox(
        width: double.infinity,
        height: 28,
        child: Center(
          child: Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: p.textDim,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _tagPill(AppPalette p, String label) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: p.surfaceHigh,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: p.textPrimary,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _ExercisePreviewList extends StatelessWidget {
  final List<Exercise> exercises;

  const _ExercisePreviewList({required this.exercises});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return ListView.separated(
      shrinkWrap: true,
      physics: const BouncingScrollPhysics(),
      itemCount: exercises.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final ex = exercises[i];
        final planned = PlannedExercise.from(ex);
        final thumb = ex.imageUrls.isEmpty ? null : ex.imageUrls.first;

        return PressScale(
          scale: 0.97,
          onTap: () => showExerciseDetail(context, ex),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: p.surfaceHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 52,
                    height: 52,
                    child: ExerciseImage(url: thumb, cacheWidth: 160),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ex.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${ex.group}  •  ${planned.logs.length} × ${planned.targetReps} ${planned.unit}',
                        style: TextStyle(color: p.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: p.textMuted, size: 20),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PlanActionBar extends StatelessWidget {
  final BuildContext parent;
  final HomePlan plan;

  const _PlanActionBar({required this.parent, required this.plan});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(
      children: [
        Expanded(
          child: PressScale(
            scale: 0.96,
            onTap: () {
              SettingsStore.hapticSelection();
              final ids = plan.exercises.map((e) => e.id).toList();
              final added = ExerciseStore.addAllToday(ids);
              Navigator.of(context).pop();
              final msg = added > 0
                  ? 'Added $added exercise${added == 1 ? '' : 's'} from "${plan.title}" to Today.'
                  : 'All exercises from "${plan.title}" are already in Today.';
              ScaffoldMessenger.maybeOf(parent)
                ?..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: p.surfaceHigh,
                    content: Text(
                      msg,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
            },
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.surfaceHigh,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Add to Today',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: PressScale(
            scale: 0.96,
            onTap: () {
              SettingsStore.hapticSelection();
              final ids = plan.exercises.map((e) => e.id).toList();
              ExerciseStore.addAllToday(ids);
              Navigator.of(context).pop();
              startWorkoutSession(parent, onlyIds: ids);
            },
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.accent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Start now',
                style: TextStyle(
                  color: p.onAccent,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
