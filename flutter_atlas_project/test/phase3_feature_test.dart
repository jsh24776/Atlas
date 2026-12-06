import 'dart:io';

import 'package:atlas/data/firestore_atlas_mappers.dart';
import 'package:atlas/data/gym_performance_csv.dart';
import 'package:atlas/models/atlas_models.dart';
import 'package:atlas/screens/clients_screen.dart';
import 'package:atlas/screens/congratulations_screen.dart';
import 'package:atlas/screens/live_workout_screen.dart';
import 'package:atlas/screens/session_summary_screen.dart';
import 'package:atlas/screens/today_screen.dart';
import 'package:atlas/state/atlas_state.dart';
import 'package:atlas/utils/weight_units.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('exercise set results round-trip through Firestore and JSON', () {
    final exercise = Exercise(
      id: 'squat',
      name: 'Squat',
      muscleGroup: 'Legs',
      targetSets: 3,
      completedSets: 2,
      completedSetResults: [
        ExerciseSetResult(reps: 8, weightKg: 50),
        ExerciseSetResult(reps: 6, weightKg: 55),
      ],
      hasRecordedSetResults: true,
    );

    final firestoreCopy = exerciseFromDocument(exerciseToDocument(exercise));
    final jsonCopy = Exercise.fromJson(exercise.toJson());

    expect(firestoreCopy.hasRecordedSetResults, isTrue);
    expect(firestoreCopy.completedSetResults, hasLength(2));
    expect(firestoreCopy.completedSetResults.last.reps, 6);
    expect(firestoreCopy.completedSetResults.last.weightKg, 55);
    expect(jsonCopy.completedSetResults.first.reps, 8);
    expect(
      exerciseFromDocument(
        exerciseToDocument(
          Exercise(id: 'old', name: 'Old', muscleGroup: 'Full Body'),
        ),
      ).hasRecordedSetResults,
      isFalse,
    );
  });

  test('set results reject negative reps and invalid weights', () {
    expect(
      () => ExerciseSetResult(reps: -1, weightKg: 10),
      throwsArgumentError,
    );
    expect(
      () => ExerciseSetResult(reps: 1, weightKg: -0.1),
      throwsArgumentError,
    );
    expect(
      () => ExerciseSetResult(reps: 1, weightKg: double.infinity),
      throwsArgumentError,
    );
  });

  test('pound form values preserve the original stored kilograms unchanged',
      () {
    const storedKg = 81.25;
    final initialText = WeightUnits.formatInput(storedKg, isKg: false);

    expect(
      WeightUnits.parseInputToKilograms(
        initialText,
        isKg: false,
        unchangedOriginalKilograms: storedKg,
        initialInput: initialText,
      ),
      storedKg,
    );
    expect(
      WeightUnits.parseInputToKilograms('220.4623', isKg: false),
      closeTo(100, 0.0001),
    );
    expect(
      () => WeightUnits.parseInputToKilograms('-2', isKg: false),
      throwsFormatException,
    );
  });

  test('theme and unit preferences survive logout and state recreation',
      () async {
    final state = _state(FakeFirebaseFirestore());
    await state.initialize();
    await state.toggleTheme(ThemeMode.dark);
    await state.toggleUnits();
    await state.logout();
    state.dispose();

    final restartedState = _state(FakeFirebaseFirestore());
    await restartedState.initialize();

    expect(restartedState.themeMode, ThemeMode.dark);
    expect(restartedState.isKg, isFalse);
    restartedState.dispose();
  });

  test('CSV export escapes names, formats pesos, and writes a real file',
      () async {
    final state = _state(FakeFirebaseFirestore());
    state.coaches.add(
      _coach(name: '=SUM(1,2), "Jordan"\nCoach'),
    );
    state.payments.add(
      PaymentRecord(
        id: 'payment-1',
        clientId: 'client-1',
        clientName: 'Jordan Client',
        packageId: 'package-1',
        packageTitle: 'Ten sessions',
        amount: 1234.5,
        status: PaymentStatus.paid,
        date: DateTime(2026, 1, 2),
      ),
    );
    final directory = await Directory.systemTemp.createTemp('atlas-csv-test-');

    try {
      final file = await GymPerformanceCsvExporter(
        outputDirectory: directory,
      ).export(
        state,
        generatedAt: DateTime(2026, 1, 2, 3, 4),
      );
      final csv = await file.readAsString();

      expect(await file.exists(), isTrue);
      expect(csv, contains('"₱1,234.50"'));
      expect(
        csv,
        contains("\"'=SUM(1,2), \"\"Jordan\"\"\nCoach\""),
      );
      expect(csv,
          contains('"Section","Metric","Name","Status","Value","Details"'));
    } finally {
      await directory.delete(recursive: true);
      state.dispose();
    }
  });

  testWidgets('Today uses current date and real session timing',
      (tester) async {
    final state = _state(FakeFirebaseFirestore());
    final now = DateTime.now();
    state.sessions.add(
      _session(
        clientName: 'Previous Calendar Day',
        date: _sameDayNumberInAnotherMonth(now),
        startTime: '09:00',
      ),
    );
    state.sessions.add(
      _session(
        clientName: 'Today Client',
        date: now,
        startTime:
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      ),
    );

    await tester.pumpWidget(MaterialApp(
      home: TodayScreen(state: state, onOpenClientDetail: (_) {}),
    ));

    final expectedDate =
        MaterialLocalizations.of(tester.element(find.text('Today')))
            .formatFullDate(now)
            .toUpperCase();
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    expect(find.text(expectedDate), findsOneWidget);
    expect(find.text('$greeting, Coach.'), findsOneWidget);
    expect(find.text('Today Client'), findsWidgets);
    expect(find.text('Previous Calendar Day'), findsNothing);
    expect(find.text('Starts in 45m'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            (widget.data?.startsWith('Starts in ') == true ||
                widget.data == 'Starts now' ||
                widget.data == 'Started just now' ||
                widget.data?.startsWith('Started ') == true),
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
  });

  testWidgets('Training today excludes past and cancelled sessions',
      (tester) async {
    final state = _state(FakeFirebaseFirestore())..currentCoachId = 'coach-1';
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    state.clients.addAll([
      _client(id: 'today-client', name: 'Today Athlete'),
      _client(id: 'past-client', name: 'Past Athlete'),
      _client(id: 'cancelled-client', name: 'Cancelled Athlete'),
    ]);
    state.sessions.addAll([
      _session(clientId: 'today-client', date: today),
      _session(clientId: 'past-client', date: yesterday),
      _session(
        clientId: 'cancelled-client',
        date: today,
        status: SessionStatus.cancelled,
      ),
    ]);

    await tester.pumpWidget(MaterialApp(
      home: ClientsScreen(state: state),
    ));
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();

    expect(find.text('Today Athlete'), findsOneWidget);
    expect(find.text('Past Athlete'), findsNothing);
    expect(find.text('Cancelled Athlete'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
  });

  testWidgets('ending early saves only completed sets in the session',
      (tester) async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore)
      ..currentGymId = 'gym-1'
      ..coaches.add(_coach());
    final session = _session(targetSets: 2, targetWeightKg: 40);
    state.sessions.add(session);
    await _writeSession(firestore, session);
    await _writeClient(firestore);

    await tester.pumpWidget(MaterialApp(
      home: LiveWorkoutScreen(
        session: session,
        client: _client(),
        state: state,
      ),
    ));
    await tester.tap(find.byIcon(Icons.remove).first);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.remove).last);
    await tester.tap(find.byIcon(Icons.remove).last);
    await tester.pump();
    await tester.tap(find.text('Complete Set'));
    await tester.pump();

    expect(find.text('Skip Rest & Return'), findsOneWidget);
    await tester.tap(find.text('Skip Rest & Return'));
    await tester.pump();
    await tester.tap(find.text('End'));
    await tester.pump();
    expect(find.text('End workout?'), findsOneWidget);
    await tester.tap(find.text('End Workout'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.byType(CongratulationsScreen), findsOneWidget);
    final storedSchedule =
        await firestore.collection('schedules').doc(session.id).get();
    final storedExercises =
        storedSchedule.data()!['sessionExercises'] as List<dynamic>;
    final storedExercise =
        Map<String, dynamic>.from(storedExercises.single as Map);
    final storedResults =
        storedExercise['completedSetResults'] as List<dynamic>;
    expect(storedSchedule.data()?['status'], 'completed');
    expect(storedResults, hasLength(1));
    expect(Map<String, dynamic>.from(storedResults.single as Map), {
      'reps': 8,
      'weightKg': 37.5,
    });

    await state.completeSessionAndDeduct(
      session.id,
      workoutExercises: session.workoutExercises,
    );
    expect(
      (await firestore.collection('commissions').get()).docs,
      hasLength(1),
    );
    expect(
      (await firestore.collection('clients').doc('client-1').get())
          .data()?['sessionsRemaining'],
      4,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
  });

  testWidgets('failed save keeps actual set values for retry', (tester) async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore)
      ..currentGymId = 'gym-1'
      ..coaches.add(_coach());
    final session = _session(targetSets: 1, targetWeightKg: 10);
    state.sessions.add(session);
    await _writeSession(firestore, session);

    await tester.pumpWidget(MaterialApp(
      home: LiveWorkoutScreen(
        session: session,
        client: _client(),
        state: state,
      ),
    ));
    for (var index = 0; index < 4; index++) {
      await tester.tap(find.byIcon(Icons.remove).first);
      await tester.pump();
    }
    for (var index = 0; index < 2; index++) {
      await tester.tap(find.byIcon(Icons.remove).last);
      await tester.pump();
    }
    await tester.tap(find.text('Complete Set'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Retry Save'), findsOneWidget);
    expect(find.byType(CongratulationsScreen), findsNothing);
    await _writeClient(firestore);
    ScaffoldMessenger.of(tester.element(find.text('Retry Save')))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Retry Save'));
    await tester.tap(find.text('Retry Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    final storedSchedule =
        await firestore.collection('schedules').doc(session.id).get();
    final storedExercises =
        storedSchedule.data()!['sessionExercises'] as List<dynamic>;
    final storedExercise =
        Map<String, dynamic>.from(storedExercises.single as Map);
    final storedResults =
        storedExercise['completedSetResults'] as List<dynamic>;
    expect(find.byType(CongratulationsScreen), findsOneWidget);
    expect(Map<String, dynamic>.from(storedResults.single as Map), {
      'reps': 8,
      'weightKg': 0.0,
    });
    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
  });

  testWidgets('completed workout metrics use recorded results', (tester) async {
    final state = _state(FakeFirebaseFirestore());
    final session = _session(
      workoutExercises: [
        Exercise(
          id: 'bench',
          name: 'Bench Press',
          muscleGroup: 'Chest',
          completedSetResults: [
            ExerciseSetResult(reps: 8, weightKg: 30),
          ],
          hasRecordedSetResults: true,
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp(
      home: CongratulationsScreen(
        session: session,
        client: _client(),
        state: state,
        durationMinutes: 45,
      ),
    ));

    expect(find.text('1'), findsOneWidget);
    expect(find.text('240.0 kg'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
  });

  testWidgets('legacy session summary labels absent results as not recorded',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: SessionSummaryScreen(
        session: _session(),
      ),
    ));

    expect(find.text('Not recorded'), findsOneWidget);
  });
}

AtlasState _state(FakeFirebaseFirestore firestore) => AtlasState(
      auth: MockFirebaseAuth(),
      firestore: firestore,
    );

Coach _coach({String name = 'Taylor Coach'}) => Coach(
      id: 'coach-1',
      name: name,
      email: 'coach@example.com',
      phone: '555-0101',
      specialty: 'Strength',
      joinedDate: DateTime(2026, 1, 1),
    );

Client _client({
  String id = 'client-1',
  String name = 'Jordan Client',
}) =>
    Client(
      id: id,
      name: name,
      age: 28,
      weightKg: 75,
      level: 'Intermediate',
      goal: 'Strength',
      phone: '555-0102',
      email: 'client@example.com',
      currentWorkoutType: WorkoutType.push,
      weightHistory: const [],
      pastWorkouts: const [],
      assignedExercises: [
        Exercise(
          id: 'bench',
          name: 'Bench Press',
          muscleGroup: 'Chest',
          targetSets: 1,
          targetReps: '8',
          targetWeightKg: 10,
        ),
      ],
      coachId: 'coach-1',
    );

CoachingSession _session({
  String id = 'session-1',
  String clientId = 'client-1',
  String clientName = 'Jordan Client',
  DateTime? date,
  String startTime = '12:00',
  int targetSets = 1,
  double targetWeightKg = 10,
  SessionStatus status = SessionStatus.pending,
  List<Exercise>? workoutExercises,
}) =>
    CoachingSession(
      id: id,
      clientId: clientId,
      clientName: clientName,
      coachId: 'coach-1',
      workoutType: WorkoutType.push,
      workoutExercises: workoutExercises ??
          [
            Exercise(
              id: 'bench',
              name: 'Bench Press',
              muscleGroup: 'Chest',
              targetSets: targetSets,
              targetReps: '8',
              targetWeightKg: targetWeightKg,
            ),
          ],
      date: date ?? DateTime.now(),
      startTime: startTime,
      durationMinutes: 45,
      status: status,
    );

DateTime _sameDayNumberInAnotherMonth(DateTime date) {
  for (var offset = -12; offset <= 12; offset++) {
    if (offset == 0) continue;
    final candidate = DateTime(date.year, date.month + offset, date.day);
    if (candidate.day == date.day &&
        (candidate.year != date.year || candidate.month != date.month)) {
      return candidate;
    }
  }
  throw StateError('Could not find a matching day in another month.');
}

Future<void> _writeSession(
  FakeFirebaseFirestore firestore,
  CoachingSession session,
) async {
  await firestore
      .collection('schedules')
      .doc(session.id)
      .set(sessionToDocument(session, 'gym-1').toMap());
}

Future<void> _writeClient(FakeFirebaseFirestore firestore) async {
  await firestore.collection('clients').doc('client-1').set({
    'gymId': 'gym-1',
    'assignedCoachId': 'coach-1',
    'sessionsRemaining': 5,
    'completedSessionsCount': 0,
  });
}
