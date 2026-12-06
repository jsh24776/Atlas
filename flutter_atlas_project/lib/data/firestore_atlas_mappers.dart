import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/atlas_models.dart';
import '../models/firestore_models.dart';
import '../models/gym_account.dart';
import '../models/subscription_payment.dart';

T _enumValue<T extends Enum>(List<T> values, String? name, T fallback) =>
    values.where((value) => value.name == name).firstOrNull ?? fallback;

DateTime? _date(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

Map<String, Object?> _exerciseData(Exercise exercise) => {
      'id': exercise.id,
      'muscleGroup': exercise.muscleGroup,
      'targetWeightKg': exercise.targetWeightKg,
      'completedSets': exercise.completedSets,
      if (exercise.hasRecordedSetResults)
        'completedSetResults': exercise.completedSetResults
            .map((result) => result.toJson())
            .toList(),
    };

FirestoreExercise exerciseToDocument(Exercise exercise) => FirestoreExercise(
      name: exercise.name,
      sets: exercise.targetSets,
      reps: exercise.targetReps,
      restSeconds: exercise.restSeconds,
      appData: _exerciseData(exercise),
    );

Exercise exerciseFromDocument(FirestoreExercise exercise) => Exercise(
      id: exercise.appData['id'] as String? ?? exercise.name,
      name: exercise.name,
      muscleGroup: exercise.appData['muscleGroup'] as String? ?? 'Full Body',
      targetSets: exercise.sets,
      targetReps: exercise.reps,
      targetWeightKg:
          (exercise.appData['targetWeightKg'] as num?)?.toDouble() ?? 80,
      restSeconds: exercise.restSeconds,
      completedSets: exercise.appData['completedSets'] as int? ?? 0,
      completedSetResults:
          (exercise.appData['completedSetResults'] as List<dynamic>?)
                  ?.map((item) =>
                      ExerciseSetResult.fromJson(item as Map<String, dynamic>))
                  .toList() ??
              const [],
      hasRecordedSetResults:
          exercise.appData.containsKey('completedSetResults'),
    );

AtlasUserDocument coachToUserDocument({
  required Coach coach,
  required String gymId,
  required String uid,
  bool passwordChangeRequired = false,
}) =>
    AtlasUserDocument(
      id: uid,
      name: coach.name.trim(),
      email: coach.email.trim().toLowerCase(),
      phone: coach.phone.trim(),
      role: 'coach',
      gymId: gymId,
      isActive: coach.isActive,
      commissionRate: coach.commissionRate,
      photoUrl: null,
      appData: {
        'coachSpecialty': coach.specialty,
        'commissionType': coach.commissionType.name,
        'joinedDate': Timestamp.fromDate(coach.joinedDate),
        'certifications': coach.certifications,
        'passwordChangeRequired': passwordChangeRequired,
        'photoBase64': coach.photoBase64,
      },
    );

Coach coachFromUserDocument(AtlasUserDocument user) => Coach(
      id: user.id,
      name: user.name,
      email: user.email,
      phone: user.phone ?? '',
      specialty:
          user.appData['coachSpecialty'] as String? ?? 'Personal Trainer',
      avatarUrl: user.photoUrl,
      photoBase64: user.appData['photoBase64'] as String?,
      isActive: user.isActive,
      commissionType: _enumValue(
        CommissionType.values,
        user.appData['commissionType'] as String?,
        CommissionType.percentage,
      ),
      commissionRate: user.commissionRate ?? 0.4,
      joinedDate: _date(user.appData['joinedDate']) ??
          user.createdAt ??
          DateTime.fromMillisecondsSinceEpoch(0),
      certifications: (user.appData['certifications'] as List<dynamic>? ?? [])
          .cast<String>(),
    );

AtlasGymDocument gymToDocument(GymRecord gym) => AtlasGymDocument(
      id: gym.gymId,
      name: gym.gymName,
      ownerUid: gym.ownerId,
      subscriptionPlan: gym.subscriptionPlanId ?? AtlasMonthlyPlanId.value,
      subscriptionStatus: switch (gym.subscriptionStatus) {
        SubscriptionStatus.freeTrial ||
        SubscriptionStatus.paymentPending =>
          'trial',
        SubscriptionStatus.active => 'active',
        SubscriptionStatus.expired || SubscriptionStatus.cancelled => 'expired',
      },
      trialStartedAt: gym.trialStartDate,
      trialEndsAt: gym.trialEndDate,
      createdAt: gym.createdAt,
      appData: {
        'gymEmail': gym.gymEmail,
        'contactNumber': gym.contactNumber,
        'address': gym.address,
        'gymType': gym.gymType,
        'subscriptionId': gym.subscriptionId,
        'subscriptionPlanId': gym.subscriptionPlanId,
        'subscriptionStartDate': gym.subscriptionStartDate == null
            ? null
            : Timestamp.fromDate(gym.subscriptionStartDate!),
        'nextBillingDate': gym.nextBillingDate == null
            ? null
            : Timestamp.fromDate(gym.nextBillingDate!),
        'expirationDate': gym.expirationDate == null
            ? null
            : Timestamp.fromDate(gym.expirationDate!),
        'appSubscriptionStatus': gym.subscriptionStatus.name,
      },
    );

GymRecord gymFromDocument(AtlasGymDocument gym) => GymRecord(
      gymId: gym.id,
      gymName: gym.name,
      gymEmail: gym.appData['gymEmail'] as String? ?? '',
      contactNumber: gym.appData['contactNumber'] as String? ?? '',
      address: gym.appData['address'] as String? ?? '',
      gymType: gym.appData['gymType'] as String?,
      logoPath: null,
      ownerId: gym.ownerUid,
      createdAt: gym.createdAt ?? DateTime.now(),
      trialStartDate: gym.trialStartedAt,
      trialEndDate: gym.trialEndsAt,
      subscriptionStatus: _enumValue(
        SubscriptionStatus.values,
        gym.appData['appSubscriptionStatus'] as String? ??
            switch (gym.subscriptionStatus) {
              'active' => 'active',
              'expired' => 'expired',
              _ => 'freeTrial',
            },
        SubscriptionStatus.freeTrial,
      ),
      subscriptionId: gym.appData['subscriptionId'] as String?,
      subscriptionPlanId: gym.appData['subscriptionPlanId'] as String?,
      subscriptionStartDate: _date(gym.appData['subscriptionStartDate']),
      nextBillingDate: _date(gym.appData['nextBillingDate']),
      expirationDate: _date(gym.appData['expirationDate']),
    );

AtlasClientDocument clientToDocument(Client client, String gymId) =>
    AtlasClientDocument(
      id: client.id,
      gymId: gymId,
      name: client.name.trim(),
      phone: client.phone.trim(),
      email: client.email.trim().toLowerCase(),
      packageId: client.packageId,
      assignedCoachId: client.coachId,
      status: client.isActive ? 'active' : 'expired',
      startDate: client.startDate,
      endDate: client.endDate,
      sessionsTotal: client.totalSessionsPurchased,
      sessionsRemaining: client.remainingSessions,
      appData: {
        'age': client.age,
        'weightKg': client.weightKg,
        'level': client.level,
        'goal': client.goal,
        'currentWorkoutType': client.currentWorkoutType.name,
        'pastWorkouts': client.pastWorkouts,
        'assignedExercises': client.assignedExercises
            .map(exerciseToDocument)
            .map((e) => e.toMap())
            .toList(),
        'assignedWorkoutProgramId': client.assignedWorkoutProgramId,
        'assignedWorkoutProgramTitle': client.assignedWorkoutProgramTitle,
        'completedSessionsCount': client.completedSessionsCount,
        'paymentStatus': client.paymentStatus.name,
        'restrictions': client.restrictions,
      },
    );

Client clientFromDocument(AtlasClientDocument client) => Client(
      id: client.id,
      name: client.name,
      age: client.appData['age'] as int? ?? 0,
      weightKg: (client.appData['weightKg'] as num?)?.toDouble() ?? 0,
      level: client.appData['level'] as String? ?? 'Intermediate',
      goal: client.appData['goal'] as String? ?? 'Strength',
      phone: client.phone ?? '',
      email: client.email ?? '',
      currentWorkoutType: _enumValue(
        WorkoutType.values,
        client.appData['currentWorkoutType'] as String?,
        WorkoutType.push,
      ),
      weightHistory: const [],
      pastWorkouts: (client.appData['pastWorkouts'] as List<dynamic>? ?? [])
          .cast<String>(),
      assignedExercises:
          ((client.appData['assignedExercises'] as List<dynamic>? ?? [])
              .map((item) => FirestoreExercise.fromMap(
                    Map<String, dynamic>.from(item as Map),
                  ))).map(exerciseFromDocument).toList(),
      restrictions: client.appData['restrictions'] as String?,
      coachId: client.assignedCoachId ?? '',
      packageId: client.packageId ?? '',
      assignedWorkoutProgramId:
          client.appData['assignedWorkoutProgramId'] as String?,
      assignedWorkoutProgramTitle:
          client.appData['assignedWorkoutProgramTitle'] as String?,
      startDate: client.startDate,
      endDate: client.endDate,
      isActive: client.status == 'active',
      totalSessionsPurchased: client.sessionsTotal,
      remainingSessions: client.sessionsRemaining,
      completedSessionsCount:
          client.appData['completedSessionsCount'] as int? ?? 0,
      paymentStatus: _enumValue(
        PaymentStatus.values,
        client.appData['paymentStatus'] as String?,
        PaymentStatus.paid,
      ),
    );

AtlasPackageDocument packageToDocument(SessionPackage package, String gymId) =>
    AtlasPackageDocument(
      id: package.id,
      gymId: gymId,
      name: package.title,
      price: package.price,
      durationDays: 30,
      sessionsIncluded: package.totalSessions,
      isActive: package.isActive,
      appData: {'description': package.description},
    );

SessionPackage packageFromDocument(AtlasPackageDocument package) =>
    SessionPackage(
      id: package.id,
      title: package.name,
      totalSessions: package.sessionsIncluded,
      price: package.price.toDouble(),
      isActive: package.isActive,
      description: package.appData['description'] as String? ?? '',
    );

AtlasWorkoutProgramDocument workoutToDocument(
  WorkoutTemplate workout, {
  required String gymId,
  required String coachId,
}) =>
    AtlasWorkoutProgramDocument(
      id: workout.id,
      gymId: gymId,
      coachId: coachId,
      clientId: workout.clientId,
      name: workout.title,
      exercises: workout.exercises.map(exerciseToDocument).toList(),
      appData: {
        'description': workout.description,
        'focus': workout.focus.name,
        'durationMinutes': workout.durationMinutes,
        'difficulty': workout.difficulty,
        'isTemplate': true,
        'sourceTemplateId': workout.sourceTemplateId,
        'sourceProgramId': workout.sourceProgramId,
      },
    );

WorkoutTemplate workoutFromDocument(AtlasWorkoutProgramDocument workout) =>
    WorkoutTemplate(
      id: workout.id,
      title: workout.name,
      description: workout.appData['description'] as String? ?? '',
      focus: _enumValue(
        WorkoutType.values,
        workout.appData['focus'] as String?,
        WorkoutType.push,
      ),
      durationMinutes: workout.appData['durationMinutes'] as int? ?? 50,
      difficulty: workout.appData['difficulty'] as String? ?? 'Intermediate',
      exercises: workout.exercises.map(exerciseFromDocument).toList(),
      coachId: workout.coachId,
      clientId: workout.clientId,
      sourceTemplateId: workout.appData['sourceTemplateId'] as String?,
      sourceProgramId: workout.appData['sourceProgramId'] as String?,
    );

AtlasScheduleDocument sessionToDocument(CoachingSession session, String gymId) {
  final timeParts = session.startTime.split(':');
  final startAt = DateTime(
    session.date.year,
    session.date.month,
    session.date.day,
    int.tryParse(timeParts.first) ?? session.date.hour,
    timeParts.length > 1 ? int.tryParse(timeParts[1]) ?? 0 : 0,
  );
  return AtlasScheduleDocument(
    id: session.id,
    gymId: gymId,
    coachId: session.coachId,
    clientId: session.clientId,
    startAt: startAt,
    endAt: startAt.add(Duration(minutes: session.durationMinutes)),
    status: switch (session.status) {
      SessionStatus.pending || SessionStatus.inProgress => 'scheduled',
      SessionStatus.completed => 'completed',
      SessionStatus.cancelled => 'cancelled',
    },
    notes: session.notes,
    sessionExercises:
        (session.workoutExercises ?? []).map(exerciseToDocument).toList(),
    appData: {
      'appStatus': session.status.name,
      'workoutType': session.workoutType.name,
      'workoutProgramId': session.workoutProgramId,
      'workoutProgramTitle': session.workoutProgramTitle,
      'location': session.location,
      'sessionValue': session.sessionValue,
    },
  );
}

CoachingSession sessionFromDocument(AtlasScheduleDocument session,
        {String clientName = ''}) =>
    CoachingSession(
      id: session.id,
      clientId: session.clientId,
      clientName: clientName,
      coachId: session.coachId,
      workoutType: _enumValue(
        WorkoutType.values,
        session.appData['workoutType'] as String?,
        WorkoutType.push,
      ),
      workoutProgramId: session.appData['workoutProgramId'] as String?,
      workoutProgramTitle: session.appData['workoutProgramTitle'] as String?,
      workoutExercises:
          session.sessionExercises.map(exerciseFromDocument).toList(),
      date: session.startAt,
      startTime:
          '${session.startAt.hour.toString().padLeft(2, '0')}:${session.startAt.minute.toString().padLeft(2, '0')}',
      durationMinutes: session.endAt.difference(session.startAt).inMinutes,
      status: _enumValue(
        SessionStatus.values,
        session.appData['appStatus'] as String? ??
            switch (session.status) {
              'completed' => 'completed',
              'cancelled' || 'no_show' => 'cancelled',
              _ => 'pending',
            },
        SessionStatus.pending,
      ),
      location: session.appData['location'] as String? ?? 'Bay 1',
      notes: session.notes,
      sessionValue: (session.appData['sessionValue'] as num?)?.toDouble() ?? 85,
    );

AtlasPaymentDocument paymentToDocument(
  PaymentRecord payment, {
  required String gymId,
  required String? coachId,
  double commissionAmount = 0,
}) =>
    AtlasPaymentDocument(
      id: payment.id,
      gymId: gymId,
      clientId: payment.clientId,
      packageId: payment.packageId,
      coachId: coachId,
      amount: payment.amount,
      method: payment.paymentMethod,
      paidAt: payment.date,
      commissionAmount: commissionAmount,
      status: payment.status.name,
      appData: {
        'clientName': payment.clientName,
        'packageTitle': payment.packageTitle,
      },
    );

PaymentRecord paymentFromDocument(AtlasPaymentDocument payment) =>
    PaymentRecord(
      id: payment.id,
      clientId: payment.clientId,
      clientName: payment.appData['clientName'] as String? ?? '',
      packageId: payment.packageId ?? '',
      packageTitle: payment.appData['packageTitle'] as String? ?? '',
      amount: payment.amount.toDouble(),
      status: _enumValue(
        PaymentStatus.values,
        payment.status,
        PaymentStatus.paid,
      ),
      date: payment.paidAt,
      paymentMethod: payment.method,
    );

AtlasCommissionDocument commissionToDocument(
  CommissionRecord commission, {
  required String gymId,
  String? paymentId,
}) =>
    AtlasCommissionDocument(
      id: commission.id,
      gymId: gymId,
      coachId: commission.coachId,
      sessionId: commission.sessionId,
      paymentId: paymentId,
      amount: commission.commissionAmount,
      status: commission.status.name,
      createdAt: commission.createdAt,
      appData: {
        'coachName': commission.coachName,
        'clientName': commission.clientName,
        'sessionRevenue': commission.sessionRevenue,
        if (commission.paidAt != null)
          'paidAt': Timestamp.fromDate(commission.paidAt!),
      },
    );

CommissionRecord commissionFromDocument(AtlasCommissionDocument commission) =>
    CommissionRecord(
      id: commission.id,
      coachId: commission.coachId,
      coachName: commission.appData['coachName'] as String? ?? '',
      sessionId: commission.sessionId ?? '',
      clientName: commission.appData['clientName'] as String? ?? '',
      sessionRevenue:
          (commission.appData['sessionRevenue'] as num?)?.toDouble() ?? 0,
      commissionAmount: commission.amount.toDouble(),
      status: _enumValue(
        CommissionStatus.values,
        commission.status,
        CommissionStatus.pending,
      ),
      createdAt: commission.createdAt ?? DateTime.now(),
      paidAt: _date(commission.appData['paidAt']),
    );

SubscriptionPaymentDocument subscriptionPaymentToDocument(
  SubscriptionPaymentRecord payment,
) =>
    SubscriptionPaymentDocument(
      id: payment.transactionId,
      gymId: payment.gymId,
      amount: payment.amount,
      method: payment.paymentMethod.name,
      paidAt: payment.createdAt,
      plan: payment.planId,
      appData: {
        'paymentStatus': payment.paymentStatus.name,
        'referenceNumber': payment.referenceNumber,
        'bankReference': payment.bankReference,
        'subscriptionId': payment.subscriptionId,
      },
    );

SubscriptionPaymentRecord subscriptionPaymentFromDocument(
  SubscriptionPaymentDocument payment,
) =>
    SubscriptionPaymentRecord(
      transactionId: payment.id,
      gymId: payment.gymId,
      subscriptionId: payment.appData['subscriptionId'] as String? ??
          'subscription_${payment.gymId}',
      planId: payment.plan,
      amount: payment.amount.toInt(),
      paymentMethod: _enumValue(
        SubscriptionPaymentMethod.values,
        payment.method,
        SubscriptionPaymentMethod.gcash,
      ),
      paymentStatus: _enumValue(
        SubscriptionPaymentStatus.values,
        payment.appData['paymentStatus'] as String?,
        SubscriptionPaymentStatus.successful,
      ),
      referenceNumber: payment.appData['referenceNumber'] as String? ?? '',
      createdAt: payment.paidAt,
      bankReference: payment.appData['bankReference'] as String?,
    );

abstract final class AtlasMonthlyPlanId {
  static const value = 'atlas-monthly';
}
