part of 'atlas_state.dart';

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

bool _isValidCommissionRate(CommissionType type, double rate) =>
    rate.isFinite &&
    rate >= 0 &&
    (type != CommissionType.percentage || rate <= 1);

void _validateSessionPackage(SessionPackage package) {
  if (package.title.trim().isEmpty ||
      package.totalSessions <= 0 ||
      !package.price.isFinite ||
      package.price <= 0) {
    throw ArgumentError(
      'A package needs a title, a positive session count, and a positive finite price.',
    );
  }
}

Map<String, String> _paymentStatusesForClient(
  Map<String, dynamic> clientData,
) {
  final rawStatuses = clientData['paymentStatuses'];
  if (rawStatuses == null) return <String, String>{};
  if (rawStatuses is! Map) {
    throw StateError('The client payment guard is invalid.');
  }
  final statuses = <String, String>{};
  for (final entry in rawStatuses.entries) {
    if (entry.key is! String || entry.value is! String) {
      throw StateError('The client payment guard is invalid.');
    }
    final status = entry.value as String;
    if (status != PaymentStatus.pending.name &&
        status != PaymentStatus.paid.name) {
      throw StateError('The client payment guard is invalid.');
    }
    statuses[entry.key as String] = status;
  }
  return statuses;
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

abstract class _AtlasStateCore extends ChangeNotifier {
  _AtlasStateCore({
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
            firestore: firestore ?? atlasFirestoreInstance());

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final AppearanceStorage _appearanceStorage = AppearanceStorage();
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
  bool isLoggingOut = false;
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
  List<AtlasScheduleDocument> _scheduleDocuments = [];

  String newPaymentIdForClient(String clientId);

  Future<void> _restoreAppearancePreferences() async {
    final appearance = await _appearanceStorage.read();
    themeMode = appearance.themeMode;
    isKg = appearance.isKg;
  }

  Future<void> _persistAppearancePreferences({
    required ThemeMode themeMode,
    required bool isKg,
  }) =>
      _appearanceStorage.write(
        AppearancePreferences(themeMode: themeMode, isKg: isKg),
      );
}
