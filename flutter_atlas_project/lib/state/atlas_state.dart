import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../firebase_firestore.dart';
import '../data/firestore_atlas_mappers.dart';
import '../data/repositories/client_package_history_repository.dart';
import '../data/repositories/client_progress_repository.dart';
import '../data/repositories/clients_repository.dart';
import '../data/repositories/commissions_repository.dart';
import '../data/repositories/gyms_repository.dart';
import '../data/repositories/packages_repository.dart';
import '../data/repositories/payments_repository.dart';
import '../data/repositories/schedules_repository.dart';
import '../data/repositories/subscription_payments_repository.dart';
import '../data/repositories/users_repository.dart';
import '../data/repositories/workout_programs_repository.dart';
import '../data/subscription_plan.dart';
import '../models/atlas_models.dart';
import '../models/firestore_models.dart';
import '../models/gym_account.dart';
import '../models/subscription_payment.dart';
import '../utils/firebase_error_mapper.dart';
import '../utils/validators.dart';

DateTime _addOneMonth(DateTime date) {
  final firstOfNextMonth = DateTime(date.year, date.month + 1);
  final lastDay = DateTime(
    firstOfNextMonth.year,
    firstOfNextMonth.month + 1,
    0,
  ).day;
  return DateTime(
    firstOfNextMonth.year,
    firstOfNextMonth.month,
    date.day.clamp(1, lastDay).toInt(),
    date.hour,
    date.minute,
    date.second,
    date.millisecond,
    date.microsecond,
  );
}

GymRecord _applySuccessfulPayment(
  GymRecord gym,
  SubscriptionPaymentRecord payment,
  DateTime now,
) {
  final currentExpiration = gym.expirationDate ?? gym.nextBillingDate;
  final hasUnexpiredPaidEntitlement =
      gym.subscriptionStatus == SubscriptionStatus.active &&
          (currentExpiration == null || now.isBefore(currentExpiration));
  final renewalBase = hasUnexpiredPaidEntitlement && currentExpiration != null
      ? currentExpiration
      : now;
  final nextBillingDate = _addOneMonth(renewalBase);
  return gym.copyWith(
    subscriptionStatus: SubscriptionStatus.active,
    subscriptionId: payment.subscriptionId,
    subscriptionPlanId: payment.planId,
    subscriptionStartDate:
        hasUnexpiredPaidEntitlement ? gym.subscriptionStartDate ?? now : now,
    nextBillingDate: nextBillingDate,
    expirationDate: nextBillingDate,
  );
}

