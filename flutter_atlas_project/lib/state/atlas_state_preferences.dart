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
  void toggleTheme(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
  }

  void toggleUnits() {
    isKg = !isKg;
    notifyListeners();
  }
}
