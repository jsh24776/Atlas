import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/atlas_models.dart';

class TrainingData {
  final List<WorkoutTemplate> workouts;
  final List<CoachingSession> sessions;

  const TrainingData({required this.workouts, required this.sessions});
}

class TrainingRepository {
  static const _storageKey = 'atlas_training_data_v1';

  Future<TrainingData?> load() async {
    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.getString(_storageKey);
    if (stored == null) return null;

    final decoded = jsonDecode(stored) as Map<String, dynamic>;
    return TrainingData(
      workouts: (decoded['workouts'] as List<dynamic>)
          .map((item) => WorkoutTemplate.fromJson(item as Map<String, dynamic>))
          .toList(),
      sessions: (decoded['sessions'] as List<dynamic>)
          .map((item) => CoachingSession.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<void> save(TrainingData data) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _storageKey,
      jsonEncode({
        'workouts': data.workouts.map((workout) => workout.toJson()).toList(),
        'sessions': data.sessions.map((session) => session.toJson()).toList(),
      }),
    );
    if (!saved) {
      throw StateError('Could not save workouts and schedule on this device.');
    }
  }
}
