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
  final String? avatarBase64;

  const UserProfile({
    required this.name,
    required this.motto,
    required this.goal,
    required this.weeklyTarget,
    this.avatarBase64,
  });

  UserProfile copyWith({
    String? name,
    String? motto,
    FitnessGoal? goal,
    int? weeklyTarget,
    String? avatarBase64,
    bool clearAvatar = false,
  }) {
    return UserProfile(
      name: name ?? this.name,
      motto: motto ?? this.motto,
      goal: goal ?? this.goal,
      weeklyTarget: weeklyTarget ?? this.weeklyTarget,
      avatarBase64: clearAvatar ? null : (avatarBase64 ?? this.avatarBase64),
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'motto': motto,
    'goal': goal.name,
    'weeklyTarget': weeklyTarget,
    if (avatarBase64 != null) 'avatarBase64': avatarBase64,
  };

  factory UserProfile.fromJson(Map<String, dynamic> j) {
    final goalName = j['goal'] as String?;
    final goal = FitnessGoal.values.firstWhere(
      (g) => g.name == goalName,
      orElse: () => FitnessGoal.fitness,
    );
    final target = (j['weeklyTarget'] as num?)?.toInt() ?? 3;
    return UserProfile(
      name: (j['name'] as String?) ?? 'Athlete',
      motto: (j['motto'] as String?) ?? 'Small steps, every day.',
      goal: goal,
      weeklyTarget: target.clamp(1, 7),
      avatarBase64: j['avatarBase64'] as String?,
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