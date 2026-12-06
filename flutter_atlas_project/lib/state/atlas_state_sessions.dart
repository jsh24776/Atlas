part of 'atlas_state.dart';

mixin _AtlasStateSessions on _AtlasStateCore {
  bool _bulkScheduleSaveInProgress = false;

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

  Future<void> addBulkSessions(List<CoachingSession> requestedSessions) async {
    if (_bulkScheduleSaveInProgress) {
      throw StateError('These sessions are already being saved.');
    }
    if (!isLoggedIn ||
        (currentRole != UserRole.admin && currentRole != UserRole.coach)) {
      throw StateError('Sign in before scheduling workouts.');
    }
    if (requestedSessions.isEmpty) {
      throw ArgumentError('Choose at least one session to schedule.');
    }
    if (requestedSessions.length > 500) {
      throw StateError(
        'Firestore can save at most 500 sessions in one batch. Reduce the number and try again.',
      );
    }
    final gymId = currentGymId;
    if (gymId == null) {
      throw StateError('The current gym could not be identified.');
    }
    final firstSession = requestedSessions.first;
    if (requestedSessions.any((session) =>
        session.clientId != firstSession.clientId ||
        session.coachId != firstSession.coachId)) {
      throw ArgumentError('A bulk schedule must use one client and coach.');
    }
    if (currentRole == UserRole.coach &&
        firstSession.coachId != currentCoachId) {
      throw ArgumentError('You can only schedule your own sessions.');
    }
    if (requestedSessions.map((session) => session.id).toSet().length !=
        requestedSessions.length) {
      throw ArgumentError('Each scheduled session must have a unique ID.');
    }

    _bulkScheduleSaveInProgress = true;
    try {
      final clientRef =
          _firestore.collection('clients').doc(firstSession.clientId);
      final clientSnapshot =
          await clientRef.get(const GetOptions(source: Source.server));
      final clientData = clientSnapshot.data();
      if (clientData == null ||
          clientData['gymId'] != gymId ||
          clientData['status'] != 'active' ||
          clientData['assignedCoachId'] != firstSession.coachId ||
          (currentRole == UserRole.coach &&
              clientData['assignedCoachId'] != currentCoachId)) {
        throw StateError('This active client is no longer assigned to you.');
      }
      final remainingValue = clientData['sessionsRemaining'];
      if (remainingValue is! num || remainingValue < 0) {
        throw StateError('The client session balance is invalid.');
      }
      final client =
          clients.where((item) => item.id == firstSession.clientId).firstOrNull;
      if (client == null ||
          !client.isActive ||
          client.coachId != firstSession.coachId) {
        throw StateError('This active client is no longer available.');
      }
      final package =
          packages.where((item) => item.id == client.packageId).firstOrNull;
      final sessionValue = package != null &&
              package.totalSessions > 0 &&
              package.price.isFinite &&
              package.price > 0
          ? package.pricePerSession
          : 85.0;
      for (final session in requestedSessions) {
        final hasSavedProgram = session.workoutProgramId != null &&
            templates
                .any((template) => template.id == session.workoutProgramId);
        if ((session.workoutProgramId != null && !hasSavedProgram) ||
            (!hasSavedProgram && (session.workoutExercises?.isEmpty ?? true))) {
          throw ArgumentError.value(
            session.workoutProgramId,
            'workoutProgramId',
            'Choose a saved workout or include exercises for each session.',
          );
        }
      }
      final existingClientSchedules = await _firestore
          .collection('schedules')
          .where('gymId', isEqualTo: gymId)
          .where('clientId', isEqualTo: firstSession.clientId)
          .get(const GetOptions(source: Source.server));
      final existingDocs = existingClientSchedules.docs;
      final scheduledCount = existingDocs.where((document) {
        final data = document.data();
        return data['status'] == 'scheduled' &&
            data['appStatus'] != SessionStatus.cancelled.name;
      }).length;
      if (scheduledCount + requestedSessions.length > remainingValue.toInt()) {
        throw StateError(
          'The client has only ${remainingValue.toInt() - scheduledCount} unscheduled sessions remaining. Refresh and reduce the number of sessions.',
        );
      }
      final existingIds = existingDocs.map((document) => document.id).toSet();
      if (requestedSessions
          .any((session) => existingIds.contains(session.id))) {
        throw StateError(
          'A session in this preview already exists. Refresh and try again.',
        );
      }

      final scheduledSessions = requestedSessions
          .map((session) => session.copyWith(sessionValue: sessionValue))
          .toList();
      final documents = scheduledSessions
          .map((session) => sessionToDocument(session, gymId))
          .toList();
      final conflicts = await _schedulesRepository.fetchForCoachBefore(
        gymId,
        firstSession.coachId,
        documents.map((document) => document.endAt).reduce(
              (latest, endAt) => endAt.isAfter(latest) ? endAt : latest,
            ),
      );
      for (final document in documents) {
        final conflict = conflicts.any((existing) {
          if (existing.status == 'completed' ||
              existing.status == 'cancelled' ||
              existing.id == document.id) {
            return false;
          }
          return scheduleTimesOverlap(
            startAt: document.startAt,
            durationMinutes:
                document.endAt.difference(document.startAt).inMinutes,
            otherStartAt: existing.startAt,
            otherEndAt: existing.endAt,
          );
        });
        if (conflict) {
          throw StateError(
            'A coach session now overlaps this preview. Refresh the preview and resolve the conflict.',
          );
        }
      }
      for (var index = 0; index < documents.length; index++) {
        for (var other = index + 1; other < documents.length; other++) {
          if (scheduleTimesOverlap(
            startAt: documents[index].startAt,
            durationMinutes: documents[index]
                .endAt
                .difference(documents[index].startAt)
                .inMinutes,
            otherStartAt: documents[other].startAt,
            otherEndAt: documents[other].endAt,
          )) {
            throw StateError(
              'Sessions in this preview overlap. Change the time before saving.',
            );
          }
        }
      }

      final batch = _firestore.batch();
      for (final document in documents) {
        batch.set(
          _firestore.collection('schedules').doc(document.id),
          document.toMap(),
        );
      }
      await batch.commit();
      for (final session in scheduledSessions) {
        if (!sessions.any((item) => item.id == session.id)) {
          sessions.add(session);
        }
      }
      notifyListeners();
    } finally {
      _bulkScheduleSaveInProgress = false;
    }
  }
}
