# ATLAS — Premium Fitness Coaching Flutter App

Apple-style, high-contrast monochrome fitness coaching command center for strength coaches and personal trainers.

Atlas uses Firebase Authentication and Cloud Firestore. Firestore local
persistence supports cached data, but cloud-backed features require a network
connection; the app is not 100% offline.

## Project Structure
- `lib/models/atlas_models.dart`: Client, CoachingSession, Exercise, WeightLog models.
- `lib/state/atlas_state.dart` and its feature files: ChangeNotifier state backed by Firebase repositories.
- `lib/theme/app_theme.dart`: Apple design system, strict monochrome palette (#000000, #1C1C1E, #2C2C2E, #FFFFFF, #F2F2F7, #E5E5EA), soft green (#30D158), continuous squircle borders, and type scale.
- `lib/widgets/`: ApplePillButton (scale 0.97 + haptics), InsetGroupedList (iOS Settings style), AppleFrostedBottomBar (BackdropFilter blur), AppleSegmentedControl, and AppleBottomSheet.
- `lib/screens/`:
  - `today_screen.dart`: Week strip (M T W T F S S), progress bar, "Up next" hero card, Start session buttons on every client row with live timers, and "All done for today" celebration state.
  - `schedule_screen.dart`: Timeline with Add session bottom sheet.
  - `live_workout_screen.dart`: Immersive live set execution with automatic 2:00 circular rest countdown (+30s / -30s, haptics, skip rest).
  - `congratulations_screen.dart`: Post-workout summary with animated check, monochrome confetti, and "Next client" button.
  - `clients_screen.dart` & `client_detail_screen.dart`: Client dossier, segmented Workout | Progress (CustomPainter weight chart) | History.
  - `workouts_screen.dart`: Verified workout templates.
  - `profile_screen.dart`: Coach dossier, Light/Dark appearance switch, and units.

## How to Run on Windows (C:\dev\atlas)
1. Extract this zip file into `C:\dev\atlas`.
2. Open terminal in `C:\dev\atlas`.
3. Run:
   ```bash
   flutter pub get
   flutter run
   ```
