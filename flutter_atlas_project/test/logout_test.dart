import 'package:atlas/main.dart';
import 'package:atlas/models/atlas_models.dart';
import 'package:atlas/state/atlas_state.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:atlas/widgets/apple_bottom_nav_bar.dart';
import 'package:atlas/screens/profile_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
    });
  });

  test('logout signs out and clears the active gym session', () async {
    final auth = MockFirebaseAuth(signedIn: true);
    final state = AtlasState(
      auth: auth,
      firestore: FakeFirebaseFirestore(),
    )
      ..isLoggedIn = true
      ..currentRole = UserRole.coach
      ..currentGymId = 'gym-1'
      ..currentAccountId = 'coach-1'
      ..currentCoachId = 'coach-1';
    state.sessions.add(
      CoachingSession(
        id: 'session-1',
        clientId: 'client-1',
        clientName: 'Jordan Client',
        coachId: 'coach-1',
        workoutType: WorkoutType.push,
        date: DateTime(2026, 12, 5),
        startTime: '09:00',
        durationMinutes: 45,
      ),
    );

    final firstLogout = state.logout();
    expect(state.isLoggingOut, isTrue);
    await state.logout();
    await firstLogout;

    expect(auth.currentUser, isNull);
    expect(state.isLoggedIn, isFalse);
    expect(state.currentRole, isNull);
    expect(state.currentGymId, isNull);
    expect(state.currentAccountId, isNull);
    expect(state.currentCoachId, isEmpty);
    expect(state.sessions, isEmpty);
    expect(state.isLoggingOut, isFalse);
    state.dispose();
  });

  testWidgets('profile sign out returns the app to the login form',
      (tester) async {
    final state = AtlasState(
      auth: MockFirebaseAuth(),
      firestore: FakeFirebaseFirestore(),
    )
      ..isLoggedIn = true
      ..currentRole = UserRole.coach
      ..currentAccountId = 'coach-1'
      ..currentCoachId = 'coach-1';

    await tester.pumpWidget(AtlasApp(state: state));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: find.byType(AppleFrostedBottomBar),
      matching: find.text('Profile'),
    ));
    await tester.pumpAndSettle();
    expect(
      tester.widget<AppleFrostedBottomBar>(
        find.byType(AppleFrostedBottomBar),
      ).currentIndex,
      4,
    );
    await tester.scrollUntilVisible(
      find.text('Sign Out'),
      400,
      scrollable: find.descendant(
        of: find.byType(ProfileScreen),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.drag(
      find.descendant(
        of: find.byType(ProfileScreen),
        matching: find.byType(Scrollable),
      ),
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();

    expect(state.isLoggedIn, isFalse);
    expect(find.text('SIGN IN'), findsOneWidget);
    expect(find.byKey(const Key('login-email')), findsOneWidget);
  });
}
