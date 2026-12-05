part of 'atlas_state.dart';

mixin _AtlasStateWorkouts on _AtlasStateMetrics {
  Future<void> addWorkoutTemplate(WorkoutTemplate template) async {
    _validateWorkoutTemplate(template);
    if (templates.any((item) => item.id == template.id)) {
      throw ArgumentError.value(
        template.id,
        'workoutId',
        'Workout session already exists.',
      );
    }
    final document = workoutToDocument(
      template,
      gymId: currentGymId!,
      coachId: currentRole == UserRole.coach ? currentCoachId : activeCoach.id,
    );
    await _workoutProgramsRepository.create(document, id: document.id);
  }

  Future<void> updateWorkoutTemplate(WorkoutTemplate template) async {
    _validateWorkoutTemplate(template);
    final index = templates.indexWhere((item) => item.id == template.id);
    if (index == -1) {
      throw ArgumentError.value(
        template.id,
        'workoutId',
        'Unknown workout session.',
      );
    }
    final document = workoutToDocument(
      template,
      gymId: currentGymId!,
      coachId: currentRole == UserRole.coach ? currentCoachId : activeCoach.id,
    );
    await _workoutProgramsRepository.update(document);
  }

  Future<void> deleteWorkoutTemplate(String workoutId) async {
    if (!templates.any((item) => item.id == workoutId)) {
      throw ArgumentError.value(
        workoutId,
        'workoutId',
        'Unknown workout session.',
      );
    }
    await _workoutProgramsRepository.delete(workoutId);
  }

  Future<void> assignWorkoutProgramToClient({
    required String clientId,
    required String workoutProgramId,
  }) async {
    final gymId = currentGymId;
    if (currentRole != UserRole.coach || gymId == null) {
      throw StateError('Only a signed-in coach can assign a workout program.');
    }
    final clientIndex = clients.indexWhere(
      (client) => client.id == clientId && client.coachId == currentCoachId,
    );
    if (clientIndex < 0) {
      throw StateError('This client is not assigned to your coaching roster.');
    }
    final program =
        templates.where((item) => item.id == workoutProgramId).firstOrNull;
    if (program == null) {
      throw StateError('Choose one of your saved workout programs.');
    }
    final updated = clients[clientIndex].copyWith(
      assignedWorkoutProgramId: program.id,
      assignedWorkoutProgramTitle: program.title,
      assignedExercises: program.exercises,
      currentWorkoutType: program.focus,
    );
    await _clientsRepository.update(clientToDocument(updated, gymId));
    clients[clientIndex] = updated;
    notifyListeners();
  }

  void _validateWorkoutTemplate(WorkoutTemplate template) {
    if (template.title.trim().isEmpty ||
        template.exercises.isEmpty ||
        template.exercises.any((exercise) =>
            exercise.name.trim().isEmpty ||
            exercise.targetSets <= 0 ||
            exercise.targetReps.trim().isEmpty)) {
      throw ArgumentError(
        'Enter a session name and at least one valid exercise.',
      );
    }
  }
}
