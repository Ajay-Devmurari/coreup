import 'package:flutter/foundation.dart';

@immutable
class BodyEntry {
  final DateTime date;
  final double weightKg;
  final double? waistCm;
  final double? armCm;

  const BodyEntry({
    required this.date,
    required this.weightKg,
    this.waistCm,
    this.armCm,
  });

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'weightKg': weightKg,
    if (waistCm != null) 'waistCm': waistCm,
    if (armCm != null) 'armCm': armCm,
  };

  factory BodyEntry.fromJson(Map<String, dynamic> j) => BodyEntry(
    date: DateTime.tryParse((j['date'] as String?) ?? '') ?? DateTime.now(),
    weightKg: (j['weightKg'] as num?)?.toDouble() ?? 0,
    waistCm: (j['waistCm'] as num?)?.toDouble(),
    armCm: (j['armCm'] as num?)?.toDouble(),
  );
}

class BodyStore {
  BodyStore._();

  static final ValueNotifier<List<BodyEntry>> entries =
      ValueNotifier<List<BodyEntry>>(const []);

  static VoidCallback? onPersistNeeded;

  static void restore(List<BodyEntry> saved) {
    final sorted = List<BodyEntry>.of(saved)
      ..sort((a, b) => a.date.compareTo(b.date));
    entries.value = List<BodyEntry>.unmodifiable(sorted);
  }

  static void add(BodyEntry entry) {
    final next = List<BodyEntry>.of(entries.value)..add(entry);
    next.sort((a, b) => a.date.compareTo(b.date));
    entries.value = List<BodyEntry>.unmodifiable(next);
    onPersistNeeded?.call();
  }

  static void clear() {
    entries.value = const [];
    onPersistNeeded?.call();
  }
}
