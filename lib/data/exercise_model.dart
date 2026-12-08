// Free Exercise DB (public domain): images ka base path
const String kExerciseImageBase =
    'https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/';

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

// Dataset ke muscle names ko app ke groups mein badalna
String muscleGroup(String m) {
  switch (m) {
    case 'chest':
      return 'Chest';
    case 'abdominals':
      return 'Core';
    case 'lats':
    case 'middle back':
    case 'lower back':
    case 'traps':
      return 'Back';
    case 'biceps':
    case 'triceps':
    case 'forearms':
      return 'Arms';
    case 'shoulders':
      return 'Shoulders';
    case 'quadriceps':
    case 'hamstrings':
    case 'glutes':
    case 'calves':
    case 'adductors':
    case 'abductors':
      return 'Legs';
    default:
      return 'Other';
  }
}

class Exercise {
  final String name;
  final String level;
  final String? equipment;
  final String? force;
  final String? mechanic;
  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;
  final List<String> instructions;
  final List<String> imageUrls;

  const Exercise({
    required this.name,
    required this.level,
    required this.equipment,
    required this.force,
    required this.mechanic,
    required this.primaryMuscles,
    required this.secondaryMuscles,
    required this.instructions,
    required this.imageUrls,
  });

  factory Exercise.fromJson(Map<String, dynamic> j) {
    List<String> list(String key) {
      final v = j[key];
      if (v is List) return v.map((e) => e.toString()).toList();
      return const [];
    }

    final images = list('images');

    return Exercise(
      name: (j['name'] as String?) ?? 'Unnamed exercise',
      level: (j['level'] as String?) ?? 'beginner',
      equipment: j['equipment'] as String?,
      force: j['force'] as String?,
      mechanic: j['mechanic'] as String?,
      primaryMuscles: list('primaryMuscles'),
      secondaryMuscles: list('secondaryMuscles'),
      instructions: list('instructions'),
      imageUrls: images
          .map((p) => Uri.encodeFull('$kExerciseImageBase$p'))
          .toList(),
    );
  }

  // Name hi unique id hai (favorites aur plan ke liye)
  String get id => name;

  String get group =>
      primaryMuscles.isEmpty ? 'Other' : muscleGroup(primaryMuscles.first);

  bool get bodyOnly => equipment == 'body only';

  String get levelLabel => _cap(level);

  String get equipmentLabel =>
      equipment == null ? 'Not listed' : _cap(equipment!);

  String get muscleLabel => primaryMuscles.isEmpty
      ? 'Full body'
      : primaryMuscles.map(_cap).join(', ');
}
