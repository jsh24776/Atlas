import 'package:flutter/material.dart';
import '../data/client_roster_repository.dart';
import '../data/mock_registration_repository.dart';
import '../data/password_hasher.dart';
import '../data/subscription_plan.dart';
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
  final List<Client> clients = [
    Client(
      id: 'c1',
      name: 'Marcus Vance',
      age: 32,
      weightKg: 86.2,
      level: 'Advanced',
      goal: 'Sub-max Deadlift Peak & Powerlifting Total',
      phone: '+1 (415) 332-9011',
      email: 'marcus.v@techcorp.io',
      currentWorkoutType: WorkoutType.push,
      restrictions:
          'Prior L5-S1 sensitivity. Strict neutral spine under axial loading.',
      coachId: 'coach_alex',
      packageId: 'pkg_10',
      totalSessionsPurchased: 10,
      remainingSessions: 5,
      completedSessionsCount: 5,
      paymentStatus: PaymentStatus.paid,
      weightHistory: [
        WeightLog(
            date: DateTime.now().subtract(const Duration(days: 30)),
            weightKg: 88.5),
        WeightLog(
            date: DateTime.now().subtract(const Duration(days: 20)),
            weightKg: 87.8),
        WeightLog(
            date: DateTime.now().subtract(const Duration(days: 10)),
            weightKg: 87.0),
        WeightLog(date: DateTime.now(), weightKg: 86.2),
      ],
      pastWorkouts: [
        'Push Heavy: Bench 100kg 3x8, Incline DB 34kg 3x10',
        'Leg Day: Squat 140kg 5x5, RDL 110kg 3x8',
        'Pull Volume: Deadlift 165kg 4x5, Rows 70kg 4x10',
      ],
      assignedExercises: [
        Exercise(
            id: 'e1',
            name: 'Barbell Bench Press',
            muscleGroup: 'Chest',
            targetSets: 4,
            targetReps: '6-8',
            targetWeightKg: 95.0,
            restSeconds: 120),
        Exercise(
            id: 'e2',
            name: 'Incline Dumbbell Press',
            muscleGroup: 'Upper Chest',
            targetSets: 3,
            targetReps: '8-10',
            targetWeightKg: 34.0,
            restSeconds: 120),
        Exercise(
            id: 'e3',
            name: 'Chest Dips',
            muscleGroup: 'Triceps/Chest',
            targetSets: 3,
            targetReps: '12 reps',
            targetWeightKg: 0.0,
            restSeconds: 90),
        Exercise(
            id: 'e4',
            name: 'Seated DB Shoulder Press',
            muscleGroup: 'Shoulders',
            targetSets: 3,
            targetReps: '10 reps',
            targetWeightKg: 26.0,
            restSeconds: 120),
        Exercise(
            id: 'e5',
            name: 'Dumbbell Lateral Raise',
            muscleGroup: 'Lateral Delts',
            targetSets: 3,
            targetReps: '15 reps',
            targetWeightKg: 12.0,
            restSeconds: 60),
        Exercise(
            id: 'e6',
            name: 'Triceps Rope Pushdown',
            muscleGroup: 'Triceps',
            targetSets: 3,
            targetReps: '12 reps',
            targetWeightKg: 28.0,
            restSeconds: 60),
      ],
    ),
    Client(
      id: 'c2',
      name: 'Elena Rostova',
      age: 28,
      weightKg: 62.5,
      level: 'Elite',
      goal: 'Olympic Weightlifting Snatch Transition',
      phone: '+1 (415) 554-1882',
      email: 'e.rostova@design.co',
      currentWorkoutType: WorkoutType.pull,
      restrictions:
          'Right acromioclavicular sensitivity; thoracic warmup mandatory.',
      coachId: 'coach_alex',
      packageId: 'pkg_20',
      totalSessionsPurchased: 20,
      remainingSessions: 14,
      completedSessionsCount: 6,
      paymentStatus: PaymentStatus.paid,
      weightHistory: [
        WeightLog(
            date: DateTime.now().subtract(const Duration(days: 30)),
            weightKg: 63.4),
        WeightLog(
            date: DateTime.now().subtract(const Duration(days: 15)),
            weightKg: 62.8),
        WeightLog(date: DateTime.now(), weightKg: 62.5),
      ],
      pastWorkouts: [
        'Snatch doubles at 58kg',
        'Clean & Jerk technique',
        'Front Squat 85kg 3x5'
      ],
      assignedExercises: [
        Exercise(
            id: 'e7',
            name: 'Power Snatch',
            muscleGroup: 'Back/Shoulders',
            targetSets: 5,
            targetReps: '2 reps',
            targetWeightKg: 58.0,
            restSeconds: 150),
        Exercise(
            id: 'e8',
            name: 'Snatch High Pull',
            muscleGroup: 'Upper Back',
            targetSets: 4,
            targetReps: '3 reps',
            targetWeightKg: 68.0,
            restSeconds: 120),
        Exercise(
            id: 'e9',
            name: 'Pendlay Row',
            muscleGroup: 'Lats',
            targetSets: 4,
            targetReps: '8 reps',
            targetWeightKg: 52.0,
            restSeconds: 90),
      ],
    ),
    Client(
      id: 'c3',
      name: 'David Chen',
      age: 35,
      weightKg: 78.4,
      level: 'Intermediate',
      goal: 'Hypertrophy & Posterior Chain Reconstruction',
      phone: '+1 (415) 887-2190',
      email: 'david.chen@ventures.com',
      currentWorkoutType: WorkoutType.legs,
      restrictions: 'Tight hip flexors; dynamic mobility required pre-squat.',
      coachId: 'coach_elena',
      packageId: 'pkg_10',
      totalSessionsPurchased: 10,
      remainingSessions: 1, // LOW SESSION WARNING!
      completedSessionsCount: 9,
      paymentStatus: PaymentStatus.paid,
      weightHistory: [
        WeightLog(
            date: DateTime.now().subtract(const Duration(days: 30)),
            weightKg: 77.0),
        WeightLog(
            date: DateTime.now().subtract(const Duration(days: 15)),
            weightKg: 77.8),
        WeightLog(date: DateTime.now(), weightKg: 78.4),
      ],
      pastWorkouts: [
        'Back Squat 110kg 4x8',
        'Bulgarian Split Squats 24kg',
        'Leg Press 200kg 3x12'
      ],
      assignedExercises: [
        Exercise(
            id: 'e10',
            name: 'Safety Bar Squat',
            muscleGroup: 'Quads/Glutes',
            targetSets: 4,
            targetReps: '8 reps',
            targetWeightKg: 105.0,
            restSeconds: 150),
        Exercise(
            id: 'e11',
            name: 'Romanian Deadlift',
            muscleGroup: 'Hamstrings',
            targetSets: 4,
            targetReps: '10 reps',
            targetWeightKg: 90.0,
            restSeconds: 120),
        Exercise(
            id: 'e12',
            name: 'Walking DB Lunges',
            muscleGroup: 'Legs',
            targetSets: 3,
            targetReps: '12 reps',
            targetWeightKg: 22.0,
            restSeconds: 90),
      ],
    ),
    Client(
      id: 'c4',
      name: 'Sarah Jenkins',
      age: 31,
      weightKg: 59.8,
      level: 'Intermediate',
      goal: 'Aerobic Threshold & HYROX Simulation',
      phone: '+1 (415) 762-3349',
      email: 'sjenkins@studio.design',
      currentWorkoutType: WorkoutType.cardio,
      restrictions: null,
      coachId: 'coach_alex',
      packageId: 'pkg_5',
      totalSessionsPurchased: 5,
      remainingSessions: 0, // EXPIRED / RENEWAL DUE!
      completedSessionsCount: 5,
      paymentStatus: PaymentStatus.pending,
      weightHistory: [
        WeightLog(
            date: DateTime.now().subtract(const Duration(days: 20)),
            weightKg: 60.5),
        WeightLog(date: DateTime.now(), weightKg: 59.8),
      ],
      pastWorkouts: [
        'SkiErg 1000m intervals',
        'Sled Push 8x20m',
        'Burpee Broad Jumps'
      ],
      assignedExercises: [
        Exercise(
            id: 'e13',
            name: 'SkiErg Intervals',
            muscleGroup: 'Full Body',
            targetSets: 5,
            targetReps: '500m',
            targetWeightKg: 0.0,
            restSeconds: 60),
        Exercise(
            id: 'e14',
            name: 'Sled Push',
            muscleGroup: 'Legs/Engine',
            targetSets: 6,
            targetReps: '20m',
            targetWeightKg: 120.0,
            restSeconds: 90),
        Exercise(
            id: 'e15',
            name: 'Kettlebell Swings',
            muscleGroup: 'Posterior',
            targetSets: 4,
            targetReps: '20 reps',
            targetWeightKg: 24.0,
            restSeconds: 60),
      ],
    ),
    Client(
      id: 'c5',
      name: 'Liam O’Connor',
      age: 29,
      weightKg: 91.0,
      level: 'Advanced',
      goal: 'Rugby Pre-Season Collision Conditioning',
      phone: '+1 (415) 441-2099',
      email: 'liam@athletics.ie',
      currentWorkoutType: WorkoutType.fullBody,
      restrictions:
          'Shoulder stability band exercises prior to overhead presses.',
      coachId: 'coach_marcus',
      packageId: 'pkg_15',
      totalSessionsPurchased: 15,
      remainingSessions: 11,
      completedSessionsCount: 4,
      paymentStatus: PaymentStatus.paid,
      weightHistory: [
        WeightLog(
            date: DateTime.now().subtract(const Duration(days: 14)),
            weightKg: 91.5),
        WeightLog(date: DateTime.now(), weightKg: 91.0),
      ],
      pastWorkouts: ['Trap Bar Deadlift 190kg 5x3', 'Sled Sprint 10x15m'],
      assignedExercises: [
        Exercise(
            id: 'e16',
            name: 'Trap Bar Deadlift',
            muscleGroup: 'Legs/Back',
            targetSets: 5,
            targetReps: '3 reps',
            targetWeightKg: 180.0,
            restSeconds: 150),
      ],
    ),
  ];

  // Verified Workout Templates Database
  final List<WorkoutTemplate> templates = [
    WorkoutTemplate(
      id: 't1',
      title: 'Push Heavy Strength Focus',
      description:
          'Maximum motor unit recruitment across horizontal and vertical pressing angles.',
      focus: WorkoutType.push,
      durationMinutes: 55,
      difficulty: 'Advanced',
      exercises: [
        Exercise(
            id: 'te1',
            name: 'Barbell Bench Press',
            muscleGroup: 'Chest',
            targetSets: 4,
            targetReps: '6-8',
            targetWeightKg: 95.0,
            restSeconds: 120),
        Exercise(
            id: 'te2',
            name: 'Incline Dumbbell Press',
            muscleGroup: 'Upper Chest',
            targetSets: 3,
            targetReps: '8-10',
            targetWeightKg: 34.0,
            restSeconds: 120),
        Exercise(
            id: 'te3',
            name: 'Chest Dips',
            muscleGroup: 'Triceps/Chest',
            targetSets: 3,
            targetReps: '12 reps',
            targetWeightKg: 0.0,
            restSeconds: 90),
        Exercise(
            id: 'te4',
            name: 'Dumbbell Lateral Raise',
            muscleGroup: 'Lateral Delts',
            targetSets: 3,
            targetReps: '15 reps',
            targetWeightKg: 12.0,
            restSeconds: 60),
      ],
    ),
    WorkoutTemplate(
      id: 't2',
      title: 'Olympic Snatch Technique',
      description:
          'Bar trajectory acceleration, triple extension and fast turnover under the load.',
      focus: WorkoutType.pull,
      durationMinutes: 60,
      difficulty: 'Elite',
      exercises: [
        Exercise(
            id: 'te5',
            name: 'Power Snatch',
            muscleGroup: 'Back/Shoulders',
            targetSets: 5,
            targetReps: '2 reps',
            targetWeightKg: 58.0,
            restSeconds: 150),
        Exercise(
            id: 'te6',
            name: 'Snatch High Pull',
            muscleGroup: 'Upper Back',
            targetSets: 4,
            targetReps: '3 reps',
            targetWeightKg: 68.0,
            restSeconds: 120),
        Exercise(
            id: 'te7',
            name: 'Overhead Squat',
            muscleGroup: 'Legs/Core',
            targetSets: 4,
            targetReps: '3 reps',
            targetWeightKg: 60.0,
            restSeconds: 120),
        Exercise(
            id: 'te8',
            name: 'Pendlay Row',
            muscleGroup: 'Lats',
            targetSets: 4,
            targetReps: '8 reps',
            targetWeightKg: 52.0,
            restSeconds: 90),
      ],
    ),
    WorkoutTemplate(
      id: 't3',
      title: 'Posterior Chain & Deadlift Peak',
      description:
          'Axial loading protocol focusing on hamstring stiffness and lat tension.',
      focus: WorkoutType.pull,
      durationMinutes: 65,
      difficulty: 'Advanced',
      exercises: [
        Exercise(
            id: 'te9',
            name: 'Conventional Deadlift',
            muscleGroup: 'Posterior',
            targetSets: 4,
            targetReps: '5 reps',
            targetWeightKg: 165.0,
            restSeconds: 180),
        Exercise(
            id: 'te10',
            name: 'Romanian Deadlift',
            muscleGroup: 'Hamstrings',
            targetSets: 3,
            targetReps: '8 reps',
            targetWeightKg: 110.0,
            restSeconds: 120),
        Exercise(
            id: 'te11',
            name: 'Chest-Supported Row',
            muscleGroup: 'Upper Back',
            targetSets: 4,
            targetReps: '10 reps',
            targetWeightKg: 40.0,
            restSeconds: 90),
      ],
    ),
    WorkoutTemplate(
      id: 't4',
      title: 'Leg Day Hypertrophy & Stability',
      description:
          'High-volume quad and glute hypertrophy with bilateral and unilateral variations.',
      focus: WorkoutType.legs,
      durationMinutes: 50,
      difficulty: 'Intermediate',
      exercises: [
        Exercise(
            id: 'te12',
            name: 'Barbell Back Squat',
            muscleGroup: 'Quads/Glutes',
            targetSets: 4,
            targetReps: '8 reps',
            targetWeightKg: 110.0,
            restSeconds: 150),
        Exercise(
            id: 'te13',
            name: 'Bulgarian Split Squat',
            muscleGroup: 'Quads/Glutes',
            targetSets: 3,
            targetReps: '10 reps',
            targetWeightKg: 24.0,
            restSeconds: 90),
        Exercise(
            id: 'te14',
            name: 'Leg Extension',
            muscleGroup: 'Quads',
            targetSets: 3,
            targetReps: '15 reps',
            targetWeightKg: 60.0,
            restSeconds: 60),
        Exercise(
            id: 'te15',
            name: 'Standing Calf Raise',
            muscleGroup: 'Calves',
            targetSets: 4,
            targetReps: '15 reps',
            targetWeightKg: 80.0,
            restSeconds: 60),
      ],
    ),
    WorkoutTemplate(
      id: 't5',
      title: 'Upper Body Hypertrophy Engine',
      description:
          'Antagonist superset protocol emphasizing upper chest and mid-back density.',
      focus: WorkoutType.upper,
      durationMinutes: 50,
      difficulty: 'Intermediate',
      exercises: [
        Exercise(
            id: 'te16',
            name: 'Incline Dumbbell Press',
            muscleGroup: 'Upper Chest',
            targetSets: 4,
            targetReps: '10 reps',
            targetWeightKg: 32.0,
            restSeconds: 90),
        Exercise(
            id: 'te17',
            name: 'Weighted Neutral Pull-Ups',
            muscleGroup: 'Lats',
            targetSets: 4,
            targetReps: '8 reps',
            targetWeightKg: 15.0,
            restSeconds: 90),
        Exercise(
            id: 'te18',
            name: 'Cable Lateral Raise',
            muscleGroup: 'Delts',
            targetSets: 4,
            targetReps: '15 reps',
            targetWeightKg: 10.0,
            restSeconds: 60),
      ],
    ),
  ];

  // Schedule Sessions
  late List<CoachingSession> sessions;

  Future<void> initialize() async {
    if (isInitialized) return;
    final data = await _registrationRepository.load();
    final savedClients = await _clientRosterRepository.load();
    if (savedClients != null) {
      clients
        ..clear()
        ..addAll(savedClients);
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

  AtlasState() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    sessions = [
      CoachingSession(
        id: 's1',
        clientId: 'c1',
        clientName: 'Marcus Vance',
        coachId: 'coach_alex',
        workoutType: WorkoutType.push,
        date: today,
        startTime: '07:00',
        durationMinutes: 60,
        status: SessionStatus.completed,
        sessionValue: 80.0,
      ),
      CoachingSession(
        id: 's2',
        clientId: 'c2',
        clientName: 'Elena Rostova',
        coachId: 'coach_alex',
        workoutType: WorkoutType.pull,
        date: today,
        startTime: '08:30',
        durationMinutes: 60,
        status: SessionStatus.completed,
        sessionValue: 70.0,
      ),
      CoachingSession(
        id: 's3',
        clientId: 'c3',
        clientName: 'David Chen',
        coachId: 'coach_elena',
        workoutType: WorkoutType.legs,
        date: today,
        startTime: '10:00',
        durationMinutes: 60,
        status: SessionStatus.completed,
        sessionValue: 80.0,
      ),
      CoachingSession(
        id: 's4',
        clientId: 'c4',
        clientName: 'Sarah Jenkins',
        coachId: 'coach_alex',
        workoutType: WorkoutType.cardio,
        date: today,
        startTime: '14:00',
        durationMinutes: 60,
        status: SessionStatus.inProgress,
        sessionValue: 90.0,
      ),
      CoachingSession(
        id: 's5',
        clientId: 'c1',
        clientName: 'Marcus Vance',
        coachId: 'coach_alex',
        workoutType: WorkoutType.push,
        date: today,
        startTime: '16:30',
        durationMinutes: 60,
        status: SessionStatus.pending,
        sessionValue: 80.0,
      ),
      CoachingSession(
        id: 's6',
        clientId: 'c5',
        clientName: 'Liam O’Connor',
        coachId: 'coach_marcus',
        workoutType: WorkoutType.fullBody,
        date: today,
        startTime: '18:00',
        durationMinutes: 45,
        status: SessionStatus.pending,
        sessionValue: 75.0,
      ),
    ];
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
  void updateSessionStatus(String sessionId, SessionStatus status) {
    final index = sessions.indexWhere((s) => s.id == sessionId);
    if (index != -1) {
      sessions[index].status = status;
      notifyListeners();
    }
  }

  void addSession(CoachingSession session) {
    sessions.add(session);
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
    final updatedClients = [...clients, client];
    await _clientRosterRepository.save(updatedClients);
    clients
      ..clear()
      ..addAll(updatedClients);
    notifyListeners();
  }

  void addWorkoutTemplate(WorkoutTemplate template) {
    templates.insert(0, template);
    notifyListeners();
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
