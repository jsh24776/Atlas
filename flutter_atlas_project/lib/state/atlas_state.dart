import 'package:flutter/material.dart';
import '../data/client_roster_repository.dart';
import '../data/mock_registration_repository.dart';
import '../data/password_hasher.dart';
import '../data/subscription_plan.dart';
import '../data/training_repository.dart';
import '../models/atlas_models.dart';
import '../models/gym_account.dart';
import '../models/subscription_payment.dart';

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
  final MockRegistrationRepository _registrationRepository =
      MockRegistrationRepository();
  final ClientRosterRepository _clientRosterRepository =
      ClientRosterRepository();
  final TrainingRepository _trainingRepository = TrainingRepository();
  List<GymRecord> registeredGyms = [];
  List<AtlasAccount> registeredAccounts = [];
  List<SubscriptionPaymentRecord> subscriptionPayments = [];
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
    final accountId = currentAccountId;
    if (accountId == null) return false;
    return registeredAccounts.any(
      (account) =>
          account.userId == accountId && account.passwordChangeRequired,
    );
  }

  bool get hasCurrentAccount => currentAccountId != null;

  // Coaches Database
  final List<Coach> coaches = [
    Coach(
      id: 'coach_alex',
      name: 'Alexander Vance',
      email: 'alexander@atlas-performance.com',
      phone: '+1 (415) 890-4412',
      specialty: 'Head Strength & Biomechanics',
      avatarUrl:
          'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&q=80',
      isActive: true,
      commissionType: CommissionType.percentage,
      commissionRate: 0.40, // 40%
      joinedDate: DateTime(2023, 1, 15),
      certifications: ['NSCA-CSCS', 'USAW Level 2', 'CPR/AED Pro'],
    ),
    Coach(
      id: 'coach_elena',
      name: 'Elena Rostova',
      email: 'elena@atlas-performance.com',
      phone: '+1 (415) 554-1882',
      specialty: 'Olympic Weightlifting & Mobility',
      avatarUrl:
          'https://images.unsplash.com/photo-1517841905240-472988babdf9?auto=format&fit=crop&w=400&q=80',
      isActive: true,
      commissionType: CommissionType.percentage,
      commissionRate: 0.45, // 45%
      joinedDate: DateTime(2023, 4, 10),
      certifications: ['USAW Senior Coach', 'FRC Mobility Spec'],
    ),
    Coach(
      id: 'coach_marcus',
      name: 'Marcus Hayes',
      email: 'marcus.h@atlas-performance.com',
      phone: '+1 (415) 762-1109',
      specialty: 'Powerlifting & Axial Strength',
      avatarUrl:
          'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=400&q=80',
      isActive: true,
      commissionType: CommissionType.fixedPerSession,
      commissionRate: 500.0, // ₱500 per session
      joinedDate: DateTime(2023, 8, 20),
      certifications: ['USAPL Senior Referee', 'CSCS'],
    ),
    Coach(
      id: 'coach_maya',
      name: 'Maya Lin',
      email: 'maya@atlas-performance.com',
      phone: '+1 (415) 302-8819',
      specialty: 'HYROX & Metabolic Conditioning',
      avatarUrl:
          'https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=400&q=80',
      isActive: false, // Archived
      commissionType: CommissionType.percentage,
      commissionRate: 0.38,
      joinedDate: DateTime(2022, 11, 1),
      certifications: ['CrossFit L3', 'Precision Nutrition'],
    ),
  ];

  // Session Packages
  final List<SessionPackage> packages = [
    const SessionPackage(
      id: 'pkg_5',
      title: '5-Session Starter Pack',
      totalSessions: 5,
      price: 450.0,
      isActive: true,
      description:
          'Introductory 1-on-1 assessment, movement screen and foundational programming.',
    ),
    const SessionPackage(
      id: 'pkg_10',
      title: '10-Session Core Pack',
      totalSessions: 10,
      price: 800.0,
      isActive: true,
      description:
          'Dedicated periodized training block with weekly biofeedback reviews.',
    ),
    const SessionPackage(
      id: 'pkg_15',
      title: '15-Session Pro Pack',
      totalSessions: 15,
      price: 1125.0,
      isActive: true,
      description:
          'Comprehensive strength & performance peak protocol with load management.',
    ),
    const SessionPackage(
      id: 'pkg_20',
      title: '20-Session Elite Pack',
      totalSessions: 20,
      price: 1400.0,
      isActive: true,
      description:
          'Full competitive preparation and dedicated biomechanics coaching.',
    ),
  ];

  // Payment Records
  final List<PaymentRecord> payments = [
    PaymentRecord(
      id: 'pay_1',
      clientId: 'c1',
      clientName: 'Marcus Vance',
      packageId: 'pkg_10',
      packageTitle: '10-Session Core Pack',
      amount: 800.0,
      status: PaymentStatus.paid,
      date: DateTime.now().subtract(const Duration(days: 18)),
      paymentMethod: 'Credit Card',
    ),
    PaymentRecord(
      id: 'pay_2',
      clientId: 'c2',
      clientName: 'Elena Rostova',
      packageId: 'pkg_20',
      packageTitle: '20-Session Elite Pack',
      amount: 1400.0,
      status: PaymentStatus.paid,
      date: DateTime.now().subtract(const Duration(days: 25)),
      paymentMethod: 'Bank Wire',
    ),
    PaymentRecord(
      id: 'pay_3',
      clientId: 'c3',
      clientName: 'David Chen',
      packageId: 'pkg_10',
      packageTitle: '10-Session Core Pack',
      amount: 800.0,
      status: PaymentStatus.paid,
      date: DateTime.now().subtract(const Duration(days: 12)),
      paymentMethod: 'Credit Card',
    ),
    PaymentRecord(
      id: 'pay_4',
      clientId: 'c4',
      clientName: 'Sarah Jenkins',
      packageId: 'pkg_5',
      packageTitle: '5-Session Starter Pack',
      amount: 450.0,
      status: PaymentStatus.pending, // Pending renewal payment
      date: DateTime.now().subtract(const Duration(days: 2)),
      paymentMethod: 'Credit Card',
    ),
    PaymentRecord(
      id: 'pay_5',
      clientId: 'c5',
      clientName: 'Liam O’Connor',
      packageId: 'pkg_15',
      packageTitle: '15-Session Pro Pack',
      amount: 1125.0,
      status: PaymentStatus.paid,
      date: DateTime.now().subtract(const Duration(days: 5)),
      paymentMethod: 'Bank Wire',
    ),
  ];

  // Commission Records
  final List<CommissionRecord> commissions = [
    CommissionRecord(
      id: 'comm_1',
      coachId: 'coach_alex',
      coachName: 'Alexander Vance',
      sessionId: 's1',
      clientName: 'Marcus Vance',
      sessionRevenue: 80.0,
      commissionAmount: 32.0, // 40% of 80
      status: CommissionStatus.approved,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
    CommissionRecord(
      id: 'comm_2',
      coachId: 'coach_alex',
      coachName: 'Alexander Vance',
      sessionId: 's2',
      clientName: 'Elena Rostova',
      sessionRevenue: 70.0,
      commissionAmount: 28.0,
      status: CommissionStatus.approved,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
    CommissionRecord(
      id: 'comm_3',
      coachId: 'coach_elena',
      coachName: 'Elena Rostova',
      sessionId: 's3',
      clientName: 'David Chen',
      sessionRevenue: 80.0,
      commissionAmount: 36.0, // 45% of 80
      status: CommissionStatus.pending,
      createdAt: DateTime.now(),
    ),
    CommissionRecord(
      id: 'comm_4',
      coachId: 'coach_marcus',
      coachName: 'Marcus Hayes',
      sessionId: 's_prev',
      clientName: 'Liam O’Connor',
      sessionRevenue: 75.0,
      commissionAmount: 500.0, // Fixed ₱500
      status: CommissionStatus.paid,
      createdAt: DateTime.now().subtract(const Duration(days: 7)),
      paidAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  // Clients Database
  final List<Client> clients = [];

  // Workout Sessions
  final List<WorkoutTemplate> templates = [];
  List<CoachingSession> sessions = [];

  Future<void> initialize() async {
    if (isInitialized) return;
    final data = await _registrationRepository.load();
    final savedClients = await _clientRosterRepository.load();
    clients
      ..clear()
      ..addAll(savedClients ?? const []);
    await _clientRosterRepository.save(clients);
    final trainingData = await _trainingRepository.load();
    if (trainingData != null) {
      templates
        ..clear()
        ..addAll(trainingData.workouts);
      sessions
        ..clear()
        ..addAll(trainingData.sessions);
    }
    registeredGyms = data.gyms;
    registeredAccounts = data.accounts;
    subscriptionPayments = data.payments;
    if (!registeredGyms.any((gym) => gym.gymId == 'demo_gym')) {
      final now = DateTime.now();
      registeredGyms = [
        ...registeredGyms,
        GymRecord(
          gymId: 'demo_gym',
          gymName: 'Atlas Demo Gym',
          gymEmail: 'admin@atlas-gym.com',
          contactNumber: '',
          address: '',
          ownerId: 'demo_owner',
          createdAt: now,
          trialStartDate: now,
          trialEndDate: now.add(const Duration(days: 7)),
        ),
      ];
    }
    await _registrationRepository.save(
      gyms: registeredGyms,
      accounts: registeredAccounts,
      payments: subscriptionPayments,
    );
    isInitialized = true;
    await refreshSubscriptionStatuses();
    notifyListeners();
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
    await _registrationRepository.save(
      gyms: updatedGyms,
      accounts: registeredAccounts,
      payments: subscriptionPayments,
    );
    registeredGyms = updatedGyms;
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
    if (normalizedEmail == 'admin@atlas-gym.com' ||
        normalizedEmail == 'coach@atlas-gym.com' ||
        registeredAccounts.any(
          (account) => account.email.toLowerCase() == normalizedEmail,
        )) {
      throw ArgumentError('An account already uses this email address.');
    }

    final now = DateTime.now();
    final id = now.microsecondsSinceEpoch.toString();
    final gymId = 'gym_$id';
    final ownerId = 'owner_$id';
    final salt = createPasswordSalt();
    final gym = GymRecord(
      gymId: gymId,
      gymName: gymName.trim(),
      gymEmail: gymEmail.trim(),
      contactNumber: gymContactNumber.trim(),
      address: gymAddress.trim(),
      gymType: gymType?.trim().isEmpty ?? true ? null : gymType?.trim(),
      logoPath: gymLogoPath,
      ownerId: ownerId,
      createdAt: now,
      trialStartDate: now,
      trialEndDate: now.add(const Duration(days: 7)),
    );
    final owner = AtlasAccount(
      userId: ownerId,
      fullName: ownerName.trim(),
      email: normalizedEmail,
      username:
          ownerUsername?.trim().isEmpty ?? true ? null : ownerUsername?.trim(),
      contactNumber: ownerContactNumber.trim(),
      role: UserRole.admin,
      gymId: gymId,
      passwordSalt: salt,
      passwordHash: hashPassword(salt, password),
    );
    final gyms = [...registeredGyms, gym];
    final accounts = [...registeredAccounts, owner];
    await _registrationRepository.save(
      gyms: gyms,
      accounts: accounts,
      payments: subscriptionPayments,
    );
    registeredGyms = gyms;
    registeredAccounts = accounts;
    currentAccountId = owner.userId;
    currentGymId = gymId;
    currentRole = UserRole.admin;
    isLoggedIn = true;
    trialWelcomeGymId = gymId;
    authSessionRevision++;
    notifyListeners();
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
    await _registrationRepository.save(
      gyms: gyms,
      accounts: registeredAccounts,
      payments: payments,
    );
    registeredGyms = gyms;
    subscriptionPayments = payments;
    notifyListeners();
    return payment;
  }

  AtlasState();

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
      .fold(0, (sum, c) => sum + c.remainingSessions);

  double get totalRecordedRevenue => payments
      .where((p) => p.status == PaymentStatus.paid)
      .fold(0.0, (sum, p) => sum + p.amount);

  double get pendingPayments => payments
      .where((p) => p.status == PaymentStatus.pending)
      .fold(0.0, (sum, p) => sum + p.amount);

  double get totalCoachCommissions =>
      commissions.fold(0.0, (sum, c) => sum + c.commissionAmount);

  double get approvedCommissions => commissions
      .where((c) => c.status == CommissionStatus.approved)
      .fold(0.0, (sum, c) => sum + c.commissionAmount);

  double get pendingCommissions => commissions
      .where((c) => c.status == CommissionStatus.pending)
      .fold(0.0, (sum, c) => sum + c.commissionAmount);

  double get paidCommissions => commissions
      .where((c) => c.status == CommissionStatus.paid)
      .fold(0.0, (sum, c) => sum + c.commissionAmount);

  double get gymRevenueShare => totalRecordedRevenue - totalCoachCommissions;

  // Active Coach Helper
  Coach get activeCoach => coaches.firstWhere((c) => c.id == currentCoachId,
      orElse: () => coaches.first);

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
      .fold(0.0, (sum, c) => sum + c.commissionAmount);

  double get currentCoachPendingPayout => commissions
      .where((c) =>
          c.coachId == currentCoachId && c.status == CommissionStatus.pending)
      .fold(0.0, (sum, c) => sum + c.commissionAmount);

  // --- Mock authentication ---
  Future<bool> login(String email, String password) async {
    await refreshSubscriptionStatuses();
    final normalizedEmail = email.trim().toLowerCase();
    final UserRole? role;
    final String gymId;
    AtlasAccount? authenticatedAccount;
    if (normalizedEmail == 'admin@atlas-gym.com' && password == 'admin123') {
      role = UserRole.admin;
      gymId = 'demo_gym';
    } else if (normalizedEmail == 'coach@atlas-gym.com' &&
        password == 'coach123') {
      role = UserRole.coach;
      gymId = 'demo_gym';
    } else {
      final account = registeredAccounts.cast<AtlasAccount?>().firstWhere(
            (item) => item?.email == normalizedEmail,
            orElse: () => null,
          );
      if (account == null ||
          !account.isActive ||
          hashPassword(account.passwordSalt, password) !=
              account.passwordHash) {
        return false;
      }
      role = account.role;
      gymId = account.gymId;
      authenticatedAccount = account;
    }

    isLoggedIn = true;
    currentRole = role;
    currentGymId = gymId;
    trialWelcomeGymId = null;
    currentAccountId = authenticatedAccount?.userId;
    currentCoachId = role == UserRole.coach
        ? authenticatedAccount?.userId ?? 'coach_alex'
        : 'coach_alex';
    final account = authenticatedAccount;
    if (role == UserRole.coach && account != null) {
      final coachExists = coaches.any((coach) => coach.id == account.userId);
      if (!coachExists) {
        coaches.insert(
          0,
          Coach(
            id: account.userId,
            name: account.fullName,
            email: account.email,
            phone: account.contactNumber,
            specialty: account.coachSpecialty ?? 'Personal Trainer',
            avatarUrl: account.avatarUrl,
            joinedDate: DateTime.now(),
          ),
        );
      }
    }
    authSessionRevision++;
    notifyListeners();
    return true;
  }

  Future<bool> changeCurrentAccountPassword({
    String? currentPassword,
    required String newPassword,
  }) async {
    final accountId = currentAccountId;
    if (accountId == null || newPassword.trim().length < 8) return false;

    final accountIndex =
        registeredAccounts.indexWhere((item) => item.userId == accountId);
    if (accountIndex == -1) return false;
    final account = registeredAccounts[accountIndex];
    if (!account.passwordChangeRequired &&
        (currentPassword == null ||
            hashPassword(account.passwordSalt, currentPassword) !=
                account.passwordHash)) {
      return false;
    }

    final salt = createPasswordSalt();
    final updatedAccount = account.copyWith(
      passwordSalt: salt,
      passwordHash: hashPassword(salt, newPassword),
      passwordChangeRequired: false,
    );
    final accounts = [...registeredAccounts];
    accounts[accountIndex] = updatedAccount;
    await _registrationRepository.save(
      gyms: registeredGyms,
      accounts: accounts,
      payments: subscriptionPayments,
    );
    registeredAccounts = accounts;
    authSessionRevision++;
    notifyListeners();
    return true;
  }

  void logout() {
    isLoggedIn = false;
    currentRole = null;
    currentGymId = null;
    trialWelcomeGymId = null;
    currentAccountId = null;
    authSessionRevision++;
    notifyListeners();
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
        registeredAccounts.any(
          (account) => account.email.toLowerCase() == normalizedEmail,
        ) ||
        coaches.any(
          (existing) =>
              existing.email.toLowerCase() == normalizedEmail ||
              existing.id == coach.id,
        )) {
      return false;
    }

    final salt = createPasswordSalt();
    final account = AtlasAccount(
      userId: coach.id,
      fullName: coach.name,
      email: normalizedEmail,
      contactNumber: coach.phone,
      coachSpecialty: coach.specialty,
      avatarUrl: coach.avatarUrl,
      role: UserRole.coach,
      gymId: gymId,
      passwordChangeRequired: true,
      passwordSalt: salt,
      passwordHash: hashPassword(salt, temporaryPassword),
    );
    final accounts = [...registeredAccounts, account];
    await _registrationRepository.save(
      gyms: registeredGyms,
      accounts: accounts,
      payments: subscriptionPayments,
    );
    registeredAccounts = accounts;
    coaches.insert(0, coach);
    notifyListeners();
    return true;
  }

  Future<void> toggleCoachActive(String coachId) async {
    final index = coaches.indexWhere((c) => c.id == coachId);
    if (index != -1) {
      final current = coaches[index];
      final updatedCoach = current.copyWith(isActive: !current.isActive);
      final accountIndex =
          registeredAccounts.indexWhere((item) => item.userId == coachId);
      if (accountIndex != -1) {
        final accounts = [...registeredAccounts];
        accounts[accountIndex] = accounts[accountIndex].copyWith(
          isActive: updatedCoach.isActive,
        );
        await _registrationRepository.save(
          gyms: registeredGyms,
          accounts: accounts,
          payments: subscriptionPayments,
        );
        registeredAccounts = accounts;
      }
      coaches[index] = updatedCoach;
      notifyListeners();
    }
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
    final updatedClients = [...clients];
    updatedClients[index] = updatedClients[index].copyWith(coachId: newCoachId);
    await _clientRosterRepository.save(updatedClients);
    clients
      ..clear()
      ..addAll(updatedClients);
    notifyListeners();
  }

  Future<void> updateClient(Client updatedClient) async {
    _requireAdminClientAccess();
    if (updatedClient.name.trim().isEmpty ||
        updatedClient.age < 0 ||
        updatedClient.weightKg < 0) {
      throw ArgumentError('Enter valid client details.');
    }
    final index = clients.indexWhere((client) => client.id == updatedClient.id);
    if (index == -1) {
      throw ArgumentError.value(
        updatedClient.id,
        'clientId',
        'Unknown client',
      );
    }
    final updatedClients = [...clients];
    updatedClients[index] = updatedClient;
    await _clientRosterRepository.save(updatedClients);
    clients
      ..clear()
      ..addAll(updatedClients);
    notifyListeners();
  }

  Future<void> setClientActive(String clientId,
      {required bool isActive}) async {
    _requireAdminClientAccess();
    final index = clients.indexWhere((client) => client.id == clientId);
    if (index == -1) {
      throw ArgumentError.value(clientId, 'clientId', 'Unknown client');
    }
    final updatedClients = [...clients];
    updatedClients[index] = updatedClients[index].copyWith(isActive: isActive);
    await _clientRosterRepository.save(updatedClients);
    clients
      ..clear()
      ..addAll(updatedClients);
    notifyListeners();
  }

  void _requireAdminClientAccess() {
    if (!isLoggedIn || currentRole != UserRole.admin) {
      throw StateError('Only a signed-in administrator can manage clients.');
    }
  }

  void addPackage(SessionPackage package) {
    packages.add(package);
    notifyListeners();
  }

  void togglePackageActive(String packageId) {
    final index = packages.indexWhere((p) => p.id == packageId);
    if (index != -1) {
      final current = packages[index];
      packages[index] = SessionPackage(
        id: current.id,
        title: current.title,
        totalSessions: current.totalSessions,
        price: current.price,
        description: current.description,
        isActive: !current.isActive,
      );
      notifyListeners();
    }
  }

  void recordPayment(PaymentRecord payment) {
    payments.insert(0, payment);
    // If paid, credit client's sessions
    if (payment.status == PaymentStatus.paid) {
      final clientIndex = clients.indexWhere((c) => c.id == payment.clientId);
      if (clientIndex != -1) {
        final client = clients[clientIndex];
        final package = packages.firstWhere((p) => p.id == payment.packageId,
            orElse: () => packages.first);
        clients[clientIndex] = client.copyWith(
          packageId: package.id,
          totalSessionsPurchased:
              client.totalSessionsPurchased + package.totalSessions,
          remainingSessions: client.remainingSessions + package.totalSessions,
          paymentStatus: PaymentStatus.paid,
        );
      }
    }
    notifyListeners();
  }

  // --- Coach Session Completion with Session Deduction & Commission Generation ---
  void completeSessionAndDeduct(String sessionId) {
    final sIndex = sessions.indexWhere((s) => s.id == sessionId);
    if (sIndex != -1) {
      final session = sessions[sIndex];
      session.status = SessionStatus.completed;

      // Find client and deduct session
      final cIndex = clients.indexWhere((c) => c.id == session.clientId);
      if (cIndex != -1) {
        final client = clients[cIndex];
        if (client.remainingSessions > 0) {
          client.remainingSessions -= 1;
        }
        client.completedSessionsCount += 1;
      }

      // Find coach and create CommissionRecord
      final coach = coaches.firstWhere((c) => c.id == session.coachId,
          orElse: () => activeCoach);
      double commissionAmount = 0.0;
      if (coach.commissionType == CommissionType.percentage) {
        commissionAmount = session.sessionValue * coach.commissionRate;
      } else {
        commissionAmount = coach.commissionRate;
      }

      commissions.insert(
        0,
        CommissionRecord(
          id: 'comm_${DateTime.now().millisecondsSinceEpoch}',
          coachId: coach.id,
          coachName: coach.name,
          sessionId: session.id,
          clientName: session.clientName,
          sessionRevenue: session.sessionValue,
          commissionAmount: commissionAmount,
          status: CommissionStatus.pending,
          createdAt: DateTime.now(),
        ),
      );

      notifyListeners();
    }
  }

  void updateCommissionStatus(String commissionId, CommissionStatus status) {
    final index = commissions.indexWhere((c) => c.id == commissionId);
    if (index != -1) {
      commissions[index].status = status;
      if (status == CommissionStatus.paid) {
        commissions[index].paidAt = DateTime.now();
      }
      notifyListeners();
    }
  }

  void approveAllPendingCommissions() {
    for (var c in commissions) {
      if (c.status == CommissionStatus.pending) {
        c.status = CommissionStatus.approved;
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
      await _saveTrainingData();
      notifyListeners();
    }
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
    if (session.workoutProgramId == null ||
        !templates.any(
          (template) => template.id == session.workoutProgramId,
        )) {
      throw ArgumentError.value(
        session.workoutProgramId,
        'workoutProgramId',
        'Choose a saved workout session.',
      );
    }
    final updatedSessions = [...sessions, session];
    await _saveTrainingData(coachingSessions: updatedSessions);
    sessions = updatedSessions;
    notifyListeners();
  }

  Future<void> addClient(Client client) async {
    if (!isLoggedIn ||
        (currentRole != UserRole.admin && currentRole != UserRole.coach)) {
      throw StateError('Sign in before adding a client.');
    }
    if (clients.any((existing) => existing.id == client.id)) {
      throw ArgumentError.value(client.id, 'clientId', 'Client already exists');
    }
    if (client.name.trim().isEmpty ||
        !coaches.any(
          (coach) => coach.id == client.coachId && coach.isActive,
        )) {
      throw ArgumentError('Enter a client name and select an active coach.');
    }
    final updatedClients = [...clients, client];
    await _clientRosterRepository.save(updatedClients);
    clients
      ..clear()
      ..addAll(updatedClients);
    notifyListeners();
  }

  Future<void> deleteClient(String clientId) async {
    _requireAdminClientAccess();
    if (!clients.any((client) => client.id == clientId)) {
      throw ArgumentError.value(clientId, 'clientId', 'Unknown client');
    }
    final updatedClients =
        clients.where((client) => client.id != clientId).toList();
    final updatedSessions =
        sessions.where((session) => session.clientId != clientId).toList();
    await _clientRosterRepository.save(updatedClients);
    await _saveTrainingData(coachingSessions: updatedSessions);
    clients
      ..clear()
      ..addAll(updatedClients);
    sessions = updatedSessions;
    notifyListeners();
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
    final updatedTemplates = [template, ...templates];
    await _saveTrainingData(workouts: updatedTemplates);
    templates
      ..clear()
      ..addAll(updatedTemplates);
    notifyListeners();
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
    final updatedTemplates = [...templates];
    updatedTemplates[index] = template;
    await _saveTrainingData(workouts: updatedTemplates);
    templates
      ..clear()
      ..addAll(updatedTemplates);
    notifyListeners();
  }

  Future<void> deleteWorkoutTemplate(String workoutId) async {
    if (!templates.any((item) => item.id == workoutId)) {
      throw ArgumentError.value(
        workoutId,
        'workoutId',
        'Unknown workout session.',
      );
    }
    final updatedTemplates =
        templates.where((item) => item.id != workoutId).toList();
    await _saveTrainingData(workouts: updatedTemplates);
    templates
      ..clear()
      ..addAll(updatedTemplates);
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

  Future<void> _saveTrainingData({
    List<WorkoutTemplate>? workouts,
    List<CoachingSession>? coachingSessions,
  }) {
    return _trainingRepository.save(
      TrainingData(
        workouts: workouts ?? templates,
        sessions: coachingSessions ?? sessions,
      ),
    );
  }

  Future<void> updateCoachProfile({
    required String name,
    required String specialty,
    String? avatarUrl,
  }) async {
    final coach = activeCoach;
    final index = coaches.indexWhere((c) => c.id == coach.id);
    if (index != -1) {
      final updatedCoach = coach.copyWith(
        name: name.trim(),
        specialty: specialty.trim(),
        avatarUrl: avatarUrl,
        clearAvatarUrl: avatarUrl == null,
      );
      final accountIndex =
          registeredAccounts.indexWhere((item) => item.userId == coach.id);
      if (accountIndex != -1) {
        final accounts = [...registeredAccounts];
        accounts[accountIndex] = accounts[accountIndex].copyWith(
          fullName: updatedCoach.name,
          coachSpecialty: updatedCoach.specialty,
          avatarUrl: updatedCoach.avatarUrl,
          clearAvatarUrl: updatedCoach.avatarUrl == null,
        );
        await _registrationRepository.save(
          gyms: registeredGyms,
          accounts: accounts,
          payments: subscriptionPayments,
        );
        registeredAccounts = accounts;
      }
      coaches[index] = updatedCoach;
    }
    notifyListeners();
  }
}
