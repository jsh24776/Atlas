import 'package:atlas/data/firestore_atlas_mappers.dart';
import 'package:atlas/data/repositories/schedules_repository.dart';
import 'package:atlas/models/atlas_models.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('client fields used by the app round-trip through Firestore mapping',
      () {
    final started = DateTime(2026, 1, 3);
    final client = Client(
      id: 'client-1',
      name: 'Jordan Hayes',
      age: 29,
      weightKg: 76,
      level: 'Intermediate',
      goal: 'Strength',
      phone: '555-0134',
      email: 'jordan@example.com',
      currentWorkoutType: WorkoutType.push,
      weightHistory: [WeightLog(date: started, weightKg: 76)],
      pastWorkouts: const ['Upper body'],
      assignedExercises: [
        Exercise(
          id: 'bench',
          name: 'Bench press',
          muscleGroup: 'Chest',
          targetSets: 4,
          targetReps: '8',
        ),
      ],
      restrictions: 'Shoulder mobility',
      coachId: 'coach-1',
      packageId: 'package-1',
      startDate: started,
      endDate: DateTime(2026, 2, 3),
      totalSessionsPurchased: 12,
      remainingSessions: 8,
      completedSessionsCount: 4,
      paymentStatus: PaymentStatus.paid,
    );

    final restored = clientFromDocument(clientToDocument(client, 'gym-1'));

    expect(restored.name, client.name);
    expect(restored.age, client.age);
    expect(restored.weightKg, client.weightKg);
    expect(restored.goal, client.goal);
    expect(restored.restrictions, client.restrictions);
    expect(restored.startDate, client.startDate);
    expect(restored.remainingSessions, client.remainingSessions);
    expect(restored.assignedExercises.single.name, 'Bench press');
  });

  test('schedule exercises and timing persist through the repository',
      () async {
    final firestore = FakeFirebaseFirestore();
    final repository = SchedulesRepository(firestore: firestore);
    final start = DateTime(2026, 12, 1, 9, 30);
    final session = CoachingSession(
      id: 'schedule-1',
      clientId: 'client-1',
      clientName: 'Jordan Hayes',
      coachId: 'coach-1',
      workoutType: WorkoutType.push,
      workoutProgramId: 'program-1',
      workoutProgramTitle: 'Push Day A',
      workoutExercises: [
        Exercise(
          id: 'bench',
          name: 'Bench press',
          muscleGroup: 'Chest',
          targetSets: 4,
          targetReps: '8',
        ),
      ],
      date: start,
      startTime: '09:30',
      durationMinutes: 50,
      notes: 'Controlled tempo',
    );

    await repository.create(sessionToDocument(session, 'gym-1'));
    final documents = await repository.watchByGym('gym-1').first;
    final restored = sessionFromDocument(
      documents.single,
      clientName: 'Jordan Hayes',
    );

    expect(restored.id, session.id);
    expect(restored.date, start);
    expect(restored.durationMinutes, 50);
    expect(restored.workoutProgramTitle, 'Push Day A');
    expect(restored.workoutExercises?.single.name, 'Bench press');
    expect(restored.notes, 'Controlled tempo');
  });
}