class AtlasState extends ChangeNotifier {
  AtlasState({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? atlasFirestoreInstance(),
        _usersRepository =
            UsersRepository(firestore: firestore ?? atlasFirestoreInstance()),
        _gymsRepository =
            GymsRepository(firestore: firestore ?? atlasFirestoreInstance()),
        _clientsRepository =
            ClientsRepository(firestore: firestore ?? atlasFirestoreInstance()),
        _packagesRepository = PackagesRepository(
            firestore: firestore ?? atlasFirestoreInstance()),
        _schedulesRepository = SchedulesRepository(
            firestore: firestore ?? atlasFirestoreInstance()),
        _workoutProgramsRepository = WorkoutProgramsRepository(
            firestore: firestore ?? atlasFirestoreInstance()),
        _clientProgressRepository = ClientProgressRepository(
            firestore: firestore ?? atlasFirestoreInstance()),
        _paymentsRepository = PaymentsRepository(
            firestore: firestore ?? atlasFirestoreInstance()),
        _commissionsRepository = CommissionsRepository(
            firestore: firestore ?? atlasFirestoreInstance()),
        _subscriptionPaymentsRepository = SubscriptionPaymentsRepository(
            firestore: firestore ?? atlasFirestoreInstance()),
        _packageHistoryRepository = ClientPackageHistoryRepository(
            firestore: firestore ?? atlasFirestoreInstance());

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final UsersRepository _usersRepository;
  final GymsRepository _gymsRepository;
  final ClientsRepository _clientsRepository;
  final PackagesRepository _packagesRepository;
  final SchedulesRepository _schedulesRepository;
  final WorkoutProgramsRepository _workoutProgramsRepository;
  final ClientProgressRepository _clientProgressRepository;
  final PaymentsRepository _paymentsRepository;
  final CommissionsRepository _commissionsRepository;
  final SubscriptionPaymentsRepository _subscriptionPaymentsRepository;
  final ClientPackageHistoryRepository _packageHistoryRepository;
  final List<StreamSubscription<dynamic>> _dataSubscriptions = [];
  final Map<String, StreamSubscription<List<ClientProgressDocument>>>
      _progressSubscriptions = {};

  List<GymRecord> registeredGyms = [];
  List<SubscriptionPaymentRecord> subscriptionPayments = [];
  AtlasUserDocument? currentUserDocument;
  bool isInitialized = false;
  String? currentGymId;
  String? trialWelcomeGymId;

  ThemeMode themeMode = ThemeMode.system;
  bool isKg = true;
  int bufferMinutes = 15;
  int maxDailySessions = 8;

  // Authentication & Role
  bool isLoggedIn = false;
  UserRole? currentRole;
  String currentCoachId = 'coach_alex';
  String? currentAccountId;
  int authSessionRevision = 0;

  bool get passwordChangeRequired {
    return currentUserDocument?.appData['passwordChangeRequired'] as bool? ??
        false;
  }

  bool get hasCurrentAccount => currentAccountId != null;

  // Live data is filled from the active gym's Firestore snapshots.
  final List<Coach> coaches = [];
  final List<SessionPackage> packages = [];
  final List<PaymentRecord> payments = [];
  final List<CommissionRecord> commissions = [];
  // Clients Database
  final List<Client> clients = [];

  // Workout Sessions
  final List<WorkoutTemplate> templates = [];
  List<CoachingSession> sessions = [];

  Future<void> initialize() async {
    if (isInitialized) return;
    isInitialized = true;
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
        unawaited(_logout());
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

  List<AtlasScheduleDocument> _scheduleDocuments = [];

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
    for (final subscription in _dataSubscriptions) {
      await subscription.cancel();
    }
    _dataSubscriptions.clear();
    for (final subscription in _progressSubscriptions.values) {
      await subscription.cancel();
    }
    _progressSubscriptions.clear();
  }

  void _clearGymData() {
    registeredGyms.clear();
    subscriptionPayments.clear();
    currentUserDocument = null;
    coaches.clear();
    packages.clear();
    payments.clear();
    commissions.clear();
    clients.clear();
    templates.clear();
    sessions.clear();
    _scheduleDocuments.clear();
  }

  SubscriptionStatus subscriptionStatusFor(
    String gymId, {
    DateTime? now,
  }) {
    final gym = registeredGyms.firstWhere(
      (item) => item.gymId == gymId,
      orElse: () => throw ArgumentError.value(gymId, 'gymId', 'Unknown gym'),
    );
    final currentTime = now ?? DateTime.now();
    final paidExpiration = gym.expirationDate ?? gym.nextBillingDate;
    if (gym.subscriptionStatus == SubscriptionStatus.active &&
        paidExpiration != null &&
        !currentTime.isBefore(paidExpiration)) {
      return SubscriptionStatus.expired;
    }
    if ((gym.subscriptionStatus == SubscriptionStatus.freeTrial ||
            gym.subscriptionStatus == SubscriptionStatus.paymentPending) &&
        !currentTime.isBefore(gym.trialEndDate)) {
      return SubscriptionStatus.expired;
    }
    return gym.subscriptionStatus;
  }

  bool gymHasFullAccess(String gymId, {DateTime? now}) {
    final gym = registeredGyms.firstWhere(
      (item) => item.gymId == gymId,
      orElse: () => throw ArgumentError.value(gymId, 'gymId', 'Unknown gym'),
    );
    final currentTime = now ?? DateTime.now();
    final status = subscriptionStatusFor(gymId, now: currentTime);
    if (status == SubscriptionStatus.active) return true;
    return (status == SubscriptionStatus.freeTrial ||
            status == SubscriptionStatus.paymentPending) &&
        !currentTime.isBefore(gym.trialStartDate) &&
        currentTime.isBefore(gym.trialEndDate);
  }

  Duration trialRemainingFor(String gymId, {DateTime? now}) {
    final gym = registeredGyms.firstWhere(
      (item) => item.gymId == gymId,
      orElse: () => throw ArgumentError.value(gymId, 'gymId', 'Unknown gym'),
    );
    final remaining = gym.trialEndDate.difference(now ?? DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  Future<void> refreshSubscriptionStatuses({DateTime? now}) async {
    final currentTime = now ?? DateTime.now();
    var changed = false;
    final updatedGyms = registeredGyms.map((gym) {
      final paidExpiration = gym.expirationDate ?? gym.nextBillingDate;
      final paidSubscriptionExpired =
          gym.subscriptionStatus == SubscriptionStatus.active &&
              paidExpiration != null &&
              !currentTime.isBefore(paidExpiration);
      final trialExpired = (gym.subscriptionStatus ==
                  SubscriptionStatus.freeTrial ||
              gym.subscriptionStatus == SubscriptionStatus.paymentPending) &&
          !currentTime.isBefore(gym.trialEndDate);
      if (trialExpired || paidSubscriptionExpired) {
        changed = true;
        return gym.copyWith(subscriptionStatus: SubscriptionStatus.expired);
      }
      return gym;
    }).toList();
    if (!changed) return;
    registeredGyms = updatedGyms;
    for (final gym in updatedGyms) {
      final wasExpired = gym.subscriptionStatus == SubscriptionStatus.expired;
      if (wasExpired) {
        await _gymsRepository.update(gymToDocument(gym));
      }
    }
    notifyListeners();
  }

  Future<void> registerGymOwner({
    required String gymName,
    required String gymEmail,
    required String gymContactNumber,
    required String gymAddress,
    String? gymType,
    String? gymLogoPath,
    required String ownerName,
    required String ownerEmail,
    String? ownerUsername,
    required String ownerContactNumber,
    required String password,
  }) async {
    if (!isInitialized) {
      throw StateError('Registration data has not been initialized.');
    }
    final normalizedEmail = ownerEmail.trim().toLowerCase();
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw StateError('Firebase did not return the new user.');
      }
      final now = DateTime.now();
      final gymId = _firestore.collection('gyms').doc().id;
      final gymDoc = AtlasGymDocument(
        id: gymId,
        name: gymName.trim(),
        ownerUid: user.uid,
        subscriptionPlan: AtlasMonthlyPlan.id,
        subscriptionStatus: 'trial',
        trialStartedAt: now,
        trialEndsAt: now.add(const Duration(days: 7)),
        appData: {
          'gymEmail': gymEmail.trim(),
          'contactNumber': gymContactNumber.trim(),
          'address': gymAddress.trim(),
          'gymType': gymType?.trim().isEmpty ?? true ? null : gymType?.trim(),
        },
      );
      final userDoc = AtlasUserDocument(
        id: user.uid,
        name: ownerName.trim(),
        email: normalizedEmail,
        phone: ownerContactNumber.trim(),
        role: 'admin',
        gymId: gymId,
        isActive: true,
        photoUrl: null,
        appData: {
          if (ownerUsername?.trim().isNotEmpty ?? false)
            'username': ownerUsername!.trim(),
        },
      );
      final batch = _firestore.batch();
      batch.set(_firestore.collection('gyms').doc(gymId), {
        ...gymDoc.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(_firestore.collection('users').doc(user.uid), {
        ...userDoc.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      try {
        await batch.commit();
      } on FirebaseException catch (error, stack) {
        try {
          await user.delete();
        } on FirebaseAuthException catch (cleanupError, cleanupStack) {
          debugPrint(
              'Failed to remove orphaned owner auth user: $cleanupError');
          debugPrint('$cleanupStack');
          await _auth.signOut();
        }
        throw AtlasAppException(
          FirebaseErrorMapper.map(error, stackTrace: stack),
          code: error.code,
        );
      }
      final gymRecord = gymFromDocument(gymDoc);
      registeredGyms = [gymRecord];
      await _activateSession(
        user,
        userDoc,
        gymDoc,
        showTrialWelcome: true,
      );
      // Firebase Storage is disabled; the selected logo remains local-only.
    } on FirebaseAuthException catch (error, stack) {
      throw AtlasAppException(
        FirebaseErrorMapper.map(error, stackTrace: stack),
        code: error.code,
        field: error.code == 'email-already-in-use' ? 'email' : null,
      );
    } on FirebaseException catch (error, stack) {
      throw AtlasAppException(
        FirebaseErrorMapper.map(error, stackTrace: stack),
        code: error.code,
      );
    }
  }

  Future<SubscriptionPaymentRecord> recordSubscriptionPayment({
    required String gymId,
    required SubscriptionPaymentMethod method,
    required SubscriptionPaymentStatus outcome,
    String? bankReference,
    String? proofPath,
  }) async {
    if (!isInitialized) {
      throw StateError('Registration data has not been initialized.');
    }
    if (!isLoggedIn || currentRole != UserRole.admin || currentGymId != gymId) {
      throw StateError(
          'Only the signed-in gym administrator can submit payment.');
    }
    if (method == SubscriptionPaymentMethod.bankTransfer &&
        (bankReference == null || bankReference.trim().isEmpty)) {
      throw ArgumentError('Enter the bank transfer reference number.');
    }
    final gym = registeredGyms.firstWhere(
      (item) => item.gymId == gymId,
      orElse: () => throw ArgumentError.value(gymId, 'gymId', 'Unknown gym'),
    );
    final now = DateTime.now();
    final transactionId = 'txn_${now.microsecondsSinceEpoch}';
    final payment = SubscriptionPaymentRecord(
      transactionId: transactionId,
      gymId: gymId,
      subscriptionId: gym.subscriptionId ?? 'subscription_$gymId',
      planId: AtlasMonthlyPlan.id,
      amount: AtlasMonthlyPlan.price,
      paymentMethod: method,
      paymentStatus: outcome,
      referenceNumber:
          'ATLAS-${now.microsecondsSinceEpoch.toRadixString(36).toUpperCase()}',
      createdAt: now,
      bankReference:
          bankReference?.trim().isEmpty ?? true ? null : bankReference!.trim(),
      proofPath: proofPath,
    );
    final payments = [...subscriptionPayments, payment];
    final gyms = registeredGyms.map((item) {
      if (item.gymId != gymId) return item;
      return switch (outcome) {
        SubscriptionPaymentStatus.successful => _applySuccessfulPayment(
            item,
            payment,
            now,
          ),
        SubscriptionPaymentStatus.pending =>
          item.subscriptionStatus == SubscriptionStatus.active
              ? item
              : item.copyWith(
                  subscriptionStatus: SubscriptionStatus.paymentPending,
                ),
        SubscriptionPaymentStatus.failed ||
        SubscriptionPaymentStatus.cancelled =>
          item,
      };
    }).toList();
    await _subscriptionPaymentsRepository.create(
      gymId,
      subscriptionPaymentToDocument(payment),
    );
    for (final updatedGym in gyms.where((item) => item.gymId == gymId)) {
      await _gymsRepository.update(gymToDocument(updatedGym));
    }
    registeredGyms = gyms;
    subscriptionPayments = payments;
    notifyListeners();
    return payment;
  }

  // --- Calculated Statistics & Real Metrics (Zero Hardcoding) ---
  int get totalCoaches => coaches.length;
  int get activeCoachesCount => coaches.where((c) => c.isActive).length;
  int get archivedCoachesCount => coaches.where((c) => !c.isActive).length;

  int get totalClients => clients.length;
  int get activeClientsCount => clients.where((c) => c.isActive).length;
  int get archivedClientsCount => clients.where((c) => !c.isActive).length;
  int get lowSessionClientsCount =>
      clients.where((c) => c.isActive && c.isLowOnSessions).length;
  List<Client> get lowSessionClients =>
      clients.where((c) => c.isActive && c.isLowOnSessions).toList();

  int get totalCoachingSessionsCount => sessions.length;
  int get completedSessionsCount =>
      sessions.where((s) => s.status == SessionStatus.completed).length;
  int get totalRemainingClientSessions => clients
      .where((c) => c.isActive)
      .fold(0, (total, c) => total + c.remainingSessions);

  double get totalRecordedRevenue => payments
      .where((p) => p.status == PaymentStatus.paid)
      .fold(0.0, (total, p) => total + p.amount);

  double get pendingPayments => payments
      .where((p) => p.status == PaymentStatus.pending)
      .fold(0.0, (total, p) => total + p.amount);

  double get totalCoachCommissions =>
      commissions.fold(0.0, (total, c) => total + c.commissionAmount);

  double get approvedCommissions => commissions
      .where((c) => c.status == CommissionStatus.approved)
      .fold(0.0, (total, c) => total + c.commissionAmount);

  double get pendingCommissions => commissions
      .where((c) => c.status == CommissionStatus.pending)
      .fold(0.0, (total, c) => total + c.commissionAmount);

  double get paidCommissions => commissions
      .where((c) => c.status == CommissionStatus.paid)
      .fold(0.0, (total, c) => total + c.commissionAmount);

  double get gymRevenueShare => totalRecordedRevenue - totalCoachCommissions;

  // Active Coach Helper
  Coach get activeCoach => coaches.firstWhere(
        (c) => c.id == currentCoachId,
        orElse: () =>
            coaches.firstOrNull ??
            Coach(
              id: currentAccountId ?? '',
              name: currentUserDocument?.name ?? 'Coach',
              email: currentUserDocument?.email ?? '',
              phone: currentUserDocument?.phone ?? '',
              specialty: 'Personal Trainer',
              joinedDate: currentUserDocument?.createdAt ?? DateTime.now(),
            ),
      );

  String get coachName => activeCoach.name;
  String get coachSpecialty => activeCoach.specialty;
  String? get coachAvatarUrl => activeCoach.avatarUrl;
  List<String> get certifications => activeCoach.certifications;

  int get weeklySessionsCount {
    final now = DateTime.now();
    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - DateTime.monday));
    final weekEnd = weekStart.add(const Duration(days: 7));
    return sessions
        .where((session) =>
            session.coachId == currentCoachId &&
            !session.date.isBefore(weekStart) &&
            session.date.isBefore(weekEnd) &&
            session.status != SessionStatus.cancelled)
        .length;
  }

  int get adherenceRate {
    final coachSessions = sessions
        .where((session) =>
            session.coachId == currentCoachId &&
            session.status != SessionStatus.cancelled)
        .toList();
    if (coachSessions.isEmpty) return 0;
    final completedCount = coachSessions
        .where((session) => session.status == SessionStatus.completed)
        .length;
    return (completedCount * 100 / coachSessions.length).round();
  }

  int get totalHoursCoached =>
      sessions
          .where((session) =>
              session.coachId == currentCoachId &&
              session.status == SessionStatus.completed)
          .fold<int>(0, (total, session) => total + session.durationMinutes) ~/
      60;

  // Coach-specific metrics for the current logged-in coach
  int get currentCoachClientsCount =>
      clients.where((c) => c.isActive && c.coachId == currentCoachId).length;

  int get currentCoachCompletedSessions => sessions
      .where((s) =>
          s.coachId == currentCoachId && s.status == SessionStatus.completed)
      .length;

  double get currentCoachTotalEarned => commissions
      .where((c) => c.coachId == currentCoachId)
      .fold(0.0, (total, c) => total + c.commissionAmount);

  double get currentCoachPendingPayout => commissions
      .where((c) =>
          c.coachId == currentCoachId && c.status == CommissionStatus.pending)
      .fold(0.0, (total, c) => total + c.commissionAmount);

  // --- Firebase authentication ---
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

  void logout() => unawaited(_logout());

  Future<void> _logout() async {
    await _cancelDataSubscriptions();
    try {
      await _auth.signOut();
    } finally {
      _clearGymData();
      isLoggedIn = false;
      currentRole = null;
      currentGymId = null;
      trialWelcomeGymId = null;
      currentAccountId = null;
      currentCoachId = '';
      authSessionRevision++;
      notifyListeners();
    }
  }

  void dismissTrialWelcome() {
    if (trialWelcomeGymId == null) return;
    trialWelcomeGymId = null;
    notifyListeners();
  }

  void setCoachId(String coachId) {
    currentCoachId = coachId;
    notifyListeners();
  }

  // --- Preferences ---
  void toggleTheme(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
  }

  void toggleUnits() {
    isKg = !isKg;
    notifyListeners();
  }

  // --- Admin Coach Actions ---
  Future<bool> addCoach(
    Coach coach, {
    required String temporaryPassword,
  }) async {
    final gymId = currentGymId;
    final normalizedEmail = coach.email.trim().toLowerCase();
    if (!isLoggedIn ||
        currentRole != UserRole.admin ||
        gymId == null ||
        coach.name.trim().isEmpty ||
        normalizedEmail.isEmpty ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalizedEmail) ||
        temporaryPassword.trim().length < 8 ||
        coaches.any(
          (existing) =>
              existing.email.toLowerCase() == normalizedEmail ||
              existing.id == coach.id,
        )) {
      return false;
    }

    try {
      // Use a second Firebase app because creating a coach in the primary Auth
      // instance would replace the administrator's signed-in account.
      final secondary =
          Firebase.apps.where((app) => app.name == 'secondary').firstOrNull ??
              await Firebase.initializeApp(
                name: 'secondary',
                options: Firebase.app().options,
              );
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondary);
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: temporaryPassword,
      );
      final uid = credential.user?.uid;
      if (uid == null) {
        throw StateError('Firebase did not return a coach user.');
      }
      await secondaryAuth.signOut();
      final persistedCoach = coach.copyWith(id: uid, email: normalizedEmail);
      final coachDocument = coachToUserDocument(
        coach: persistedCoach,
        gymId: gymId,
        uid: uid,
        passwordChangeRequired: true,
      );
      try {
        await _usersRepository.create(coachDocument);
      } on FirebaseException catch (firstError, firstStack) {
        debugPrint('Coach profile write failed; retrying once: $firstError');
        debugPrint('$firstStack');
        try {
          await _usersRepository.create(coachDocument);
        } on FirebaseException catch (retryError, retryStack) {
          debugPrint('Coach profile retry failed: $retryError');
          debugPrint('$retryStack');
          throw AtlasAppException(
            'The coach sign-in was created, but the coach profile could not be saved. '
            'The coach cannot sign in yet. Contact support with error code ${retryError.code}.',
            code: retryError.code,
          );
        }
      }
    } on FirebaseAuthException catch (error, stack) {
      if (error.code == 'email-already-in-use') {
        FirebaseErrorMapper.map(error, stackTrace: stack);
        return false;
      }
      throw AtlasAppException(
        FirebaseErrorMapper.map(error, stackTrace: stack),
        code: error.code,
      );
    }
    notifyListeners();
    return true;
  }

  Future<void> toggleCoachActive(String coachId) async {
    final index = coaches.indexWhere((c) => c.id == coachId);
    if (index != -1) {
      final current = coaches[index];
      final profile = await _usersRepository.get(coachId);
      if (profile == null) return;
      final updated = AtlasUserDocument(
        id: profile.id,
        name: profile.name,
        email: profile.email,
        phone: profile.phone,
        role: profile.role,
        gymId: profile.gymId,
        isActive: !current.isActive,
        commissionRate: profile.commissionRate,
        photoUrl: profile.photoUrl,
        createdAt: profile.createdAt,
        appData: profile.appData,
      );
      await _usersRepository.update(updated);
      coaches[index] = current.copyWith(isActive: updated.isActive);
      notifyListeners();
    }
  }

  Future<void> updateAdminCoachDetails({
    required String coachId,
    required String name,
    required String phone,
    required String specialty,
    required double commissionRate,
  }) async {
    if (currentRole != UserRole.admin || currentGymId == null) {
      throw StateError('Only a gym administrator can edit coach details.');
    }
    final nameError = AtlasValidators.fullName(name);
    final phoneError = AtlasValidators.phone(phone);
    if (nameError != null || phoneError != null || commissionRate < 0) {
      throw ArgumentError(
        nameError ?? phoneError ?? 'Enter a valid commission rate.',
      );
    }
    final index = coaches.indexWhere((item) => item.id == coachId);
    if (index < 0) throw StateError('The coach profile could not be found.');
    final profile = await _usersRepository.get(coachId);
    if (profile == null ||
        profile.gymId != currentGymId ||
        profile.role != 'coach') {
      throw StateError('The coach profile could not be found in this gym.');
    }
    final current = coaches[index];
    final updated = current.copyWith(
      name: name.trim(),
      phone: phone.trim(),
      specialty: specialty.trim(),
      commissionRate: commissionRate,
    );
    final updatedProfile = AtlasUserDocument(
      id: profile.id,
      name: updated.name,
      email: profile.email,
      phone: updated.phone,
      role: profile.role,
      gymId: profile.gymId,
      isActive: profile.isActive,
      commissionRate: updated.commissionRate,
      photoUrl: profile.photoUrl,
      createdAt: profile.createdAt,
      appData: {
        ...profile.appData,
        'coachSpecialty': updated.specialty,
        'commissionType': updated.commissionType.name,
      },
    );
    await _usersRepository.update(updatedProfile);
    coaches[index] = updated;
    notifyListeners();
  }

  Future<void> updateAdminProfile({
    required String name,
    required String phone,
  }) async {
    final profile = currentUserDocument;
    if (currentRole != UserRole.admin || profile == null) {
      throw StateError(
          'Only a signed-in gym administrator can edit this profile.');
    }
    final nameError = AtlasValidators.fullName(name);
    final phoneError = AtlasValidators.phone(phone);
    if (nameError != null || phoneError != null) {
      throw ArgumentError(nameError ?? phoneError);
    }
    final updated = AtlasUserDocument(
      id: profile.id,
      name: name.trim(),
      email: profile.email.trim().toLowerCase(),
      phone: phone.trim(),
      role: profile.role,
      gymId: profile.gymId,
      isActive: profile.isActive,
      commissionRate: profile.commissionRate,
      photoUrl: profile.photoUrl,
      createdAt: profile.createdAt,
      appData: profile.appData,
    );
    await _usersRepository.update(updated);
    currentUserDocument = updated;
    notifyListeners();
  }

  // --- Admin Client & Package Actions ---
  Future<void> reassignClient(String clientId, String newCoachId) async {
    _requireAdminClientAccess();
    if (!coaches.any((coach) => coach.id == newCoachId && coach.isActive)) {
      throw ArgumentError.value(
        newCoachId,
        'newCoachId',
        'Unknown active coach',
      );
    }
    final index = clients.indexWhere((c) => c.id == clientId);
    if (index == -1) {
      throw ArgumentError.value(clientId, 'clientId', 'Unknown client');
    }
    final updatedClient = clients[index].copyWith(coachId: newCoachId);
    await _clientsRepository.update(
      clientToDocument(updatedClient, currentGymId!),
    );
    clients[index] = updatedClient;
    notifyListeners();
  }

  Future<void> updateClient(Client updatedClient) async {
    _requireAdminClientAccess();
    final nameError = AtlasValidators.fullName(updatedClient.name);
    final emailError = AtlasValidators.email(updatedClient.email);
    final phoneError = AtlasValidators.phone(updatedClient.phone);
    if (nameError != null ||
        emailError != null ||
        phoneError != null ||
        updatedClient.age < 0 ||
        updatedClient.weightKg < 0) {
      throw ArgumentError(
        nameError ?? emailError ?? phoneError ?? 'Enter valid client details.',
      );
    }
    final index = clients.indexWhere((client) => client.id == updatedClient.id);
    if (index == -1) {
      throw ArgumentError.value(
        updatedClient.id,
        'clientId',
        'Unknown client',
      );
    }
    final duplicate = await _clientsRepository.duplicateContact(
      gymId: currentGymId!,
      email: AtlasValidators.normalizeEmail(updatedClient.email),
      phone: updatedClient.phone.trim(),
      excludeClientId: updatedClient.id,
    );
    if (duplicate == 'email') {
      throw const AtlasAppException('This email is already taken',
          field: 'email');
    }
    if (duplicate == 'phone') {
      throw const AtlasAppException(
        'A client with this phone number already exists',
        field: 'phone',
      );
    }
    final knownLogs = clients[index]
        .weightHistory
        .map((log) => '${log.date.microsecondsSinceEpoch}:${log.weightKg}')
        .toSet();
    for (final log in updatedClient.weightHistory) {
      final signature = '${log.date.microsecondsSinceEpoch}:${log.weightKg}';
      if (knownLogs.contains(signature)) continue;
      await _clientProgressRepository.create(
        updatedClient.id,
        ClientProgressDocument(
          id: '',
          gymId: currentGymId!,
          date: log.date,
          weight: log.weightKg,
          recordedBy: currentAccountId!,
        ),
      );
    }
    await _clientsRepository.update(
      clientToDocument(updatedClient, currentGymId!),
    );
    clients[index] = updatedClient;
    notifyListeners();
  }

  Future<void> setClientActive(String clientId,
      {required bool isActive}) async {
    _requireAdminClientAccess();
    final index = clients.indexWhere((client) => client.id == clientId);
    if (index == -1) {
      throw ArgumentError.value(clientId, 'clientId', 'Unknown client');
    }
    final updatedClient = clients[index].copyWith(isActive: isActive);
    await _clientsRepository.update(
      clientToDocument(updatedClient, currentGymId!),
    );
    clients[index] = updatedClient;
    notifyListeners();
  }

  void _requireAdminClientAccess() {
    if (!isLoggedIn || currentRole != UserRole.admin) {
      throw StateError('Only a signed-in administrator can manage clients.');
    }
  }

  Future<void> addPackage(SessionPackage package) async {
    final gymId = currentGymId;
    if (gymId == null || currentRole != UserRole.admin) {
      throw StateError('Only a gym administrator can manage packages.');
    }
    await _packagesRepository.create(packageToDocument(package, gymId));
  }

  Future<void> togglePackageActive(String packageId) async {
    if (currentRole != UserRole.admin) {
      throw StateError('Only a gym administrator can manage packages.');
    }
    final index = packages.indexWhere((p) => p.id == packageId);
    if (index != -1) {
      final current = packages[index];
      await _packagesRepository.update(
        packageToDocument(
          SessionPackage(
            id: current.id,
            title: current.title,
            totalSessions: current.totalSessions,
            price: current.price,
            description: current.description,
            isActive: !current.isActive,
          ),
          currentGymId!,
        ),
      );
    }
  }

  Future<void> recordPayment(PaymentRecord payment) async {
    if (currentRole != UserRole.admin || currentGymId == null) {
      throw StateError('Only a gym administrator can record payments.');
    }
    final clientIndex = clients.indexWhere((c) => c.id == payment.clientId);
    if (clientIndex == -1) throw StateError('Choose a client in this gym.');
    final client = clients[clientIndex];
    final package =
        packages.where((p) => p.id == payment.packageId).firstOrNull;
    if (package == null) throw StateError('Choose an active package.');
    final coach = coaches.where((c) => c.id == client.coachId).firstOrNull;
    final commissionAmount = coach == null
        ? 0.0
        : coach.commissionType == CommissionType.percentage
            ? payment.amount * coach.commissionRate
            : coach.commissionRate;
    final paymentDocument = paymentToDocument(
      payment,
      gymId: currentGymId!,
      coachId: client.coachId,
      commissionAmount: commissionAmount,
    );
    final batch = _firestore.batch();
    final paymentRef = _firestore.collection('payments').doc(payment.id);
    batch.set(paymentRef, paymentDocument.toMap());
    if (payment.status == PaymentStatus.paid) {
      final updatedClient = client.copyWith(
        packageId: package.id,
        totalSessionsPurchased:
            client.totalSessionsPurchased + package.totalSessions,
        remainingSessions: client.remainingSessions + package.totalSessions,
        paymentStatus: PaymentStatus.paid,
      );
      final clientData = clientToDocument(updatedClient, currentGymId!).toMap()
        ..remove('createdAt');
      batch.update(_firestore.collection('clients').doc(client.id), clientData);
      final history = ClientPackageHistoryDocument(
        id: _firestore
            .collection('clients')
            .doc(client.id)
            .collection('packageHistory')
            .doc()
            .id,
        gymId: currentGymId!,
        packageId: package.id,
        startDate: payment.date,
        endDate: payment.date.add(const Duration(days: 30)),
        pricePaid: payment.amount,
      );
      clients[clientIndex] = updatedClient;
      await batch.commit();
      await _packageHistoryRepository.create(
        client.id,
        history,
        id: history.id,
      );
    } else {
      await batch.commit();
    }
    notifyListeners();
  }

  // --- Coach Session Completion with Session Deduction & Commission Generation ---
  Future<void> completeSessionAndDeduct(String sessionId) async {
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
    final commissionAmount =
        coachProfile.commissionType == CommissionType.percentage
            ? session.sessionValue * coachProfile.commissionRate
            : coachProfile.commissionRate;
    final scheduleRef = _firestore.collection('schedules').doc(session.id);
    final clientRef = _firestore.collection('clients').doc(session.clientId);
    final commissionRef = _firestore.collection('commissions').doc();
    await _firestore.runTransaction<void>((transaction) async {
      final scheduleSnapshot = await transaction.get(scheduleRef);
      final clientSnapshot = await transaction.get(clientRef);
      if (!scheduleSnapshot.exists || !clientSnapshot.exists) {
        throw StateError('The schedule or client no longer exists.');
      }
      if (scheduleSnapshot.data()?['status'] == 'completed' ||
          scheduleSnapshot.data()?['appStatus'] ==
              SessionStatus.completed.name) {
        return;
      }
      final clientData = clientSnapshot.data()!;
      final sessionsRemaining =
          (clientData['sessionsRemaining'] as num).toInt();
      final completedCount =
          (clientData['completedSessionsCount'] as num?)?.toInt() ?? 0;
      transaction.update(scheduleRef, {
        'status': 'completed',
        'appStatus': SessionStatus.completed.name,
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
    });
    session.status = SessionStatus.completed;
    notifyListeners();
  }

  Future<void> updateCommissionStatus(
    String commissionId,
    CommissionStatus status,
  ) async {
    if (currentRole != UserRole.admin) {
      throw StateError('Only an administrator can approve commission payouts.');
    }
    final index = commissions.indexWhere((c) => c.id == commissionId);
    if (index != -1) {
      final commission = commissions[index];
      commission.status = status;
      if (status == CommissionStatus.paid) commission.paidAt = DateTime.now();
      await _commissionsRepository.update(
        commissionToDocument(commission, gymId: currentGymId!),
      );
    }
  }

  Future<void> approveAllPendingCommissions() async {
    if (currentRole != UserRole.admin) {
      throw StateError('Only an administrator can approve commissions.');
    }
    final pending = commissions
        .where((commission) => commission.status == CommissionStatus.pending)
        .toList();
    for (final commission in pending) {
      commission.status = CommissionStatus.approved;
      await _commissionsRepository.update(
        commissionToDocument(commission, gymId: currentGymId!),
      );
    }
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
    final document = sessionToDocument(session, currentGymId!);
    await _schedulesRepository.create(document, id: document.id);
    if (!sessions.any((item) => item.id == session.id)) {
      sessions.add(session);
      notifyListeners();
    }
  }

  Future<void> addClient(Client client) async {
    if (!isLoggedIn || currentRole != UserRole.admin) {
      throw StateError('Only a signed-in administrator can add a client.');
    }
    if (clients.any((existing) => existing.id == client.id)) {
      throw ArgumentError.value(client.id, 'clientId', 'Client already exists');
    }
    final gymId = currentGymId;
    if (gymId == null) {
      throw StateError('The current gym could not be identified.');
    }
    final nameError = AtlasValidators.fullName(client.name);
    final emailError = AtlasValidators.email(client.email);
    final phoneError = AtlasValidators.phone(client.phone);
    if (nameError != null ||
        emailError != null ||
        phoneError != null ||
        !coaches.any(
          (coach) => coach.id == client.coachId && coach.isActive,
        )) {
      throw ArgumentError(
        nameError ??
            emailError ??
            phoneError ??
            'Select an active coach for this client.',
      );
    }
    final duplicate = await _clientsRepository.duplicateContact(
      gymId: gymId,
      email: AtlasValidators.normalizeEmail(client.email),
      phone: client.phone.trim(),
    );
    if (duplicate == 'email') {
      throw const AtlasAppException(
        'This email is already taken',
        field: 'email',
      );
    }
    if (duplicate == 'phone') {
      throw const AtlasAppException(
        'A client with this phone number already exists',
        field: 'phone',
      );
    }
    final package =
        packages.where((item) => item.id == client.packageId).firstOrNull;
    if (package == null || !package.isActive) {
      throw StateError('Choose an active package for this client.');
    }
    final now = DateTime.now();
    final normalizedClient = client.copyWith(
      email: AtlasValidators.normalizeEmail(client.email),
    );
    final clientDocument = clientToDocument(normalizedClient, gymId);
    final batch = _firestore.batch();
    final clientRef = _firestore.collection('clients').doc(client.id);
    batch.set(clientRef, {
      ...clientDocument.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    final assignedCoach =
        coaches.where((item) => item.id == client.coachId).firstOrNull;
    final commissionAmount = assignedCoach == null
        ? 0.0
        : assignedCoach.commissionType == CommissionType.percentage
            ? package.price * assignedCoach.commissionRate
            : assignedCoach.commissionRate;
    final payment = PaymentRecord(
      id: 'pay_${now.microsecondsSinceEpoch}',
      clientId: client.id,
      clientName: client.name.trim(),
      packageId: package.id,
      packageTitle: package.title,
      amount: package.price,
      status: client.paymentStatus,
      date: now,
    );
    final paymentDocument = paymentToDocument(
      payment,
      gymId: gymId,
      coachId: client.coachId,
      commissionAmount: commissionAmount,
    );
    batch.set(
      _firestore.collection('payments').doc(payment.id),
      paymentDocument.toMap(),
    );
    if (client.paymentStatus == PaymentStatus.paid) {
      final historyRef = clientRef.collection('packageHistory').doc();
      final history = ClientPackageHistoryDocument(
        id: historyRef.id,
        gymId: gymId,
        packageId: package.id,
        startDate: now,
        endDate: now.add(const Duration(days: 30)),
        pricePaid: package.price,
      );
      batch.set(historyRef, history.toMap());
    }
    for (final log in client.weightHistory) {
      final progressRef = clientRef.collection('progress').doc();
      final progress = ClientProgressDocument(
        id: progressRef.id,
        gymId: gymId,
        date: log.date,
        weight: log.weightKg,
        recordedBy: currentAccountId!,
      );
      batch.set(progressRef, progress.toMap());
    }
    await batch.commit();
  }

  Future<void> deleteClient(String clientId) async {
    _requireAdminClientAccess();
    if (!clients.any((client) => client.id == clientId)) {
      throw ArgumentError.value(clientId, 'clientId', 'Unknown client');
    }
    final relatedSessions =
        sessions.where((session) => session.clientId == clientId).toList();
    for (final session in relatedSessions) {
      await _schedulesRepository.delete(session.id);
    }
    await _clientsRepository.delete(clientId);
  }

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

  Future<void> updateCoachProfile({
    required String name,
    required String specialty,
    required String phone,
    String? avatarUrl,
    String? photoBase64,
  }) async {
    if (currentRole != UserRole.coach || currentUserDocument == null) {
      throw StateError('Only a signed-in coach can update this profile.');
    }
    final nameError = AtlasValidators.fullName(name);
    final phoneError = AtlasValidators.phone(phone);
    if (nameError != null || phoneError != null) {
      throw ArgumentError(nameError ?? phoneError);
    }
    final coach = activeCoach;
    final updatedCoach = coach.copyWith(
      name: name.trim(),
      phone: phone.trim(),
      specialty: specialty.trim(),
      avatarUrl: avatarUrl,
      clearAvatarUrl: avatarUrl == null,
      photoBase64: photoBase64,
      clearPhotoBase64: photoBase64 == null,
    );
    final profile = currentUserDocument!;
    final updatedProfile = AtlasUserDocument(
      id: profile.id,
      name: updatedCoach.name,
      email: profile.email,
      phone: updatedCoach.phone,
      role: profile.role,
      gymId: profile.gymId,
      isActive: profile.isActive,
      commissionRate: profile.commissionRate,
      photoUrl: null,
      createdAt: profile.createdAt,
      appData: {
        ...profile.appData,
        'coachSpecialty': updatedCoach.specialty,
        'photoBase64': updatedCoach.photoBase64,
      },
    );
    await _usersRepository.update(updatedProfile);
    currentUserDocument = updatedProfile;
    final index = coaches.indexWhere((c) => c.id == coach.id);
    if (index != -1) coaches[index] = updatedCoach;
    notifyListeners();
  }

  /// Optional demo data seeding. Never called during initialization or sign-up.
  Future<void> seedDemoData() async {
    if (currentRole != UserRole.admin || currentGymId == null) {
      throw StateError('Sign in as a gym administrator to seed demo data.');
    }
    if (packages.isNotEmpty) return;
    const demoPackages = <SessionPackage>[
      SessionPackage(
        id: 'demo_pkg_5',
        title: '5-Session Starter Pack',
        totalSessions: 5,
        price: 450,
        description: 'Introductory training package.',
      ),
      SessionPackage(
        id: 'demo_pkg_10',
        title: '10-Session Core Pack',
        totalSessions: 10,
        price: 800,
        description: 'A periodized training block.',
      ),
    ];
    for (final package in demoPackages) {
      await _packagesRepository.create(
        packageToDocument(package, currentGymId!),
        id: package.id,
      );
    }
  }

  @override
  void dispose() {
    unawaited(_cancelDataSubscriptions());
    super.dispose();
  }
}
