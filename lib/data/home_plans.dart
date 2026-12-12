import 'dart:math' as math;

import 'exercise_model.dart';

enum QuickFocus {
  fullBody('Full Body', ['Chest', 'Legs', 'Core', 'Back', 'Shoulders', 'Arms']),
  upper('Upper', ['Chest', 'Back', 'Shoulders', 'Arms']),
  legs('Legs', ['Legs']),
  core('Core', ['Core']);

  final String label;
  final List<String> groups;
  const QuickFocus(this.label, this.groups);
}

class HomePlan {
  final String id;
  final String title;
  final String subtitle;
  final String equipmentTag;
  final int approxMinutes;
  final List<Exercise> exercises;

  const HomePlan({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.equipmentTag,
    required this.approxMinutes,
    required this.exercises,
  });
}

class _Slot {
  final String? group;
  final List<String> keywords;

  const _Slot({this.group, this.keywords = const []});
}

class _PlanSpec {
  final String id;
  final String title;
  final String subtitle;
  final String equipmentTag;
  final int approxMinutes;
  final bool bodyOnly;
  final List<_Slot> slots;

  const _PlanSpec({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.equipmentTag,
    required this.approxMinutes,
    required this.bodyOnly,
    required this.slots,
  });
}

class HomePlans {
  HomePlans._();

  static const List<_PlanSpec> _specs = [
    _PlanSpec(
      id: 'full_body_start',
      title: 'Full Body Start',
      subtitle: 'Balanced beginner routine',
      equipmentTag: 'No equipment',
      approxMinutes: 15,
      bodyOnly: true,
      slots: [
        _Slot(group: 'Chest', keywords: ['pushup', 'push-up', 'push up']),
        _Slot(group: 'Legs', keywords: ['squat', 'lunge']),
        _Slot(group: 'Core', keywords: ['plank', 'crunch', 'sit-up']),
        _Slot(group: 'Back', keywords: ['superman', 'bridge', 'extension']),
      ],
    ),
    _PlanSpec(
      id: 'core_posture',
      title: 'Core & Posture',
      subtitle: 'Abs and lower back strength',
      equipmentTag: 'No equipment',
      approxMinutes: 12,
      bodyOnly: true,
      slots: [
        _Slot(group: 'Core', keywords: ['plank']),
        _Slot(group: 'Core', keywords: ['crunch', 'bicycle']),
        _Slot(group: 'Core', keywords: ['leg raise', 'flutter', 'dead bug']),
        _Slot(group: 'Legs', keywords: ['bridge', 'glute']),
      ],
    ),
    _PlanSpec(
      id: 'lower_body_burn',
      title: 'Lower Body Burn',
      subtitle: 'Legs and glutes at home',
      equipmentTag: 'No equipment',
      approxMinutes: 15,
      bodyOnly: true,
      slots: [
        _Slot(group: 'Legs', keywords: ['squat']),
        _Slot(group: 'Legs', keywords: ['lunge']),
        _Slot(group: 'Legs', keywords: ['bridge', 'glute']),
        _Slot(group: 'Legs', keywords: ['calf', 'wall sit']),
      ],
    ),
    _PlanSpec(
      id: 'upper_body_push',
      title: 'Upper Body Push',
      subtitle: 'Chest, shoulders and arms',
      equipmentTag: 'No equipment',
      approxMinutes: 12,
      bodyOnly: true,
      slots: [
        _Slot(group: 'Chest', keywords: ['pushup', 'push-up', 'push up']),
        _Slot(group: 'Arms', keywords: ['dip', 'tricep']),
        _Slot(group: 'Shoulders', keywords: ['pike', 'shoulder', 'circle']),
        _Slot(group: 'Core', keywords: ['plank']),
      ],
    ),
    _PlanSpec(
      id: 'dumbbell_full_body',
      title: '1-Dumbbell Full Body',
      subtitle: 'Simple full-body strength',
      equipmentTag: '1-2 Dumbbells',
      approxMinutes: 18,
      bodyOnly: false,
      slots: [
        _Slot(group: 'Legs', keywords: ['squat', 'goblet', 'lunge']),
        _Slot(group: 'Chest', keywords: ['press', 'fly']),
        _Slot(group: 'Back', keywords: ['row']),
        _Slot(group: 'Shoulders', keywords: ['shoulder press', 'press']),
      ],
    ),
    _PlanSpec(
      id: 'dumbbell_arms_shoulders',
      title: 'Dumbbell Arms & Shoulders',
      subtitle: 'Upper body toning',
      equipmentTag: '1-2 Dumbbells',
      approxMinutes: 15,
      bodyOnly: false,
      slots: [
        _Slot(group: 'Arms', keywords: ['bicep', 'curl']),
        _Slot(group: 'Arms', keywords: ['tricep', 'extension', 'kickback']),
        _Slot(group: 'Shoulders', keywords: ['lateral', 'raise']),
        _Slot(group: 'Shoulders', keywords: ['press', 'shrug']),
      ],
    ),
  ];

