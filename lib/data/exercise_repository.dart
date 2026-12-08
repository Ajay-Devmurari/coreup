import 'dart:convert';

import 'package:http/http.dart' as http;

import 'exercise_model.dart';

class ExerciseRepository {
  ExerciseRepository._();

  static const String _url =
      'https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/dist/exercises.json';

  static List<Exercise>? _cache;
  static Future<List<Exercise>>? _pending;

  // Ek baar load hone ke baad memory mein rehta hai
  static Future<List<Exercise>> load() {
    if (_cache != null) return Future.value(_cache);
    return _pending ??= _fetch();
  }

  // Jo exercises pehle se load ho chuki hain (sync access ke liye)
  static List<Exercise>? get cached => _cache;

  static Future<List<Exercise>> _fetch() async {
    try {
      final res = await http
          .get(Uri.parse(_url))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode}');
      }
      final raw = (jsonDecode(res.body) as List).cast<Map<String, dynamic>>();
      _cache = raw.map(Exercise.fromJson).toList();
      return _cache!;
    } catch (e) {
      // Fail hone par agli baar dobara try karega
      _pending = null;
      rethrow;
    }
  }
}
