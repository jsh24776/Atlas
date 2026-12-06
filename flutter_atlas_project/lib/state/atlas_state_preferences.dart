part of 'atlas_state.dart';

mixin _AtlasStatePreferences on _AtlasStateCore {
  void dismissTrialWelcome() {
    if (trialWelcomeGymId == null) return;
    trialWelcomeGymId = null;
    notifyListeners();
  }

  void setCoachId(String coachId) {
    currentCoachId = coachId;
    notifyListeners();
  }

  // --- Preferences ---
  Future<void> toggleTheme(ThemeMode mode) async {
    await _persistAppearancePreferences(themeMode: mode, isKg: isKg);
    themeMode = mode;
    notifyListeners();
  }

  Future<void> toggleUnits() async {
    final updatedIsKg = !isKg;
    await _persistAppearancePreferences(
      themeMode: themeMode,
      isKg: updatedIsKg,
    );
    isKg = updatedIsKg;
    notifyListeners();
  }
}
