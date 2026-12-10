import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/exercise_frames.dart';
import '../../core/widgets/press_scale.dart';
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
                GestureDetector(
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
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: p.surfaceHigh,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        plan.equipmentTag,
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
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
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const BouncingScrollPhysics(),
                    itemCount: plan.exercises.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final ex = plan.exercises[i];
                      final planned = PlannedExercise.from(ex);
                      final thumb =
                          ex.imageUrls.isEmpty ? null : ex.imageUrls.first;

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
                                  child: ExerciseImage(
                                    url: thumb,
                                    cacheWidth: 160,
                                  ),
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
                                      style: TextStyle(
                                        color: p.textMuted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: p.textMuted,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: PressScale(
                        scale: 0.96,
                        onTap: () {
                          SettingsStore.hapticSelection();
                          final ids =
                              plan.exercises.map((e) => e.id).toList();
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
                          final ids =
                              plan.exercises.map((e) => e.id).toList();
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
