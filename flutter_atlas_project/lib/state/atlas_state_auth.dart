part of 'atlas_state.dart';

mixin _AtlasStateAuth on _AtlasStateCore {
  Future<void> initialize() async {
    if (isInitialized) return;
    isInitialized = true;
    await _restoreAppearancePreferences();
    final user = _auth.currentUser;
    if (user != null) await _restoreSession(user);
    notifyListeners();
  }

  Future<void> _restoreSession(User user) async {
    final profile = await _usersRepository.get(user.uid);
    if (profile == null ||
        !profile.isActive ||
        (profile.role != 'admin' && profile.role != 'coach')) {
      await _auth.signOut();
      return;
    }
    final gym = await _gymsRepository.get(profile.gymId);
    if (gym == null) {
      await _auth.signOut();
      return;
    }
    await _activateSession(user, profile, gym);
  }

  Future<void> _activateSession(
    User user,
    AtlasUserDocument profile,
    AtlasGymDocument gym, {
    bool showTrialWelcome = false,
  }) async {
    await _cancelDataSubscriptions();
    currentUserDocument = profile;
    currentAccountId = user.uid;
    currentGymId = profile.gymId;
    currentRole = profile.role == 'admin' ? UserRole.admin : UserRole.coach;
    currentCoachId = currentRole == UserRole.coach ? user.uid : user.uid;
    isLoggedIn = true;
    trialWelcomeGymId = showTrialWelcome ? profile.gymId : null;
    registeredGyms = [gymFromDocument(gym)];
    authSessionRevision++;
    _startGymStreams(profile.gymId, user.uid);
    notifyListeners();
  }

  void _startGymStreams(String gymId, String uid) {
    void listen<T>(Stream<T> stream, void Function(T value) onValue) {
      _dataSubscriptions.add(stream.listen(
        onValue,
        onError: (Object error, StackTrace stack) {
          debugPrint('Firestore stream failed: $error');
        },
      ));
    }

    listen(_usersRepository.watch(uid), (profile) {
      if (profile == null ||
          !profile.isActive ||
          (profile.role != 'admin' && profile.role != 'coach')) {
        unawaited(logout());
        return;
      }
      currentUserDocument = profile;
      notifyListeners();
    });
    listen(_gymsRepository.watch(gymId), (gym) {
      if (gym == null) return;
      registeredGyms = [gymFromDocument(gym)];
      notifyListeners();
    });
    final usersStream = currentRole == UserRole.admin
        ? _usersRepository.watchByGym(gymId)
        : _usersRepository
            .watch(uid)
            .map((user) => user == null ? <AtlasUserDocument>[] : [user]);
    listen(usersStream, (users) {
      coaches
        ..clear()
        ..addAll(users
            .where((user) => user.role == 'coach')
            .map(coachFromUserDocument));
      notifyListeners();
    });
    listen(
      currentRole == UserRole.coach
          ? _clientsRepository.watchAssignedToCoach(gymId, uid)
          : _clientsRepository.watchByGym(gymId),
      (documents) {
        clients
          ..clear()
          ..addAll(documents.map(clientFromDocument));
        _syncProgressStreams(documents, gymId);
        _refreshSessionNames();
        notifyListeners();
      },
    );
    listen(_packagesRepository.watchByGym(gymId), (documents) {
      packages
        ..clear()
        ..addAll(documents.map(packageFromDocument));
      notifyListeners();
    });
    listen(
      currentRole == UserRole.coach
          ? _schedulesRepository.watchForCoach(gymId, uid)
          : _schedulesRepository.watchByGym(gymId),
      (documents) {
        _scheduleDocuments = documents;
        _refreshSessionNames();
        notifyListeners();
      },
    );
    listen(
      currentRole == UserRole.coach
          ? _workoutProgramsRepository.watchForCoach(gymId, uid)
          : _workoutProgramsRepository.watchByGym(gymId),
      (documents) {
        templates
          ..clear()
          ..addAll(documents.map(workoutFromDocument));
        notifyListeners();
      },
    );
    listen(
      currentRole == UserRole.coach
          ? _commissionsRepository.watchForCoach(gymId, uid)
          : _commissionsRepository.watchByGym(gymId),
      (documents) {
        commissions
          ..clear()
          ..addAll(documents.map(commissionFromDocument));
        notifyListeners();
      },
    );
    if (currentRole == UserRole.admin) {
      listen(_paymentsRepository.watchByGym(gymId), (documents) {
        payments
          ..clear()
          ..addAll(documents.map(paymentFromDocument));
        notifyListeners();
      });
      listen(_subscriptionPaymentsRepository.watchForGym(gymId), (documents) {
        subscriptionPayments
          ..clear()
          ..addAll(documents.map(subscriptionPaymentFromDocument));
        notifyListeners();
      });
    }
  }

  void _refreshSessionNames() {
    sessions = _scheduleDocuments.map((schedule) {
      final clientName = clients
          .where((client) => client.id == schedule.clientId)
          .map((client) => client.name)
          .firstOrNull;
      return sessionFromDocument(schedule, clientName: clientName ?? '');
    }).toList();
  }

  void _syncProgressStreams(
    List<AtlasClientDocument> documents,
    String gymId,
  ) {
    final liveIds = documents.map((doc) => doc.id).toSet();
    for (final id in _progressSubscriptions.keys.toList()) {
      if (!liveIds.contains(id)) {
        unawaited(_progressSubscriptions.remove(id)?.cancel());
      }
    }
    for (final document in documents) {
      if (_progressSubscriptions.containsKey(document.id)) continue;
      _progressSubscriptions[document.id] =
          _clientProgressRepository.watchForClient(document.id, gymId).listen(
        (entries) {
          final index =
              clients.indexWhere((client) => client.id == document.id);
          if (index == -1) return;
          clients[index] = clients[index].copyWith(
            weightHistory: entries
                .map((entry) => WeightLog(
                      date: entry.date,
                      weightKg: entry.weight.toDouble(),
                    ))
                .toList(),
          );
          notifyListeners();
        },
        onError: (Object error) =>
            debugPrint('Client progress stream failed: $error'),
      );
    }
  }

  Future<void> _cancelDataSubscriptions() async {
    final cancellations = <Future<void>>[
      for (final subscription in _dataSubscriptions) subscription.cancel(),
      for (final subscription in _progressSubscriptions.values)
        subscription.cancel(),
    ];
    _dataSubscriptions.clear();
    _progressSubscriptions.clear();
    await Future.wait(cancellations);
  }

  void _clearGymData() {
    registeredGyms = [];
    subscriptionPayments.clear();
    currentUserDocument = null;
    coaches.clear();
    packages.clear();
    payments.clear();
    commissions.clear();
    clients.clear();
    templates.clear();
    sessions.clear();
    _scheduleDocuments = [];
  }

  Future<bool> login(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: AtlasValidators.normalizeEmail(email),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AtlasAppException('Incorrect email or password',
            code: 'user-not-found');
      }
      final profile = await _usersRepository.get(user.uid);
      if (profile == null) {
        await _auth.signOut();
        throw const AtlasAppException(
          'Account profile was not found. Please contact your administrator.',
          code: 'user-not-found',
        );
      }
      if (!profile.isActive) {
        await _auth.signOut();
        throw const AtlasAppException('This account has been deactivated',
            code: 'user-disabled');
      }
      if (profile.role != 'admin' && profile.role != 'coach') {
        await _auth.signOut();
        throw const AtlasAppException(
          "You don't have permission to access this app.",
          code: 'permission-denied',
        );
      }
      final gym = await _gymsRepository.get(profile.gymId);
      if (gym == null) {
        await _auth.signOut();
        throw const AtlasAppException(
          'Gym record could not be loaded. Please contact support.',
          code: 'not-found',
        );
      }
      await _activateSession(user, profile, gym);
      return true;
    } on AtlasAppException {
      rethrow;
    } on FirebaseAuthException catch (error, stack) {
      throw AtlasAppException(
        FirebaseErrorMapper.map(error, stackTrace: stack),
        code: error.code,
      );
    } on FirebaseException catch (error, stack) {
      throw AtlasAppException(
        FirebaseErrorMapper.map(error, stackTrace: stack),
        code: error.code,
      );
    }
  }

  Future<bool> changeCurrentAccountPassword({
    String? currentPassword,
    required String newPassword,
  }) async {
    final accountId = currentAccountId;
    if (accountId == null || newPassword.trim().length < 8) return false;

    final authUser = _auth.currentUser;
    final profile = currentUserDocument;
    if (authUser == null || profile == null || authUser.uid != accountId) {
      return false;
    }
    final requiredChange = passwordChangeRequired;
    try {
      if (!requiredChange) {
        if (currentPassword == null || authUser.email == null) return false;
        final credential = EmailAuthProvider.credential(
          email: authUser.email!,
          password: currentPassword,
        );
        await authUser.reauthenticateWithCredential(credential);
      }
      await authUser.updatePassword(newPassword);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'wrong-password' ||
          error.code == 'invalid-credential') {
        return false;
      }
      throw StateError(
          error.message ?? 'Firebase Auth could not update the password.');
    }
    final updatedProfile = AtlasUserDocument(
      id: profile.id,
      name: profile.name,
      email: profile.email,
      phone: profile.phone,
      role: profile.role,
      gymId: profile.gymId,
      isActive: profile.isActive,
      commissionRate: profile.commissionRate,
      photoUrl: profile.photoUrl,
      createdAt: profile.createdAt,
      appData: {...profile.appData, 'passwordChangeRequired': false},
    );
    await _usersRepository.update(updatedProfile);
    currentUserDocument = updatedProfile;
    authSessionRevision++;
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    if (isLoggingOut) return;
    isLoggingOut = true;
    notifyListeners();
    try {
      try {
        await _cancelDataSubscriptions();
      } finally {
        try {
          await _auth.signOut();
        } finally {
          if (_auth.currentUser == null) {
            _clearGymData();
            isLoggedIn = false;
            currentRole = null;
            currentGymId = null;
            trialWelcomeGymId = null;
            currentAccountId = null;
            currentCoachId = '';
            authSessionRevision++;
          }
        }
      }
    } finally {
      isLoggingOut = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    unawaited(_cancelDataSubscriptions());
    super.dispose();
  }
}
