import 'package:atlas/main.dart';
import 'package:atlas/state/atlas_state.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'onboarding_completed': true,
    });
  });

  testWidgets('returning user sees the Firebase sign-in screen',
      (tester) async {
    final state = AtlasState(
      auth: MockFirebaseAuth(),
      firestore: FakeFirebaseFirestore(),
    );
    await tester.pumpWidget(AtlasApp(state: state));
    await tester.pumpAndSettle();

    expect(find.text('SIGN IN'), findsOneWidget);
    expect(find.byKey(const Key('login-email')), findsOneWidget);
    expect(find.byKey(const Key('login-password')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sign-in form rejects malformed email before authentication',
      (tester) async {
    final state = AtlasState(
      auth: MockFirebaseAuth(),
      firestore: FakeFirebaseFirestore(),
    );
    await tester.pumpWidget(AtlasApp(state: state));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('login-email')),
      'not-an-email',
    );
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'some-password',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Please enter a valid email address'), findsOneWidget);
    expect(state.isLoggedIn, isFalse);
    expect(tester.takeException(), isNull);
  });
}
