import 'package:atlas/data/onboarding_storage.dart';
import 'package:atlas/screens/onboarding_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('a fresh install has not completed onboarding', () async {
    final storage = OnboardingStorage();
    expect(await storage.isCompleted(), isFalse);
  });

  test('saving a result marks onboarding completed and keeps the answers',
      () async {
    final storage = OnboardingStorage();
    await storage.saveResult(
      const OnboardingResult(
        skipped: false,
        destination: OnboardingDestination.register,
        reason: 'I own or manage a gym.',
        source: 'Other',
        sourceOther: 'A friend at the gym',
      ),
    );

    expect(await storage.isCompleted(), isTrue);
    final data = await storage.readResponses();
    expect(data['skipped'], isFalse);
    expect(data['destination'], 'register');
    expect(data['reason'], 'I own or manage a gym.');
    expect(data['source'], 'Other');
    expect(data['sourceOther'], 'A friend at the gym');
    expect(data['completedAt'], isNotNull);
  });

  test('skipping is recorded and leaves the survey answers empty', () async {
    final storage = OnboardingStorage();
    await storage.saveResult(
      const OnboardingResult(
        skipped: true,
        destination: OnboardingDestination.login,
      ),
    );

    expect(await storage.isCompleted(), isTrue);
    final data = await storage.readResponses();
    expect(data['skipped'], isTrue);
    expect(data['reason'], isNull);
    expect(data['source'], isNull);
  });

  test('existing users are marked completed without survey data', () async {
    final storage = OnboardingStorage();
    await storage.markCompletedForExistingUser();

    expect(await storage.isCompleted(), isTrue);
    final data = await storage.readResponses();
    expect(data['existingUser'], isTrue);
    expect(data['reason'], isNull);
  });
}
