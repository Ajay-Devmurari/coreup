import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/exercise_store.dart';
import 'session_launcher.dart';

Future<void> showTodayPlanSheet(BuildContext parent) {
  return showModalBottomSheet<void>(
    context: parent,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _TodayPlanSheet(parent: parent),
  );
}

class _TodayPlanSheet extends StatelessWidget {
  final BuildContext parent;

  const _TodayPlanSheet({required this.parent});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(28),
      ),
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
                onVerticalDragEnd: (d) {
                  if ((d.primaryVelocity ?? 0) > 150) {
                    Navigator.of(context).pop();
                  }
                },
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
              Text(
                "Today's plan",
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Upar wala pehle start hoga. Drag karke order badlo.',
                style: TextStyle(color: p.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              ValueListenableBuilder<Set<String>>(
                valueListenable: ExerciseStore.todayPlan,
                builder: (context, plan, _) => _list(p, plan),
              ),
              const SizedBox(height: 10),
              ValueListenableBuilder<Set<String>>(
                valueListenable: ExerciseStore.todayPlan,
                builder: (context, plan, _) {
                  final ready = plan.isNotEmpty;
                  return GestureDetector(
                    onTap: () {
                      if (!ready) return;
                      Navigator.of(context).pop();
                      startWorkoutSession(parent);
                    },
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: ready ? 1 : 0.4,
                      child: Container(
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.accent,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          'Start workout',
                          style: TextStyle(
                            color: p.onAccent,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list(AppPalette p, Set<String> plan) {
    if (plan.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Text(
          'No exercises yet. Add some from the list.',
          style: TextStyle(color: p.textMuted, fontSize: 13),
        ),
      );
    }

    final ids = plan.toList();

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 320),
      child: ReorderableListView.builder(
        shrinkWrap: true,
        buildDefaultDragHandles: false,
        physics: const BouncingScrollPhysics(),
        itemCount: ids.length,
        onReorderItem: (o, n) => ExerciseStore.moveToday(o, n, adjusted: true),
        proxyDecorator: (child, index, animation) =>
            Material(color: Colors.transparent, child: child),
        itemBuilder: (context, i) {
          final id = ids[i];
          return Padding(
            key: ValueKey(id),
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 12, 14, 12),
              decoration: BoxDecoration(
                color: p.surfaceHigh,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  ReorderableDragStartListener(
                    index: i,
                    child: Icon(
                      Icons.drag_indicator_rounded,
                      color: p.textMuted,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        color: p.onAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      id,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => ExerciseStore.toggleToday(id),
                    child: Text(
                      'Remove',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}