import 'package:atlas/models/atlas_models.dart';
import 'package:atlas/state/atlas_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('admin client assignment flows to coach and persists with schedule',
      () async {
    final state = AtlasState();
    expect(state.clients, isEmpty);
    await state.initialize();
    expect(state.clients, isEmpty);
    expect(state.templates, isEmpty);
    expect(state.sessions, isEmpty);

    expect(await state.login('admin@atlas-gym.com', 'admin123'), isTrue);
    final client = Client(
      id: 'client_test_1',
      name: 'Jordan Hayes',
      age: 29,
      weightKg: 76,
      level: 'Intermediate',
      goal: 'Strength',
      phone: '',
      email: 'jordan@example.com',
      currentWorkoutType: WorkoutType.rest,
      weightHistory: const [],
      pastWorkouts: const [],
      assignedExercises: const [],
      coachId: 'coach_alex',
      totalSessionsPurchased: 0,
      remainingSessions: 0,
      completedSessionsCount: 0,
      paymentStatus: PaymentStatus.pending,
    );
    await state.addClient(client);
    expect(state.clients.single.name, 'Jordan Hayes');
    expect(
      state.clients
          .where((item) => item.coachId == 'coach_alex' && item.isActive),
      hasLength(1),
    );

    final workout = WorkoutTemplate(
      id: 'workout_push_day',
      title: 'Push Day',
      description: '',
      focus: WorkoutType.push,
      durationMinutes: 50,
      difficulty: 'Intermediate',
      exercises: [
        Exercise(
          id: 'exercise_bench',
          name: 'Flat Barbell Bench Press',
          muscleGroup: 'Push',
          targetSets: 4,
          targetReps: '10',
        ),
      ],
    );
    await state.addWorkoutTemplate(workout);
    await state.updateWorkoutTemplate(
      WorkoutTemplate(
        id: workout.id,
        title: 'Push Day A',
        description: workout.description,
        focus: workout.focus,
        durationMinutes: workout.durationMinutes,
        difficulty: workout.difficulty,
        exercises: [
          workout.exercises.single.copyWith(targetSets: 5, targetReps: '8'),
        ],
      ),
    );
    final scheduledDate = DateTime(2026, 12, 1);
    await state.addSession(
      CoachingSession(
        id: 'schedule_test_1',
        clientId: client.id,
        clientName: client.name,
        coachId: 'coach_alex',
        workoutType: WorkoutType.push,
        workoutProgramId: workout.id,
        workoutProgramTitle: 'Push Day A',
        workoutExercises: state.templates.single.exercises,
        date: scheduledDate,
        startTime: '09:30',
        durationMinutes: 50,
      ),
    );

    final reloadedState = AtlasState();
    await reloadedState.initialize();
    expect(
        await reloadedState.login('coach@atlas-gym.com', 'coach123'), isTrue);
    final assignedClients = reloadedState.clients
        .where((item) =>
            item.isActive && item.coachId == reloadedState.currentCoachId)
        .toList();
    expect(assignedClients.single.name, 'Jordan Hayes');
    expect(reloadedState.templates.single.title, 'Push Day A');
    expect(reloadedState.templates.single.exercises.single.targetSets, 5);
    expect(reloadedState.templates.single.exercises.single.targetReps, '8');
    expect(reloadedState.sessions.single.clientId, client.id);
    expect(reloadedState.sessions.single.workoutProgramId, workout.id);
    expect(reloadedState.sessions.single.date, scheduledDate);
    expect(reloadedState.sessions.single.startTime, '09:30');

    reloadedState.logout();
    expect(
      await reloadedState.login('admin@atlas-gym.com', 'admin123'),
      isTrue,
    );
    await reloadedState.updateClient(
      reloadedState.clients.single.copyWith(name: 'Jordan H.'),
    );
    expect(reloadedState.clients.single.name, 'Jordan H.');
    await reloadedState.deleteClient(client.id);
    expect(reloadedState.clients, isEmpty);
    expect(reloadedState.sessions, isEmpty);
  });
}
