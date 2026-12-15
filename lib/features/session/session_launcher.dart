import 'package:flutter/material.dart';

import '../../data/exercise_repository.dart';
import '../../data/exercise_store.dart';
import '../../data/progression_engine.dart';
import '../../data/routine_store.dart';
import '../../data/session_models.dart';
import 'workout_session_screen.dart';

bool _launching = false;

// customItems diye ho to custom sets/reps ke saath, warna onlyIds ya aaj ka plan.
// Plan khali ho to koi session nahi khulta.
Future<void> startWorkoutSession(
  BuildContext context, {
  List<String>? onlyIds,
  List<RoutineItem>? customItems,
  String? routineId,
  VoidCallback? onCompleted,
}) async {
  if (_launching) return;

  final ids = customItems != null
      ? customItems.map((it) => it.exerciseId).toList()
      : (onlyIds ?? ExerciseStore.todayPlan.value.toList());
  if (ids.isEmpty) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('Pehle Workout tab se exercises add karo')),
    );
    return;
  }

  _launching = true;
  try {
    final all = await ExerciseRepository.load();
    final byId = {for (final e in all) e.id: e};

    final plan = <PlannedExercise>[];
    if (customItems != null) {
      for (final item in customItems) {
        final ex = byId[item.exerciseId];
        if (ex != null) {
          plan.add(
            ProgressionEngine.build(
              ex,
              sets: item.sets,
              targetReps: item.targetReps,
            ),
          );
        }
      }
    } else {
      for (final id in ids) {
        final ex = byId[id];
        if (ex != null) plan.add(ProgressionEngine.build(ex));
      }
    }
    if (plan.isEmpty || !context.mounted) return;

    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) => WorkoutSessionScreen(
          plan: plan,
          routineId: routineId,
          onCompleted: onCompleted,
        ),
        transitionsBuilder: (_, anim, _, child) {
          final curved = CurvedAnimation(
            parent: anim,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.06),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  } finally {
    _launching = false;
  }
}