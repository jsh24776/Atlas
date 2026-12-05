part of 'atlas_state.dart';

mixin _AtlasStateSessions on _AtlasStateCore {
  // --- Coach Session Completion with Session Deduction & Commission Generation ---
  Future<void> completeSessionAndDeduct(
    String sessionId, {
    List<Exercise>? workoutExercises,
  }) async {
    final session = sessions.where((item) => item.id == sessionId).firstOrNull;
    if (session == null) {
      throw StateError(
          'Cannot complete session "$sessionId": session not found.');
    }
    final gymId = currentGymId;
    if (gymId == null) {
      throw StateError('Cannot complete session "$sessionId": gym not found.');
    }
    final coach =
        coaches.where((item) => item.id == session.coachId).firstOrNull;
    if (coach == null) {
      throw StateError(
        'Cannot complete session "$sessionId": assigned coach not found.',
      );
    }
    final coachProfile = coach;
    final completedExercises = workoutExercises ?? session.workoutExercises;
    final commissionAmount =
        coachProfile.commissionType == CommissionType.percentage
            ? session.sessionValue * coachProfile.commissionRate
            : coachProfile.commissionRate;
    final scheduleRef = _firestore.collection('schedules').doc(session.id);
    final clientRef = _firestore.collection('clients').doc(session.clientId);
    final commissionRef = _firestore.collection('commissions').doc();
    final didComplete =
        await _firestore.runTransaction<bool>((transaction) async {
      final scheduleSnapshot = await transaction.get(scheduleRef);
      final clientSnapshot = await transaction.get(clientRef);
      if (!scheduleSnapshot.exists || !clientSnapshot.exists) {
        throw StateError('The schedule or client no longer exists.');
      }
      if (scheduleSnapshot.data()?['status'] == 'completed' ||
          scheduleSnapshot.data()?['appStatus'] ==
              SessionStatus.completed.name) {
        return false;
      }
      final clientData = clientSnapshot.data()!;
      final sessionsRemaining =
          (clientData['sessionsRemaining'] as num).toInt();
      final completedCount =
          (clientData['completedSessionsCount'] as num?)?.toInt() ?? 0;
      transaction.update(scheduleRef, {
        'status': 'completed',
        'appStatus': SessionStatus.completed.name,
        if (completedExercises != null)
          'sessionExercises': completedExercises
              .map(exerciseToDocument)
              .map((exercise) => exercise.toMap())
              .toList(),
      });
      transaction.update(clientRef, {
        'sessionsRemaining': sessionsRemaining > 0 ? sessionsRemaining - 1 : 0,
        'completedSessionsCount': completedCount + 1,
        'lastCompletedSessionId': session.id,
      });
      final commission = CommissionRecord(
        id: commissionRef.id,
        coachId: coachProfile.id,
        coachName: coachProfile.name,
        sessionId: session.id,
        clientName: session.clientName,
        sessionRevenue: session.sessionValue,
        commissionAmount: commissionAmount,
        status: CommissionStatus.pending,
        createdAt: DateTime.now(),
      );
      transaction.set(commissionRef, {
        ...commissionToDocument(commission, gymId: gymId).toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    });
    session.status = SessionStatus.completed;
    if (didComplete && workoutExercises != null) {
      final index = sessions.indexWhere((item) => item.id == sessionId);
      if (index != -1) {
        sessions[index] = session.copyWith(
          status: SessionStatus.completed,
          workoutExercises: workoutExercises,
        );
      }
    }
    notifyListeners();
  }

  // --- Other existing actions ---
  Future<void> updateSessionStatus(
      String sessionId, SessionStatus status) async {
    final index = sessions.indexWhere((s) => s.id == sessionId);
    if (index != -1) {
      sessions[index].status = status;
      await _schedulesRepository.update(
        sessionToDocument(sessions[index], currentGymId!),
      );
    }
  }

  Future<void> cancelSession(String sessionId) async {
    if (currentRole != UserRole.admin && currentRole != UserRole.coach) {
      throw StateError('Sign in before cancelling a session.');
    }
    final session = sessions.where((item) => item.id == sessionId).firstOrNull;
    if (session == null) {
      throw StateError('The session could not be found.');
    }
    if (session.status == SessionStatus.completed) {
      throw StateError('A completed session cannot be cancelled.');
    }
    if (session.status == SessionStatus.cancelled) {
      throw StateError('This session is already cancelled.');
    }
    if (currentRole == UserRole.coach && session.coachId != currentCoachId) {
      throw StateError('You can only cancel your own sessions.');
    }
    final gymId = currentGymId;
    if (gymId == null) {
      throw StateError('The current gym could not be identified.');
    }
    await _schedulesRepository.cancel(sessionId);
    session.status = SessionStatus.cancelled;
    notifyListeners();
  }

  Future<void> restoreSessionToScheduled(String sessionId) async {
    await _schedulesRepository.updateStatus(
      sessionId,
      status: 'scheduled',
      appStatus: SessionStatus.pending.name,
    );
    final session = sessions.where((item) => item.id == sessionId).firstOrNull;
    if (session != null) session.status = SessionStatus.pending;
    notifyListeners();
  }

  Future<void> discardUncompletedSession(String sessionId) async {
    await _schedulesRepository.delete(sessionId);
    _scheduleDocuments = _scheduleDocuments
        .where((schedule) => schedule.id != sessionId)
        .toList();
    sessions.removeWhere((session) => session.id == sessionId);
    notifyListeners();
  }

  Future<void> addSession(CoachingSession session) async {
    if (!isLoggedIn ||
        (currentRole != UserRole.admin && currentRole != UserRole.coach)) {
      throw StateError('Sign in before scheduling a workout.');
    }
    final gymId = currentGymId;
    if (gymId == null) {
      throw StateError('The current gym could not be identified.');
    }
    final client = clients.cast<Client?>().firstWhere(
          (item) => item?.id == session.clientId,
          orElse: () => null,
        );
    if (client == null ||
        !client.isActive ||
        client.coachId != session.coachId ||
        (currentRole == UserRole.coach && session.coachId != currentCoachId)) {
      throw ArgumentError.value(
        session.clientId,
        'clientId',
        'Choose an active client assigned to this coach.',
      );
    }
    final package =
        packages.where((item) => item.id == client.packageId).firstOrNull;
    final sessionValue = package != null &&
            package.totalSessions > 0 &&
            package.price.isFinite &&
            package.price > 0
        ? package.pricePerSession
        : 85.0;
    final scheduledSession = session.copyWith(sessionValue: sessionValue);
    final hasSavedProgram = session.workoutProgramId != null &&
        templates.any((template) => template.id == session.workoutProgramId);
    if ((session.workoutProgramId != null && !hasSavedProgram) ||
        (!hasSavedProgram && (session.workoutExercises?.isEmpty ?? true))) {
      throw ArgumentError.value(
        session.workoutProgramId,
        'workoutProgramId',
        'Choose a saved workout or include exercises for this session.',
      );
    }
    final document = sessionToDocument(scheduledSession, gymId);
    await _schedulesRepository.create(document, id: document.id);
    if (!sessions.any((item) => item.id == session.id)) {
      sessions.add(scheduledSession);
      notifyListeners();
    }
  }
}
