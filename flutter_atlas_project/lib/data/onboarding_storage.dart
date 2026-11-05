import 'package:shared_preferences/shared_preferences.dart';

import '../screens/onboarding_screen.dart';

/// Local storage for the first-launch onboarding, built on the
/// `shared_preferences` package already used by Atlas.
///
/// Onboarding completion is deliberately independent from authentication,
/// subscription and trial state: logging out never clears it.
///
/// [readResponses] returns the survey answers in a flat map so they can be
/// sent to a backend later. No backend is called here.
class OnboardingStorage {
  static const String _completedKey = 'onboarding_completed';
  static const String _skippedKey = 'onboarding_skipped';
  static const String _destinationKey = 'onboarding_destination';
  static const String _reasonKey = 'onboarding_reason';
  static const String _sourceKey = 'onboarding_source';
  static const String _sourceOtherKey = 'onboarding_source_other';
  static const String _completedAtKey = 'onboarding_completed_at';
  static const String _existingUserKey = 'onboarding_existing_user';

  /// Whether onboarding has been finished or skipped before.
  Future<bool> isCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_completedKey) ?? false;
  }

  /// Saves the result of onboarding. The "completed" flag is written last,
  /// so an interrupted write can never mark onboarding done without data.
  Future<void> saveResult(OnboardingResult result) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_skippedKey, result.skipped);
    await prefs.setString(_destinationKey, result.destination.name);
    await _setOrRemove(prefs, _reasonKey, result.reason);
    await _setOrRemove(prefs, _sourceKey, result.source);
    await _setOrRemove(prefs, _sourceOtherKey, result.sourceOther);
    await prefs.setString(_completedAtKey, DateTime.now().toIso8601String());
    await prefs.setBool(_completedKey, true);
  }

  /// For people who were already using Atlas before onboarding existed:
  /// marks it completed without saving any survey answers.
  Future<void> markCompletedForExistingUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_existingUserKey, true);
    await prefs.setBool(_completedKey, true);
  }

  /// Everything stored, in a flat map ready for a future backend.
  Future<Map<String, Object?>> readResponses() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'completed': prefs.getBool(_completedKey) ?? false,
      'skipped': prefs.getBool(_skippedKey) ?? false,
      'existingUser': prefs.getBool(_existingUserKey) ?? false,
      'destination': prefs.getString(_destinationKey),
      'reason': prefs.getString(_reasonKey),
      'source': prefs.getString(_sourceKey),
      'sourceOther': prefs.getString(_sourceOtherKey),
      'completedAt': prefs.getString(_completedAtKey),
    };
  }

  Future<void> _setOrRemove(
    SharedPreferences prefs,
    String key,
    String? value,
  ) async {
    if (value == null) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, value);
    }
  }
}
