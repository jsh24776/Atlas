import 'package:atlas/screens/onboarding_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Widget tests for the onboarding flow. Run with: flutter test
///
/// Flutter fails any test that triggers a layout overflow, so walking every
/// screen at several phone sizes, in light and dark, with large text and with
/// reduced motion also checks "no overflowing content".

const List<String> _headlines = [
  'Meet Atlas.',
  'Built to make gym management simpler.',
  'Everything your gym needs, organized in one place.',
  'Created with a vision.',
  "Let's get to know you.",
  'Where did you discover Atlas?',
  'Your gym journey starts here.',
];

Future<void> _pumpScreen(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  Brightness brightness = Brightness.dark,
  double textScale = 1.0,
  bool disableAnimations = false,
  ValueChanged<OnboardingResult>? onFinished,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(brightness: brightness, useMaterial3: true),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: disableAnimations,
        ),
        child: child!,
      ),
      home: OnboardingScreen(onFinished: onFinished ?? (_) {}),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Moves from the welcome screen to the last screen using the main button.
Future<void> _goToLastScreen(WidgetTester tester) async {
  await _tapText(tester, 'Get Started');
  for (var i = 0; i < 5; i++) {
    await _tapText(tester, 'Continue');
  }
}

void main() {
  const sizes = <String, Size>{
    'small phone 320x568': Size(320, 568),
    'standard phone 390x844': Size(390, 844),
    'large phone 430x932': Size(430, 932),
  };

  for (final sizeEntry in sizes.entries) {
    for (final brightness in Brightness.values) {
      testWidgets(
        'shows all 7 screens without layout errors '
        '(${sizeEntry.key}, ${brightness.name})',
        (tester) async {
          await _pumpScreen(
            tester,
            size: sizeEntry.value,
            brightness: brightness,
          );

          expect(find.text(_headlines[0]), findsOneWidget);
          await _tapText(tester, 'Get Started');
          expect(find.text(_headlines[1]), findsOneWidget);

          for (var i = 2; i < _headlines.length; i++) {
            await _tapText(tester, 'Continue');
            expect(find.text(_headlines[i]), findsOneWidget);
          }

          expect(find.text('7 DAYS FREE'), findsOneWidget);
          expect(find.text('Create Your Gym Account'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('large text (200%) on a small phone does not overflow',
      (tester) async {
    await _pumpScreen(tester, size: const Size(320, 568), textScale: 2.0);
    await _goToLastScreen(tester);
    expect(find.text('Create Your Gym Account'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion still walks every screen', (tester) async {
    await _pumpScreen(tester, disableAnimations: true);
    await _goToLastScreen(tester);
    expect(find.text(_headlines.last), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Back returns to the previous screen', (tester) async {
    await _pumpScreen(tester);
    await _tapText(tester, 'Get Started');
    await _tapText(tester, 'Continue');
    expect(find.text(_headlines[2]), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();
    expect(find.text(_headlines[1]), findsOneWidget);
  });

  testWidgets('Skip Introduction finishes as skipped and goes to login',
      (tester) async {
    OnboardingResult? result;
    await _pumpScreen(tester, onFinished: (r) => result = r);

    await tester.tap(find.text('Skip Introduction'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.skipped, isTrue);
    expect(result!.destination, OnboardingDestination.login);
    expect(result!.reason, isNull);
    expect(result!.source, isNull);
  });

  testWidgets('both survey questions are optional and never block progress',
      (tester) async {
    OnboardingResult? result;
    await _pumpScreen(tester, onFinished: (r) => result = r);

    await _goToLastScreen(tester);
    await _tapText(tester, 'Create Your Gym Account');

    expect(result, isNotNull);
    expect(result!.skipped, isFalse);
    expect(result!.destination, OnboardingDestination.register);
    expect(result!.reason, isNull);
    expect(result!.source, isNull);
  });

  testWidgets('survey answers and the "Other" text are returned',
      (tester) async {
    OnboardingResult? result;
    await _pumpScreen(tester, onFinished: (r) => result = r);

    await _tapText(tester, 'Get Started');
    await _tapText(tester, 'Continue'); // screen 3
    await _tapText(tester, 'Continue'); // screen 4
    await _tapText(tester, 'Continue'); // screen 5

    await _tapText(tester, 'I own or manage a gym.');
    await _tapText(tester, 'Continue'); // screen 6

    await _tapText(tester, 'Other');
    await tester.enterText(find.byType(TextField), 'A friend at my gym');
    await tester.pumpAndSettle();
    await _tapText(tester, 'Continue'); // screen 7

    await _tapText(tester, 'Already Have an Account? Log In');

    expect(result, isNotNull);
    expect(result!.destination, OnboardingDestination.login);
    expect(result!.reason, 'I own or manage a gym.');
    expect(result!.source, 'Other');
    expect(result!.sourceOther, 'A friend at my gym');
  });

  testWidgets('tapping a selected option again clears it', (tester) async {
    OnboardingResult? result;
    await _pumpScreen(tester, onFinished: (r) => result = r);

    await _tapText(tester, 'Get Started');
    await _tapText(tester, 'Continue');
    await _tapText(tester, 'Continue');
    await _tapText(tester, 'Continue');

    await _tapText(tester, 'Other'); // reason page: select
    await _tapText(tester, 'Other'); // reason page: clear
    await _tapText(tester, 'Continue');
    await _tapText(tester, 'Continue');
    await _tapText(tester, 'Create Your Gym Account');

    expect(result, isNotNull);
    expect(result!.reason, isNull);
  });

  testWidgets('double-tapping the final button finishes only once',
      (tester) async {
    var calls = 0;
    await _pumpScreen(tester, onFinished: (_) => calls++);

    await _goToLastScreen(tester);
    final button = find.text('Create Your Gym Account');
    await tester.tap(button);
    await tester.tap(button, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(calls, 1);
  });
}
