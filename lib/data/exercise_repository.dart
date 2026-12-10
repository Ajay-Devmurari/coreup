import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'exercise_model.dart';

List<Exercise> _decodeExercises(String body) {
  final raw = (jsonDecode(body) as List).cast<Map<String, dynamic>>();
  return raw.map(Exercise.fromJson).toList();
}

class ExerciseRepository {
  ExerciseRepository._();

  static const String _url =
      'https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/dist/exercises.json';

  static List<Exercise>? _cache;
  static Future<List<Exercise>>? _pending;
  static String? _offlineJson;
  static void Function(String rawJson)? onJsonFetched;

  // Listeners (jaise HomeScreen) jab exercises load ho jayein tab rebuild kar sakein
  static final ValueNotifier<List<Exercise>?> listNotifier =
      ValueNotifier<List<Exercise>?>(null);

  static void seedOfflineJson(String rawJson) {
    _offlineJson = rawJson;
  }

  // Ek baar load hone ke baad memory mein rehta hai
  static Future<List<Exercise>> load() {
    if (_cache != null) return Future.value(_cache);
    return _pending ??= _fetch();
  }

  // Background mein pehle se load shuru karne ke liye (silent fail)
  static void preload() {
    if (_cache != null || _pending != null) return;
    load().catchError((_) => const <Exercise>[]);
  }

  // Jo exercises pehle se load ho chuki hain (sync access ke liye)
  static List<Exercise>? get cached => _cache;

  static Future<List<Exercise>> _fetch() async {
    try {
      final offline = _offlineJson;
      if (offline != null && offline.isNotEmpty) {
        final decoded = await compute(_decodeExercises, offline);
        _cache = decoded;
        listNotifier.value = decoded;
        return decoded;
      }

      final res = await http
          .get(Uri.parse(_url))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode}');
      }
      final decoded = await compute(_decodeExercises, res.body);
      _cache = decoded;
      _offlineJson = res.body;
      onJsonFetched?.call(res.body);
      listNotifier.value = decoded;
      return decoded;
    } catch (e) {
      // Offline cache corrupt ho to network try karne ke liye clear karo
      _offlineJson = null;
      _pending = null;
      rethrow;
    }
  }
}
