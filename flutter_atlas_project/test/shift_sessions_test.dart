import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:atlas/data/firestore_atlas_mappers.dart';
import 'package:atlas/models/atlas_models.dart';
import 'package:atlas/state/atlas_state.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
      'shifts pending and in-progress sessions without changing snapshots, '
      'credits, or commissions', () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore);
    final pending = _session(
      'pending-1',
      DateTime.now().add(const Duration(days: 1)),
      title: 'Push A',
    );
    final inProgress = _session(
      'in-progress-1',
      DateTime.now().add(const Duration(days: 2)),
      title: 'Pull A',
      status: SessionStatus.inProgress,
    );
    final completed = _session(
      'completed-1',
      DateTime.now().add(const Duration(days: 3)),
      title: 'Completed session',
      status: SessionStatus.completed,
    );
    final cancelled = _session(
      'cancelled-1',
      DateTime.now().add(const Duration(days: 4)),
      title: 'Cancelled session',
      status: SessionStatus.cancelled,
    );
    final sessions = [pending, inProgress, completed, cancelled];
    state.sessions.addAll(sessions);
    await _seedClient(firestore);
    for (final session in sessions) {
      await _writeSession(firestore, session);
    }
    await firestore.collection('commissions').doc('commission-1').set({
      'gymId': 'gym-1',
      'sessionId': completed.id,
      'status': 'pending',
      'amount': 10,
    });

    final before = <String, Map<String, dynamic>>{};
    for (final session in sessions) {
      before[session.id] =
          (await firestore.collection('schedules').doc(session.id).get())
              .data()!;
    }
    final clientBefore =
        (await firestore.collection('clients').doc('client-1').get()).data();
    final commissionsBefore =
        (await firestore.collection('commissions').get()).docs;

    final firstNewStart = DateTime.now().add(const Duration(days: 7));
    final secondNewStart = DateTime.now().add(const Duration(days: 8));
    await state.shiftRemainingSessions(
      clientId: 'client-1',
      startAtBySessionId: {
        pending.id: firstNewStart,
        inProgress.id: secondNewStart,
      },
    );

    for (final session in [pending, inProgress]) {
      final after =
          (await firestore.collection('schedules').doc(session.id).get())
              .data()!;
      final expectedStart =
          session.id == pending.id ? firstNewStart : secondNewStart;
      expect(
        (after['startAt'] as Timestamp).toDate(),
        expectedStart,
      );
      expect(
        (after['endAt'] as Timestamp).toDate(),
        expectedStart.add(Duration(minutes: session.durationMinutes)),
      );
      final beforeUnchanged = Map<String, dynamic>.from(before[session.id]!)
        ..remove('startAt')
        ..remove('endAt');
      final afterUnchanged = Map<String, dynamic>.from(after)
        ..remove('startAt')
        ..remove('endAt');
      expect(afterUnchanged, beforeUnchanged);
    }
    for (final session in [completed, cancelled]) {
      final after =
          (await firestore.collection('schedules').doc(session.id).get())
              .data()!;
      expect(after, before[session.id]);
    }
    expect(
      (await firestore.collection('clients').doc('client-1').get()).data(),
      clientBefore,
    );
    expect(
      (await firestore.collection('commissions').get())
          .docs
          .map((document) => document.data())
          .toList(),
      commissionsBefore.map((document) => document.data()).toList(),
    );
    expect(
      state.sessions
          .where((session) => session.id == pending.id)
          .single
          .workoutProgramTitle,
      'Push A',
    );
    expect(
      state.sessions
          .where((session) => session.id == inProgress.id)
          .single
          .workoutProgramTitle,
      'Pull A',
    );
    expect(
      state.sessions
          .where((session) => session.id == inProgress.id)
          .single
          .status,
      SessionStatus.inProgress,
    );
    state.dispose();
  });

  test('rejects a stale shift preview without writing any schedule', () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore);
    final first =
        _session('pending-1', DateTime.now().add(const Duration(days: 1)));
    final second =
        _session('pending-2', DateTime.now().add(const Duration(days: 2)));
    state.sessions.addAll([first, second]);
    await _seedClient(firestore);
    await _writeSession(firestore, first);
    await _writeSession(firestore, second);
    final originalStart =
        (await firestore.collection('schedules').doc(first.id).get())
            .data()?['startAt'];

    await expectLater(
      state.shiftRemainingSessions(
        clientId: 'client-1',
        startAtBySessionId: {
          first.id: DateTime.now().add(const Duration(days: 8)),
        },
      ),
      throwsA(isA<StateError>().having(
        (error) => error.message,
        'message',
        contains('remaining sessions changed'),
      )),
    );
    expect(
      (await firestore.collection('schedules').doc(first.id).get())
          .data()?['startAt'],
      originalStart,
    );
    state.dispose();
  });

  test('rejects conflicting shifts without partial updates', () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore);
    final movable = _session(
      'movable',
      DateTime.now().add(const Duration(days: 1)),
    );
    final conflict = _session(
      'conflict',
      DateTime.now().add(const Duration(days: 9)),
      clientId: 'client-2',
    );
    state.sessions.add(movable);
    await _seedClient(firestore);
    await _writeSession(firestore, movable);
    await _writeSession(firestore, conflict);
    final original =
        (await firestore.collection('schedules').doc(movable.id).get())
            .data()?['startAt'];

    await expectLater(
      state.shiftRemainingSessions(
        clientId: 'client-1',
        startAtBySessionId: {
          movable.id: conflict.date,
        },
      ),
      throwsA(isA<StateError>().having(
        (error) => error.message,
        'message',
        contains('overlaps'),
      )),
    );
    expect(
      (await firestore.collection('schedules').doc(movable.id).get())
          .data()?['startAt'],
      original,
    );
    state.dispose();
  });

  test('rejects past shift times and prevents concurrent duplicate saves',
      () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore);
    final movable = _session(
      'movable',
      DateTime.now().add(const Duration(days: 1)),
    );
    state.sessions.add(movable);
    await _seedClient(firestore);
    await _writeSession(firestore, movable);
    final original =
        (await firestore.collection('schedules').doc(movable.id).get())
            .data()?['startAt'];

    await expectLater(
      state.shiftRemainingSessions(
        clientId: 'client-1',
        startAtBySessionId: {
          movable.id: DateTime.now().subtract(const Duration(hours: 1)),
        },
      ),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      (await firestore.collection('schedules').doc(movable.id).get())
          .data()?['startAt'],
      original,
    );

    final startAt = DateTime.now().add(const Duration(days: 8));
    final firstSave = state.shiftRemainingSessions(
      clientId: 'client-1',
      startAtBySessionId: {movable.id: startAt},
    );
    await expectLater(
      state.shiftRemainingSessions(
        clientId: 'client-1',
        startAtBySessionId: {movable.id: startAt},
      ),
      throwsA(isA<StateError>().having(
        (error) => error.message,
        'message',
        contains('already being shifted'),
      )),
    );
    await firstSave;
    state.dispose();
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
      ..clients.add(_client());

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
      remainingSessions: 18,
      completedSessionsCount: 2,
    );

CoachingSession _session(
  String id,
  DateTime startAt, {
  String title = 'Workout',
  SessionStatus status = SessionStatus.pending,
  String clientId = 'client-1',
}) =>
    CoachingSession(
      id: id,
      clientId: clientId,
      clientName: 'Jordan Hayes',
      coachId: 'coach-1',
      workoutType: WorkoutType.push,
      workoutProgramId: 'program-$title',
      workoutProgramTitle: title,
      workoutExercises: [
        Exercise(
          id: 'exercise-$title',
          name: '$title exercise',
          muscleGroup: 'Chest',
          targetSets: 3,
          targetReps: '8-12',
        ),
      ],
      date: startAt,
      startTime:
          '${startAt.hour.toString().padLeft(2, '0')}:${startAt.minute.toString().padLeft(2, '0')}',
      durationMinutes: 60,
      status: status,
    );

Future<void> _seedClient(FakeFirebaseFirestore firestore) =>
    firestore.collection('clients').doc('client-1').set({
      'gymId': 'gym-1',
      'status': 'active',
      'assignedCoachId': 'coach-1',
      'sessionsRemaining': 18,
      'completedSessionsCount': 2,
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
