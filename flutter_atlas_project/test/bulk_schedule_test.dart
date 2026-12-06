import 'package:atlas/data/firestore_atlas_mappers.dart';
import 'package:atlas/models/atlas_models.dart';
import 'package:atlas/state/atlas_state.dart';
import 'package:atlas/utils/bulk_schedule.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('bulk schedule date generation', () {
    test('weekly pattern generates selected weekdays', () {
      final dates = generateBulkScheduleDates(
        startDate: DateTime(2026, 12, 7),
        startTime: '08:00',
        count: 4,
        mode: BulkScheduleMode.weeklyPattern,
        trainingDays: {DateTime.monday, DateTime.wednesday},
        now: DateTime(2026, 12, 1),
      );

      expect(
        dates
            .map((date) => '${date.month}/${date.day} ${date.weekday}')
            .toList(),
        ['12/7 1', '12/9 3', '12/14 1', '12/16 3'],
      );
      expect(dates.every((date) => date.hour == 8 && date.minute == 0), isTrue);
    });

    test('rest-day pattern skips weekends and starts on next training day', () {
      final dates = generateBulkScheduleDates(
        startDate: DateTime(2026, 12, 5),
        startTime: '08:00',
        count: 10,
        mode: BulkScheduleMode.restDays,
        now: DateTime(2026, 12, 1),
      );

      expect(
        dates.map((date) => '${date.month}/${date.day}').toList(),
        [
          '12/7',
          '12/8',
          '12/9',
          '12/10',
          '12/11',
          '12/14',
          '12/15',
          '12/16',
          '12/17',
          '12/18'
        ],
      );
    });

    test('handles one session and month and year boundaries', () {
      final single = generateBulkScheduleDates(
        startDate: DateTime(2026, 12, 7),
        startTime: '08:00',
        count: 1,
        mode: BulkScheduleMode.restDays,
        now: DateTime(2026, 12, 1),
      );
      final boundary = generateBulkScheduleDates(
        startDate: DateTime(2026, 12, 30),
        startTime: '08:00',
        count: 5,
        mode: BulkScheduleMode.restDays,
        now: DateTime(2026, 12, 1),
      );

      expect(single, [DateTime(2026, 12, 7, 8)]);
      expect(
        boundary,
        [
          DateTime(2026, 12, 30, 8),
          DateTime(2026, 12, 31, 8),
          DateTime(2027, 1, 1, 8),
          DateTime(2027, 1, 4, 8),
          DateTime(2027, 1, 5, 8),
        ],
      );
    });

    test('generates 20 sessions and rejects past times', () {
      final dates = generateBulkScheduleDates(
        startDate: DateTime(2026, 12, 7),
        startTime: '08:00',
        count: 20,
        mode: BulkScheduleMode.restDays,
        now: DateTime(2026, 12, 1),
      );

      expect(dates, hasLength(20));
      expect(
        () => generateBulkScheduleDates(
          startDate: DateTime(2026, 12, 7),
          startTime: '08:00',
          count: 1,
          mode: BulkScheduleMode.restDays,
          now: DateTime(2026, 12, 7, 8, 1),
        ),
        throwsArgumentError,
      );
    });

    test('detects overlapping sessions but permits adjacent times', () {
      final start = DateTime(2026, 12, 7, 8);

      expect(
        scheduleTimesOverlap(
          startAt: start,
          durationMinutes: 60,
          otherStartAt: DateTime(2026, 12, 7, 8, 30),
          otherEndAt: DateTime(2026, 12, 7, 9, 30),
        ),
        isTrue,
      );
      expect(
        scheduleTimesOverlap(
          startAt: start,
          durationMinutes: 60,
          otherStartAt: DateTime(2026, 12, 7, 9),
          otherEndAt: DateTime(2026, 12, 7, 10),
        ),
        isFalse,
      );
    });
  });

  group('bulk schedule save', () {
    test('saves sessions without an attached workout', () async {
      final firestore = FakeFirebaseFirestore();
      final state = _state(firestore);
      await _seedClient(firestore, remaining: 1);
      final session = _session(
        'unassigned-workout',
        DateTime.now().add(const Duration(days: 1)),
      );
      final unassigned = CoachingSession(
        id: session.id,
        clientId: session.clientId,
        clientName: session.clientName,
        coachId: session.coachId,
        workoutType: WorkoutType.fullBody,
        date: session.date,
        startTime: session.startTime,
        durationMinutes: session.durationMinutes,
        workoutExercises: const [],
      );

      await state.addBulkSessions([unassigned]);

      final saved =
          await firestore.collection('schedules').doc(unassigned.id).get();
      expect(saved.data()?['sessionExercises'], isEmpty);
      expect(saved.data()?['workoutProgramId'], isNull);
      state.dispose();
    });

    test('saves each attached workout as a session snapshot', () async {
      final firestore = FakeFirebaseFirestore();
      final state = _state(firestore);
      await _seedClient(firestore, remaining: 1);
      final program = state.templates.single;
      final base = _session(
        'workout-snapshot',
        DateTime.now().add(const Duration(days: 1)),
      );
      final session = CoachingSession(
        id: base.id,
        clientId: base.clientId,
        clientName: base.clientName,
        coachId: base.coachId,
        workoutType: program.focus,
        workoutProgramId: program.id,
        workoutProgramTitle: program.title,
        workoutExercises: [
          for (final exercise in program.exercises)
            exercise.copyWith(completedSets: 0),
        ],
        date: base.date,
        startTime: base.startTime,
        durationMinutes: program.durationMinutes,
      );

      await state.addBulkSessions([session]);
      program.exercises.first.completedSets = 2;

      final saved =
          await firestore.collection('schedules').doc(session.id).get();
      final savedExercises = saved.data()?['sessionExercises'] as List<dynamic>;
      expect(saved.data()?['workoutProgramId'], program.id);
      expect(saved.data()?['workoutProgramTitle'], program.title);
      expect(savedExercises.single['completedSets'], 0);
      state.dispose();
    });

    test('saves all schedules with one atomic batch', () async {
      final firestore = FakeFirebaseFirestore();
      final state = _state(firestore);
      await _seedClient(firestore, remaining: 3);

      await state.addBulkSessions([
        _session('bulk-1', DateTime.now().add(const Duration(days: 1))),
        _session('bulk-2', DateTime.now().add(const Duration(days: 2))),
        _session('bulk-3', DateTime.now().add(const Duration(days: 3))),
      ]);

      final saved = await firestore.collection('schedules').get();
      expect(saved.docs, hasLength(3));
      expect(
          saved.docs.map((doc) => doc.data()['sessionValue']).toSet(), {85.0});
      expect(state.sessions, hasLength(3));
    });

    test('fresh remaining-session check rejects an over-cap batch', () async {
      final firestore = FakeFirebaseFirestore();
      final state = _state(firestore);
      await _seedClient(firestore, remaining: 2);
      await _writeSession(
        firestore,
        _session(
            'already-scheduled', DateTime.now().add(const Duration(days: 1))),
      );

      await expectLater(
        state.addBulkSessions([
          _session('bulk-1', DateTime.now().add(const Duration(days: 2))),
          _session('bulk-2', DateTime.now().add(const Duration(days: 3))),
        ]),
        throwsA(isA<StateError>()),
      );
      expect(
          (await firestore.collection('schedules').get()).docs, hasLength(1));
    });

    test('fresh conflict check rejects the batch without partial writes',
        () async {
      final firestore = FakeFirebaseFirestore();
      final state = _state(firestore);
      await _seedClient(firestore, remaining: 2);
      final conflictTime = DateTime.now().add(const Duration(days: 2));
      await _writeSession(firestore, _session('overlap', conflictTime));

      await expectLater(
        state.addBulkSessions([
          _session('bulk-1', conflictTime),
          _session('bulk-2', DateTime.now().add(const Duration(days: 3))),
        ]),
        throwsA(isA<StateError>()),
      );
      expect(
          (await firestore.collection('schedules').get()).docs, hasLength(1));
    });

    test('concurrent save attempts cannot create duplicate schedules',
        () async {
      final firestore = FakeFirebaseFirestore();
      final state = _state(firestore);
      await _seedClient(firestore, remaining: 2);
      final session =
          _session('bulk-single', DateTime.now().add(const Duration(days: 1)));

      final firstSave = state.addBulkSessions([session]);
      await expectLater(
        state.addBulkSessions([session]),
        throwsA(isA<StateError>()),
      );
      await firstSave;

      expect(
          (await firestore.collection('schedules').get()).docs, hasLength(1));
    });

    test('a batch over Firestore limit is rejected before any writes',
        () async {
      final firestore = FakeFirebaseFirestore();
      final state = _state(firestore);
      await _seedClient(firestore, remaining: 501);

      await expectLater(
        state.addBulkSessions(
          List.generate(
            501,
            (index) => _session(
              'bulk-$index',
              DateTime.now().add(Duration(days: index + 1)),
            ),
          ),
        ),
        throwsA(isA<StateError>()),
      );
      expect((await firestore.collection('schedules').get()).docs, isEmpty);
    });
  });
}