  // Loaded dataset mein se deterministic tarike se matching beginner exercises chunta hai
  static List<HomePlan> build(List<Exercise> all) {
    if (all.isEmpty) return const [];

    final bodyPool = all.where((e) => e.bodyOnly).toList();
    final dbPool = all.where((e) => e.equipment == 'dumbbell').toList();

    final out = <HomePlan>[];
    for (final spec in _specs) {
      final pool = spec.bodyOnly ? bodyPool : dbPool;
      if (pool.isEmpty) continue;

      final picked = <Exercise>[];
      final used = <String>{};

      for (final slot in spec.slots) {
        final match = _pick(pool, slot, used);
        if (match != null) {
          picked.add(match);
          used.add(match.id);
        }
      }

      if (picked.isNotEmpty) {
        out.add(
          HomePlan(
            id: spec.id,
            title: spec.title,
            subtitle: spec.subtitle,
            equipmentTag: spec.equipmentTag,
            approxMinutes: spec.approxMinutes,
            exercises: picked,
          ),
        );
      }
    }
    return out;
  }

  static Exercise? _pick(
    List<Exercise> pool,
    _Slot slot,
    Set<String> used,
  ) {
    final available = pool.where((e) => !used.contains(e.id)).toList();
    if (available.isEmpty) return null;

    // Beginner exercises ko pehle preference do
    final beginners = available
        .where((e) => e.level.toLowerCase() == 'beginner')
        .toList();
    final ordered = [...beginners, ...available.where((e) => e.level.toLowerCase() != 'beginner')];

    bool matchesGroup(Exercise e) => slot.group == null || e.group == slot.group;

    if (slot.keywords.isNotEmpty) {
      for (final kw in slot.keywords) {
        final k = kw.toLowerCase();
        for (final e in ordered) {
          if (matchesGroup(e) && e.name.toLowerCase().contains(k)) return e;
        }
      }
      for (final kw in slot.keywords) {
        final k = kw.toLowerCase();
        for (final e in ordered) {
          if (e.name.toLowerCase().contains(k)) return e;
        }
      }
    }

    for (final e in ordered) {
      if (matchesGroup(e)) return e;
    }

    return ordered.first;
  }

  /// Generates a balanced beginner-friendly quick workout for [focus] & [minutes].
  static HomePlan? generateQuick(
    List<Exercise> all, {
    required QuickFocus focus,
    required int minutes,
    required bool bodyOnly,
    int seed = 0,
  }) {
    if (all.isEmpty) return null;
    final raw = bodyOnly ? all.where((e) => e.bodyOnly).toList() : all;
    final pool = raw.isNotEmpty ? List<Exercise>.from(raw) : List<Exercise>.from(all);

    final count = minutes <= 10 ? 3 : (minutes <= 15 ? 4 : 5);
    final rng = math.Random(seed);

    List<Exercise> orderedForGroup(String? group) {
      final matching = pool
          .where((e) => group == null || e.group == group)
          .toList();
      final beginners = matching
          .where((e) => e.level.toLowerCase() == 'beginner')
          .toList()
        ..shuffle(rng);
      final intermediate = matching
          .where((e) => e.level.toLowerCase() == 'intermediate')
          .toList()
        ..shuffle(rng);
      final other = matching
          .where((e) {
            final lv = e.level.toLowerCase();
            return lv != 'beginner' && lv != 'intermediate';
          })
          .toList()
        ..shuffle(rng);
      return [...beginners, ...intermediate, ...other];
    }

    final picked = <Exercise>[];
    final used = <String>{};

    for (var i = 0; i < count; i++) {
      final targetGroup = focus.groups[i % focus.groups.length];
      final candidates = orderedForGroup(targetGroup);
      Exercise? next;
      for (final ex in candidates) {
        if (!used.contains(ex.id)) {
          next = ex;
          break;
        }
      }
      if (next == null) {
        for (final ex in orderedForGroup(null)) {
          if (!used.contains(ex.id)) {
            next = ex;
            break;
          }
        }
      }
      if (next != null) {
        picked.add(next);
        used.add(next.id);
      }
    }

    if (picked.isEmpty) return null;

    return HomePlan(
      id: 'quick_${focus.name}_$minutes',
      title: '${focus.label} Quick Mix',
      subtitle: 'Auto-built ${minutes}m home session',
      equipmentTag: bodyOnly ? 'No equipment' : 'Home mix',
      approxMinutes: minutes,
      exercises: picked,
    );
  }
}
