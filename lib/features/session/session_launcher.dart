import 'package:flutter/material.dart';

import '../../data/exercise_model.dart';
import '../../data/exercise_repository.dart';
import '../../data/exercise_store.dart';
import '../../data/session_models.dart';
import 'workout_session_screen.dart';

bool _launching = false;

// onlyIds diye ho to sirf wahi exercises (usi order mein), warna aaj ka plan.
// Plan khali ho to koi session nahi khulta.
Future<void> startWorkoutSession(
    BuildContext context, {
      List<String>? onlyIds,
    }) async {
  if (_launching) return;

  final ids = onlyIds ?? ExerciseStore.todayPlan.value.toList();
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

    final picked = <Exercise>[];
    for (final id in ids) {
      final ex = byId[id];
      if (ex != null) picked.add(ex);
    }
    if (picked.isEmpty || !context.mounted) return;

    final plan = picked.map((e) => PlannedExercise.from(e)).toList();

    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, __, ___) => WorkoutSessionScreen(plan: plan),
        transitionsBuilder: (_, anim, __, child) {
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