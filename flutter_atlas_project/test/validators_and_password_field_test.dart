import 'package:atlas/utils/firebase_error_mapper.dart';
import 'package:atlas/utils/validators.dart';
import 'package:atlas/widgets/password_field.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AtlasValidators', () {
    test('validates full names and gives specific number error', () {
      expect(AtlasValidators.fullName(' Ana O’Neil '), isNull);
      expect(AtlasValidators.fullName('Renée O-Neil.'), isNull);
      expect(AtlasValidators.fullName('Ana@Neil'),
          'Full name contains invalid characters');
      expect(AtlasValidators.fullName('Ana 2'),
          'Full name must not contain numbers');
    });

    test('validates phone and normalizes email', () {
      expect(AtlasValidators.phone('1234567890'),
          'Phone number must be exactly 11 digits');
      expect(AtlasValidators.phone('1234567890a'),
          'Phone number must contain only numbers');
      expect(AtlasValidators.phone('09123456789'), isNull);
      expect(AtlasValidators.normalizeEmail('  USER@EXAMPLE.COM '),
          'user@example.com');
    });

    test('validates passwords and confirmation', () {
      expect(AtlasValidators.password('short'),
          'Password must be at least 8 characters');
      expect(AtlasValidators.confirmPassword('different', 'original'),
          'Passwords do not match');
    });
  });

  test('maps duplicate email auth error to visible friendly message', () {
    expect(
      FirebaseErrorMapper.map(
        FirebaseAuthException(code: 'email-already-in-use'),
      ),
      'This email is already taken',
    );
    expect(
      FirebaseErrorMapper.map(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      ),
      "You don't have permission to do this",
    );
    expect(
      FirebaseErrorMapper.map(
        FirebaseException(plugin: 'cloud_firestore', code: 'failed-precondition'),
      ),
      'Something went wrong. Please try again. (failed-precondition)',
    );
  });

  testWidgets('password visibility toggles independently', (tester) async {
    final controller = TextEditingController(text: 'secret123');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AtlasPasswordField(
          controller: controller,
          labelText: 'Password',
        ),
      ),
    ));
    expect(tester.widget<TextField>(find.byType(TextField)).obscureText, isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField)).obscureText, isFalse);
    controller.dispose();
  });
}