AtlasState _state(FakeFirebaseFirestore firestore) => AtlasState(
      auth: MockFirebaseAuth(),
      firestore: firestore,
    )
      ..currentRole = UserRole.coach
      ..currentCoachId = 'coach-1'
      ..currentGymId = 'gym-1'
      ..isLoggedIn = true
      ..clients.add(_client())
      ..templates.add(_program());

Client _client() => Client(
      id: 'client-1',
      name: 'Jordan Hayes',
      age: 30,
      weightKg: 75,
      level: 'Intermediate',
      goal: 'Strength',
      phone: '',
      email: 'jordan@example.com',
      currentWorkoutType: WorkoutType.push,
      weightHistory: const [],
      pastWorkouts: const [],
      assignedExercises: const [],
      coachId: 'coach-1',
      totalSessionsPurchased: 20,
      remainingSessions: 20,
      completedSessionsCount: 0,
    );

WorkoutTemplate _program() => WorkoutTemplate(
      id: 'program-1',
      title: 'Push A',
      description: '',
      focus: WorkoutType.push,
      durationMinutes: 60,
      difficulty: 'Intermediate',
      exercises: [
        Exercise(
          id: 'bench',
          name: 'Bench press',
          muscleGroup: 'Chest',
          targetSets: 3,
          targetReps: '8',
        ),
      ],
    );

CoachingSession _session(String id, DateTime startAt) => CoachingSession(
      id: id,
      clientId: 'client-1',
      clientName: 'Jordan Hayes',
      coachId: 'coach-1',
      workoutType: WorkoutType.push,
      workoutProgramId: 'program-1',
      workoutProgramTitle: 'Push A',
      workoutExercises: _program().exercises,
      date: startAt,
      startTime:
          '${startAt.hour.toString().padLeft(2, '0')}:${startAt.minute.toString().padLeft(2, '0')}',
      durationMinutes: 60,
    );

Future<void> _seedClient(
  FakeFirebaseFirestore firestore, {
  required int remaining,
}) =>
    firestore.collection('clients').doc('client-1').set({
      'gymId': 'gym-1',
      'status': 'active',
      'assignedCoachId': 'coach-1',
      'sessionsRemaining': remaining,
    });

Future<void> _writeSession(
  FakeFirebaseFirestore firestore,
  CoachingSession session,
) async {
  await firestore
      .collection('schedules')
      .doc(session.id)
      .set(sessionToDocument(session, 'gym-1').toMap());
}
