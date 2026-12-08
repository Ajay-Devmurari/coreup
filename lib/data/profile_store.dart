import 'package:flutter/foundation.dart';

enum FitnessGoal { strength, fitness, weightLoss }

extension FitnessGoalLabel on FitnessGoal {
  String get label {
    switch (this) {
      case FitnessGoal.strength:
        return 'Strength';
      case FitnessGoal.fitness:
        return 'Fitness';
      case FitnessGoal.weightLoss:
        return 'Weight loss';
    }
  }
}

@immutable
class UserProfile {
  final String name;
  final String motto;
  final FitnessGoal goal;
  final int weeklyTarget;

  const UserProfile({
    required this.name,
    required this.motto,
    required this.goal,
    required this.weeklyTarget,
  });

  UserProfile copyWith({
    String? name,
    String? motto,
    FitnessGoal? goal,
    int? weeklyTarget,
  }) {
    return UserProfile(
      name: name ?? this.name,
      motto: motto ?? this.motto,
      goal: goal ?? this.goal,
      weeklyTarget: weeklyTarget ?? this.weeklyTarget,
    );
  }
}

// Abhi memory mein. Database aane par yahan save hoga.
class ProfileStore {
  ProfileStore._();

  static final ValueNotifier<UserProfile> profile =
  ValueNotifier<UserProfile>(
    const UserProfile(
      name: 'Athlete',
      motto: 'Small steps, every day.',
      goal: FitnessGoal.fitness,
      weeklyTarget: 3,
    ),
  );
}