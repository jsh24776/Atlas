import 'package:atlas/data/firestore_atlas_mappers.dart';
import 'package:atlas/models/atlas_models.dart';
import 'package:atlas/screens/client_detail_screen.dart';
import 'package:atlas/screens/clients_screen.dart';
import 'package:atlas/screens/congratulations_screen.dart';
import 'package:atlas/screens/live_workout_screen.dart';
import 'package:atlas/screens/schedule_screen.dart';
import 'package:atlas/screens/session_summary_screen.dart';
import 'package:atlas/screens/today_screen.dart';
import 'package:atlas/state/atlas_state.dart';
import 'package:atlas/utils/schedule_ux.dart';
import 'package:atlas/widgets/bulk_schedule_editor.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('missing session completion throws a clear error', () async {
    final state = _state(FakeFirebaseFirestore());
    state.currentGymId = 'gym-1';

    await expectLater(
      state.completeSessionAndDeduct('missing-session'),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('session not found'),
        ),
      ),
    );
    state.dispose();
  });

  test('bulk conflicts identify the blocking date, client, and status',
      () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore)
      ..currentGymId = 'gym-1'
      ..currentRole = UserRole.coach
      ..currentCoachId = 'coach-1'
      ..isLoggedIn = true;
    final client = _client();
    state.clients.add(client);
    await firestore.collection('clients').doc(client.id).set({
      'gymId': 'gym-1',
      'status': 'active',
      'assignedCoachId': 'coach-1',
      'sessionsRemaining': 6,
    });

    final date = DateTime(2026, 12, 7, 10);
    final existing = _session(
      id: 'existing',
      date: date,
      startTime: '10:00',
    );
    await firestore.collection('schedules').doc(existing.id).set(
          sessionToDocument(existing, 'gym-1').toMap(),
        );

    final requested = _session(
      id: 'requested',
      date: date,
      startTime: '10:00',
    );
    await expectLater(
      state.addBulkSessions([requested]),
      throwsA(
        isA<StateError>()
            .having((error) => error.message, 'message', contains('Dec 7'))
            .having(
                (error) => error.message, 'message', contains('Jordan Client'))
            .having((error) => error.message, 'message', contains('pending')),
      ),
    );
    state.dispose();
  });

  test('bulk schedule ignores a no-show in the same time slot', () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore)
      ..currentGymId = 'gym-1'
      ..currentRole = UserRole.coach
      ..currentCoachId = 'coach-1'
      ..isLoggedIn = true;
    final client = _client();
    state.clients.add(client);
    await firestore.collection('clients').doc(client.id).set({
      'gymId': 'gym-1',
      'status': 'active',
      'assignedCoachId': 'coach-1',
      'sessionsRemaining': 6,
    });

    final date = DateTime(2026, 12, 7, 10);
    final noShow = sessionToDocument(
      _session(id: 'no-show', date: date, startTime: '10:00'),
      'gym-1',
    );
    await firestore.collection('schedules').doc(noShow.id).set({
      ...noShow.toMap(),
      'status': 'no_show',
      'appStatus': 'no_show',
    });

    await state.addBulkSessions([
      _session(id: 'requested', date: date, startTime: '10:00'),
    ]);
    expect(
      (await firestore.collection('schedules').doc('requested').get()).exists,
      isTrue,
    );
    state.dispose();
  });

  test('bulk save rejects fresh IDs at identical and overlapping times',
      () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore)
      ..currentGymId = 'gym-1'
      ..currentRole = UserRole.coach
      ..currentCoachId = 'coach-1'
      ..isLoggedIn = true;
    final client = _client();
    state.clients.add(client);
    await firestore.collection('clients').doc(client.id).set({
      'gymId': 'gym-1',
      'status': 'active',
      'assignedCoachId': 'coach-1',
      'sessionsRemaining': 6,
    });

    final date = DateTime(2026, 12, 7, 10);
    final firstSave = _session(
      id: 'first-save',
      date: date,
      startTime: '10:00',
    );
    await state.addBulkSessions([firstSave]);
    expect((await firestore.collection('schedules').get()).docs, hasLength(1));

    final identicalRetry = _session(
      id: 'identical-retry',
      date: date,
      startTime: '10:00',
    );
    await expectLater(
      state.addBulkSessions([identicalRetry]),
      throwsA(isA<StateError>()),
    );
    expect((await firestore.collection('schedules').get()).docs, hasLength(1));
    expect(
      (await firestore.collection('schedules').doc(identicalRetry.id).get())
          .exists,
      isFalse,
    );

    final overlappingRetry = _session(
      id: 'overlapping-retry',
      date: date,
      startTime: '10:15',
    );
    await expectLater(
      state.addBulkSessions([overlappingRetry]),
      throwsA(isA<StateError>()),
    );
    expect((await firestore.collection('schedules').get()).docs, hasLength(1));
    expect(
      (await firestore.collection('schedules').doc(overlappingRetry.id).get())
          .exists,
      isFalse,
    );
    state.dispose();
  });

  test('session completion deducts and creates a commission only once',
      () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore);
    final session = _session();
    state.currentGymId = 'gym-1';
    state.coaches.add(_coach());
    state.sessions.add(session);

    await firestore
        .collection('schedules')
        .doc(session.id)
        .set(sessionToDocument(session, 'gym-1').toMap());
    await firestore.collection('clients').doc(session.clientId).set({
      'gymId': 'gym-1',
      'assignedCoachId': session.coachId,
      'sessionsRemaining': 5,
      'completedSessionsCount': 0,
    });

    await state.completeSessionAndDeduct(session.id);
    await state.completeSessionAndDeduct(session.id);

    final client =
        await firestore.collection('clients').doc(session.clientId).get();
    final commissions = await firestore.collection('commissions').get();
    expect(client.data()?['sessionsRemaining'], 4);
    expect(client.data()?['completedSessionsCount'], 1);
    expect(commissions.docs, hasLength(1));
    expect(session.status, SessionStatus.completed);
    state.dispose();
  });

  testWidgets(
      'coach quick start saves a scheduled session and removes it on exit',
      (tester) async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore)
      ..currentGymId = 'gym-1'
      ..currentRole = UserRole.coach
      ..currentCoachId = 'coach-1'
      ..isLoggedIn = true;
    state.coaches.add(_coach());
    final client = _client();
    state.clients.add(client);

    await tester.pumpWidget(MaterialApp(
      home: ClientDetailScreen(client: client, state: state),
    ));
    await tester.ensureVisible(find.text('Start Live Workout Session'));
    await tester.tap(find.text('Start Live Workout Session'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(state.sessions, hasLength(1));
    final session = state.sessions.single;
    final savedSchedule =
        await firestore.collection('schedules').doc(session.id).get();
    expect(savedSchedule.data()?['status'], 'scheduled');
    expect(savedSchedule.data()?['coachId'], 'coach-1');
    expect(savedSchedule.data()?['sessionExercises'], isNotEmpty);
    expect(session.startTime, matches(RegExp(r'^\d{2}:\d{2}$')));
    expect(find.byType(LiveWorkoutScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Leave workout?'), findsOneWidget);
    await tester.tap(find.text('Leave'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final removedSchedule =
        await firestore.collection('schedules').doc(session.id).get();
    expect(removedSchedule.exists, isFalse);
    expect(state.sessions, isEmpty);
    state.dispose();
  });

  testWidgets('quick start without exercises creates no schedule',
      (tester) async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore)
      ..currentGymId = 'gym-1'
      ..currentRole = UserRole.coach
      ..currentCoachId = 'coach-1'
      ..isLoggedIn = true;
    state.coaches.add(_coach());
    final client = _client(exercises: const []);
    state.clients.add(client);

    await tester.pumpWidget(MaterialApp(
      home: ClientDetailScreen(client: client, state: state),
    ));
    await tester.ensureVisible(find.text('Start Live Workout Session'));
    await tester.tap(find.text('Start Live Workout Session'));
    await tester.pump();

    expect(
      find.text('Assign workout exercises before starting a session.'),
      findsOneWidget,
    );
    expect(state.sessions, isEmpty);
    expect((await firestore.collection('schedules').get()).docs, isEmpty);
    state.dispose();
  });

  testWidgets('failed completion retains set progress and offers retry',
      (tester) async {
    final state = _state(FakeFirebaseFirestore())..currentGymId = 'gym-1';
    final session = _session(targetSets: 1);
    final client = _client();
    state.coaches.add(_coach());
    state.sessions.add(session);

    await tester.pumpWidget(MaterialApp(
      home: LiveWorkoutScreen(
        session: session,
        client: client,
        state: state,
      ),
    ));
    await tester.tap(find.text('Complete Set'));
    await tester.pump();

    expect(find.text('Retry Save'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.byType(CongratulationsScreen), findsNothing);

    await tester.tap(find.text('Retry Save'));
    await tester.pump();
    expect(find.text('Retry Save'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.byType(CongratulationsScreen), findsNothing);
    state.dispose();
  });

  testWidgets('coach clients screen does not show Add Client', (tester) async {
    final state = _state(FakeFirebaseFirestore())
      ..currentRole = UserRole.coach
      ..currentCoachId = 'coach-1';

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: ClientsScreen(state: state)),
    ));

    expect(find.text('Add Client'), findsNothing);
    state.dispose();
  });

  testWidgets('completed session summary is read-only', (tester) async {
    final session = _session()..status = SessionStatus.completed;

    await tester.pumpWidget(MaterialApp(
      home: SessionSummaryScreen(session: session),
    ));

    expect(find.text('COMPLETED SESSION'), findsOneWidget);
    expect(find.text('WORKOUT PLAN'), findsOneWidget);
    expect(find.text('Complete Set'), findsNothing);
    expect(find.text('End'), findsNothing);
  });

  testWidgets('Today opens completed sessions in the read-only summary',
      (tester) async {
    final state = _state(FakeFirebaseFirestore())..currentCoachId = 'coach-1';
    state.sessions.add(_session()..status = SessionStatus.completed);

    await tester.pumpWidget(MaterialApp(
      home: TodayScreen(state: state, onOpenClientDetail: (_) {}),
    ));
    await tester.tap(find.text('Summary'));
    await tester.pumpAndSettle();

    expect(find.byType(SessionSummaryScreen), findsOneWidget);
    state.dispose();
  });

  testWidgets('Today does not offer Start for cancelled sessions',
      (tester) async {
    final state = _state(FakeFirebaseFirestore())..currentCoachId = 'coach-1';
    state.sessions.add(_session()..status = SessionStatus.cancelled);

    await tester.pumpWidget(MaterialApp(
      home: TodayScreen(state: state, onOpenClientDetail: (_) {}),
    ));

    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Start'), findsNothing);
    expect(find.text('Start session'), findsNothing);
    state.dispose();
  });

  testWidgets('Schedule opens completed sessions in the read-only summary',
      (tester) async {
    final state = _state(FakeFirebaseFirestore())..currentCoachId = 'coach-1';
    state.sessions.add(_session()..status = SessionStatus.completed);

    await tester.pumpWidget(MaterialApp(home: ScheduleScreen(state: state)));
    await tester.tap(find.text('Summary'));
    await tester.pumpAndSettle();

    expect(find.byType(SessionSummaryScreen), findsOneWidget);
    state.dispose();
  });

  testWidgets('Schedule does not offer Start for cancelled sessions',
      (tester) async {
    final state = _state(FakeFirebaseFirestore())..currentCoachId = 'coach-1';
    state.sessions.add(_session()..status = SessionStatus.cancelled);

    await tester.pumpWidget(MaterialApp(home: ScheduleScreen(state: state)));

    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Start'), findsNothing);
    state.dispose();
  });

  testWidgets('bulk save reports the first saved date to the schedule',
      (tester) async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore)
      ..currentGymId = 'gym-1'
      ..currentRole = UserRole.coach
      ..currentCoachId = 'coach-1'
      ..isLoggedIn = true;
    final client = _client();
    state.clients.add(client);
    await firestore.collection('clients').doc(client.id).set({
      'gymId': 'gym-1',
      'status': 'active',
      'assignedCoachId': 'coach-1',
      'sessionsRemaining': 6,
    });

    DateTime? selectedDate;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: BulkScheduleEditor(
          state: state,
          onSaved: (date) => selectedDate = date,
        ),
      ),
    ));
    final today = DateTime.now();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final todayLabel = MaterialLocalizations.of(tester.element(
      find.byType(BulkScheduleEditor),
    )).formatMediumDate(DateTime(today.year, today.month, today.day));
    await tester.tap(find.widgetWithText(OutlinedButton, todayLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text('${tomorrow.day}').last);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Preview sessions'));
    await tester.tap(find.text('Preview sessions'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save all sessions'));
    await tester.tap(find.text('Save all sessions'));
    for (var attempt = 0; selectedDate == null && attempt < 60; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(selectedDate?.year, tomorrow.year);
    expect(selectedDate?.month, tomorrow.month);
    expect(selectedDate?.day, tomorrow.day);
    expect(
      (await firestore.collection('schedules').get()).docs,
      hasLength(6),
    );
    expect(
      find.textContaining(
        'sessions scheduled, ${formatScheduleDate(tomorrow)} -',
      ),
      findsOneWidget,
    );
    state.dispose();
  });
}

AtlasState _state(FakeFirebaseFirestore firestore) => AtlasState(
      auth: MockFirebaseAuth(),
      firestore: firestore,
    );

Coach _coach() => Coach(
      id: 'coach-1',
      name: 'Taylor Coach',
      email: 'coach@example.com',
      phone: '555-0101',
      specialty: 'Strength',
      joinedDate: DateTime(2026, 1, 1),
    );

Client _client({List<Exercise>? exercises}) => Client(
      id: 'client-1',
      name: 'Jordan Client',
      age: 28,
      weightKg: 75,
      level: 'Intermediate',
      goal: 'Strength',
      phone: '555-0102',
      email: 'client@example.com',
      currentWorkoutType: WorkoutType.push,
      weightHistory: const [],
      pastWorkouts: const [],
      assignedExercises: exercises ??
          [
            Exercise(
              id: 'bench',
              name: 'Bench Press',
              muscleGroup: 'Chest',
              targetSets: 1,
              targetReps: '8',
            ),
          ],
      coachId: 'coach-1',
    );

CoachingSession _session({
  int targetSets = 3,
  String id = 'session-1',
  DateTime? date,
  String startTime = '12:00',
}) =>
    CoachingSession(
      id: id,
      clientId: 'client-1',
      clientName: 'Jordan Client',
      coachId: 'coach-1',
      workoutType: WorkoutType.push,
      workoutExercises: [
        Exercise(
          id: 'bench',
          name: 'Bench Press',
          muscleGroup: 'Chest',
          targetSets: targetSets,
          targetReps: '8',
        ),
      ],
      date: date ?? DateTime.now(),
      startTime: startTime,
      durationMinutes: 45,
    );
