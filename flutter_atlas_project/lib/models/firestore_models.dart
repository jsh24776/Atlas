import 'package:cloud_firestore/cloud_firestore.dart';

DateTime _readDate(Object? value, String field) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  throw FormatException('Firestore field "$field" must be a Timestamp.');
}

DateTime? _readOptionalDate(Object? value, String field) =>
    value == null ? null : _readDate(value, field);

Timestamp _writeDate(DateTime value) => Timestamp.fromDate(value);

Map<String, Object?> _extraFields(
  Map<String, dynamic> map,
  Set<String> schemaFields,
) =>
    {
      for (final entry in map.entries)
        if (!schemaFields.contains(entry.key)) entry.key: entry.value,
    };

Map<String, Object?> _exerciseToMap(FirestoreExercise exercise) => {
      ...exercise.appData,
      'name': exercise.name,
      'sets': exercise.sets,
      'reps': exercise.reps,
      'restSeconds': exercise.restSeconds,
      'notes': exercise.notes,
    };

List<FirestoreExercise> _readExercises(Object? value) {
  if (value == null) return const [];
  return (value as List<dynamic>)
      .map((item) => FirestoreExercise.fromMap(
            Map<String, dynamic>.from(item as Map),
          ))
      .toList(growable: false);
}

/// Firestore representation of `users/{uid}`.
class AtlasUserDocument {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final String role;
  final String gymId;
  final bool isActive;
  final double? commissionRate;
  final String? photoUrl;
  final DateTime? createdAt;
  final Map<String, Object?> appData;

  const AtlasUserDocument({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.role,
    required this.gymId,
    required this.isActive,
    this.commissionRate,
    this.photoUrl,
    this.createdAt,
    this.appData = const {},
  });

  factory AtlasUserDocument.fromMap(Map<String, dynamic> map,
          {required String id}) =>
      AtlasUserDocument(
        id: id,
        name: map['name'] as String,
        email: map['email'] as String,
        phone: map['phone'] as String?,
        role: map['role'] as String,
        gymId: map['gymId'] as String,
        isActive: map['isActive'] as bool,
        commissionRate: (map['commissionRate'] as num?)?.toDouble(),
        photoUrl: map['photoUrl'] as String?,
        createdAt: _readOptionalDate(map['createdAt'], 'createdAt'),
        appData: _extraFields(map, {
          'name',
          'email',
          'phone',
          'role',
          'gymId',
          'isActive',
          'commissionRate',
          'photoUrl',
          'createdAt'
        }),
      );

  factory AtlasUserDocument.fromDoc(
          DocumentSnapshot<Map<String, dynamic>> doc) =>
      AtlasUserDocument.fromMap(doc.data()!, id: doc.id);

  Map<String, Object?> toMap() => {
        ...appData,
        'name': name,
        'email': email,
        'phone': phone,
        'role': role,
        'gymId': gymId,
        'isActive': isActive,
        if (commissionRate != null) 'commissionRate': commissionRate,
        'photoUrl': photoUrl,
        'createdAt': createdAt == null ? null : _writeDate(createdAt!),
      };
}

/// Firestore representation of `gyms/{gymId}`.
class AtlasGymDocument {
  final String id;
  final String name;
  final String ownerUid;
  final String subscriptionPlan;
  final String subscriptionStatus;
  final DateTime trialStartedAt;
  final DateTime trialEndsAt;
  final DateTime? createdAt;
  final Map<String, Object?> appData;

  const AtlasGymDocument({
    required this.id,
    required this.name,
    required this.ownerUid,
    required this.subscriptionPlan,
    required this.subscriptionStatus,
    required this.trialStartedAt,
    required this.trialEndsAt,
    this.createdAt,
    this.appData = const {},
  });

  factory AtlasGymDocument.fromMap(Map<String, dynamic> map,
          {required String id}) =>
      AtlasGymDocument(
        id: id,
        name: map['name'] as String,
        ownerUid: map['ownerUid'] as String,
        subscriptionPlan: map['subscriptionPlan'] as String,
        subscriptionStatus: map['subscriptionStatus'] as String,
        trialStartedAt: _readDate(map['trialStartedAt'], 'trialStartedAt'),
        trialEndsAt: _readDate(map['trialEndsAt'], 'trialEndsAt'),
        createdAt: _readOptionalDate(map['createdAt'], 'createdAt'),
        appData: _extraFields(map, {
          'name',
          'ownerUid',
          'subscriptionPlan',
          'subscriptionStatus',
          'trialStartedAt',
          'trialEndsAt',
          'createdAt'
        }),
      );

  factory AtlasGymDocument.fromDoc(
          DocumentSnapshot<Map<String, dynamic>> doc) =>
      AtlasGymDocument.fromMap(doc.data()!, id: doc.id);

  Map<String, Object?> toMap() => {
        ...appData,
        'name': name,
        'ownerUid': ownerUid,
        'subscriptionPlan': subscriptionPlan,
        'subscriptionStatus': subscriptionStatus,
        'trialStartedAt': _writeDate(trialStartedAt),
        'trialEndsAt': _writeDate(trialEndsAt),
        'createdAt': createdAt == null ? null : _writeDate(createdAt!),
      };
}

/// Firestore representation of `clients/{clientId}`.
class AtlasClientDocument {
  final String id;
  final String gymId;
  final String name;
  final String? phone;
  final String? email;
  final String? packageId;
  final String? assignedCoachId;
  final String status;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? notes;
  final DateTime? createdAt;
  final int sessionsTotal;
  final int sessionsRemaining;
  final Map<String, Object?> appData;

  const AtlasClientDocument({
    required this.id,
    required this.gymId,
    required this.name,
    this.phone,
    this.email,
    this.packageId,
    this.assignedCoachId,
    required this.status,
    this.startDate,
    this.endDate,
    this.notes,
    this.createdAt,
    required this.sessionsTotal,
    required this.sessionsRemaining,
    this.appData = const {},
  });

  factory AtlasClientDocument.fromMap(Map<String, dynamic> map,
          {required String id}) =>
      AtlasClientDocument(
        id: id,
        gymId: map['gymId'] as String,
        name: map['name'] as String,
        phone: map['phone'] as String?,
        email: map['email'] as String?,
        packageId: map['packageId'] as String?,
        assignedCoachId: map['assignedCoachId'] as String?,
        status: map['status'] as String,
        startDate: _readOptionalDate(map['startDate'], 'startDate'),
        endDate: _readOptionalDate(map['endDate'], 'endDate'),
        notes: map['notes'] as String?,
        createdAt: _readOptionalDate(map['createdAt'], 'createdAt'),
        sessionsTotal: map['sessionsTotal'] as int,
        sessionsRemaining: map['sessionsRemaining'] as int,
        appData: _extraFields(map, {
          'gymId',
          'name',
          'phone',
          'email',
          'packageId',
          'assignedCoachId',
          'status',
          'startDate',
          'endDate',
          'notes',
          'createdAt',
          'sessionsTotal',
          'sessionsRemaining'
        }),
      );

  factory AtlasClientDocument.fromDoc(
          DocumentSnapshot<Map<String, dynamic>> doc) =>
      AtlasClientDocument.fromMap(doc.data()!, id: doc.id);

  Map<String, Object?> toMap() => {
        ...appData,
        'gymId': gymId,
        'name': name,
        'phone': phone,
        'email': email,
        'packageId': packageId,
        'assignedCoachId': assignedCoachId,
        'status': status,
        'startDate': startDate == null ? null : _writeDate(startDate!),
        'endDate': endDate == null ? null : _writeDate(endDate!),
        'notes': notes,
        'createdAt': createdAt == null ? null : _writeDate(createdAt!),
        'sessionsTotal': sessionsTotal,
        'sessionsRemaining': sessionsRemaining,
      };
}

/// Firestore representation of `packages/{packageId}`.
class AtlasPackageDocument {
  final String id;
  final String gymId;
  final String name;
  final num price;
  final int durationDays;
  final int sessionsIncluded;
  final bool isActive;
  final Map<String, Object?> appData;

  const AtlasPackageDocument({
    required this.id,
    required this.gymId,
    required this.name,
    required this.price,
    required this.durationDays,
    required this.sessionsIncluded,
    required this.isActive,
    this.appData = const {},
  });

  factory AtlasPackageDocument.fromMap(Map<String, dynamic> map,
          {required String id}) =>
      AtlasPackageDocument(
        id: id,
        gymId: map['gymId'] as String,
        name: map['name'] as String,
        price: map['price'] as num,
        durationDays: map['durationDays'] as int,
        sessionsIncluded: map['sessionsIncluded'] as int,
        isActive: map['isActive'] as bool,
        appData: _extraFields(map, {
          'gymId',
          'name',
          'price',
          'durationDays',
          'sessionsIncluded',
          'isActive'
        }),
      );

  factory AtlasPackageDocument.fromDoc(
          DocumentSnapshot<Map<String, dynamic>> doc) =>
      AtlasPackageDocument.fromMap(doc.data()!, id: doc.id);

  Map<String, Object?> toMap() => {
        ...appData,
        'gymId': gymId,
        'name': name,
        'price': price,
        'durationDays': durationDays,
        'sessionsIncluded': sessionsIncluded,
        'isActive': isActive,
      };
}

/// The shared map shape used in schedule and workout program exercises.
class FirestoreExercise {
  final String name;
  final int sets;
  final String reps;
  final int restSeconds;
  final String? notes;
  final Map<String, Object?> appData;

  const FirestoreExercise({
    required this.name,
    required this.sets,
    required this.reps,
    required this.restSeconds,
    this.notes,
    this.appData = const {},
  });

  factory FirestoreExercise.fromMap(Map<String, dynamic> map) =>
      FirestoreExercise(
        name: map['name'] as String,
        sets: map['sets'] as int,
        reps: map['reps'] as String,
        restSeconds: map['restSeconds'] as int,
        notes: map['notes'] as String?,
        appData:
            _extraFields(map, {'name', 'sets', 'reps', 'restSeconds', 'notes'}),
      );

  Map<String, Object?> toMap() => _exerciseToMap(this);
}

/// Firestore representation of `schedules/{scheduleId}`.
class AtlasScheduleDocument {
  final String id;
  final String gymId;
  final String coachId;
  final String clientId;
  final DateTime startAt;
  final DateTime endAt;
  final String status;
  final String? notes;
  final List<FirestoreExercise> sessionExercises;
  final Map<String, Object?> appData;

  const AtlasScheduleDocument({
    required this.id,
    required this.gymId,
    required this.coachId,
    required this.clientId,
    required this.startAt,
    required this.endAt,
    required this.status,
    this.notes,
    this.sessionExercises = const [],
    this.appData = const {},
  });

  factory AtlasScheduleDocument.fromMap(Map<String, dynamic> map,
          {required String id}) =>
      AtlasScheduleDocument(
        id: id,
        gymId: map['gymId'] as String,
        coachId: map['coachId'] as String,
        clientId: map['clientId'] as String,
        startAt: _readDate(map['startAt'], 'startAt'),
        endAt: _readDate(map['endAt'], 'endAt'),
        status: map['status'] as String,
        notes: map['notes'] as String?,
        sessionExercises: _readExercises(map['sessionExercises']),
        appData: _extraFields(map, {
          'gymId',
          'coachId',
          'clientId',
          'startAt',
          'endAt',
          'status',
          'notes',
          'sessionExercises'
        }),
      );

  factory AtlasScheduleDocument.fromDoc(
          DocumentSnapshot<Map<String, dynamic>> doc) =>
      AtlasScheduleDocument.fromMap(doc.data()!, id: doc.id);

  Map<String, Object?> toMap() => {
        ...appData,
        'gymId': gymId,
        'coachId': coachId,
        'clientId': clientId,
        'startAt': _writeDate(startAt),
        'endAt': _writeDate(endAt),
        'status': status,
        'notes': notes,
        'sessionExercises': sessionExercises.map(_exerciseToMap).toList(),
      };
}

/// Firestore representation of `workoutPrograms/{programId}`.
class AtlasWorkoutProgramDocument {
  final String id;
  final String gymId;
  final String coachId;
  final String clientId;
  final String name;
  final List<FirestoreExercise> exercises;
  final DateTime? createdAt;
  final Map<String, Object?> appData;

  const AtlasWorkoutProgramDocument({
    required this.id,
    required this.gymId,
    required this.coachId,
    required this.clientId,
    required this.name,
    required this.exercises,
    this.createdAt,
    this.appData = const {},
  });

  factory AtlasWorkoutProgramDocument.fromMap(Map<String, dynamic> map,
          {required String id}) =>
      AtlasWorkoutProgramDocument(
        id: id,
        gymId: map['gymId'] as String,
        coachId: map['coachId'] as String,
        clientId: map['clientId'] as String,
        name: map['name'] as String,
        exercises: _readExercises(map['exercises']),
        createdAt: _readOptionalDate(map['createdAt'], 'createdAt'),
        appData: _extraFields(map,
            {'gymId', 'coachId', 'clientId', 'name', 'exercises', 'createdAt'}),
      );

  factory AtlasWorkoutProgramDocument.fromDoc(
          DocumentSnapshot<Map<String, dynamic>> doc) =>
      AtlasWorkoutProgramDocument.fromMap(doc.data()!, id: doc.id);

  Map<String, Object?> toMap() => {
        ...appData,
        'gymId': gymId,
        'coachId': coachId,
        'clientId': clientId,
        'name': name,
        'exercises': exercises.map(_exerciseToMap).toList(),
        'createdAt': createdAt == null ? null : _writeDate(createdAt!),
      };
}

/// Firestore representation of `clients/{clientId}/progress/{entryId}`.
class ClientProgressDocument {
  final String id;
  final String gymId;
  final DateTime date;
  final num weight;
  final num? bodyFat;
  final String? notes;
  final String recordedBy;

  const ClientProgressDocument({
    required this.id,
    required this.gymId,
    required this.date,
    required this.weight,
    this.bodyFat,
    this.notes,
    required this.recordedBy,
  });

  factory ClientProgressDocument.fromMap(Map<String, dynamic> map,
          {required String id}) =>
      ClientProgressDocument(
        id: id,
        gymId: map['gymId'] as String,
        date: _readDate(map['date'], 'date'),
        weight: map['weight'] as num,
        bodyFat: map['bodyFat'] as num?,
        notes: map['notes'] as String?,
        recordedBy: map['recordedBy'] as String,
      );

  factory ClientProgressDocument.fromDoc(
          DocumentSnapshot<Map<String, dynamic>> doc) =>
      ClientProgressDocument.fromMap(doc.data()!, id: doc.id);

  Map<String, Object?> toMap() => {
        'gymId': gymId,
        'date': _writeDate(date),
        'weight': weight,
        'bodyFat': bodyFat,
        'notes': notes,
        'recordedBy': recordedBy,
      };
}

/// Firestore representation of `payments/{paymentId}`.
class AtlasPaymentDocument {
  final String id;
  final String gymId;
  final String clientId;
  final String? packageId;
  final String? coachId;
  final num amount;
  final String method;
  final DateTime paidAt;
  final num commissionAmount;
  final String status;
  final Map<String, Object?> appData;

  const AtlasPaymentDocument({
    required this.id,
    required this.gymId,
    required this.clientId,
    this.packageId,
    this.coachId,
    required this.amount,
    required this.method,
    required this.paidAt,
    required this.commissionAmount,
    required this.status,
    this.appData = const {},
  });

  factory AtlasPaymentDocument.fromMap(Map<String, dynamic> map,
          {required String id}) =>
      AtlasPaymentDocument(
        id: id,
        gymId: map['gymId'] as String,
        clientId: map['clientId'] as String,
        packageId: map['packageId'] as String?,
        coachId: map['coachId'] as String?,
        amount: map['amount'] as num,
        method: map['method'] as String,
        paidAt: _readDate(map['paidAt'], 'paidAt'),
        commissionAmount: map['commissionAmount'] as num,
        status: map['status'] as String,
        appData: _extraFields(map, {
          'gymId',
          'clientId',
          'packageId',
          'coachId',
          'amount',
          'method',
          'paidAt',
          'commissionAmount',
          'status'
        }),
      );

  factory AtlasPaymentDocument.fromDoc(
          DocumentSnapshot<Map<String, dynamic>> doc) =>
      AtlasPaymentDocument.fromMap(doc.data()!, id: doc.id);

  Map<String, Object?> toMap() => {
        ...appData,
        'gymId': gymId,
        'clientId': clientId,
        'packageId': packageId,
        'coachId': coachId,
        'amount': amount,
        'method': method,
        'paidAt': _writeDate(paidAt),
        'commissionAmount': commissionAmount,
        'status': status,
      };
}

/// Firestore representation of `commissions/{commissionId}`.
class AtlasCommissionDocument {
  final String id;
  final String gymId;
  final String coachId;
  final String? sessionId;
  final String? paymentId;
  final num amount;
  final String status;
  final DateTime? createdAt;
  final Map<String, Object?> appData;

  const AtlasCommissionDocument({
    required this.id,
    required this.gymId,
    required this.coachId,
    this.sessionId,
    this.paymentId,
    required this.amount,
    required this.status,
    this.createdAt,
    this.appData = const {},
  });

  factory AtlasCommissionDocument.fromMap(Map<String, dynamic> map,
          {required String id}) =>
      AtlasCommissionDocument(
        id: id,
        gymId: map['gymId'] as String,
        coachId: map['coachId'] as String,
        sessionId: map['sessionId'] as String?,
        paymentId: map['paymentId'] as String?,
        amount: map['amount'] as num,
        status: map['status'] as String,
        createdAt: _readOptionalDate(map['createdAt'], 'createdAt'),
        appData: _extraFields(map, {
          'gymId',
          'coachId',
          'sessionId',
          'paymentId',
          'amount',
          'status',
          'createdAt'
        }),
      );

  factory AtlasCommissionDocument.fromDoc(
          DocumentSnapshot<Map<String, dynamic>> doc) =>
      AtlasCommissionDocument.fromMap(doc.data()!, id: doc.id);

  Map<String, Object?> toMap() => {
        ...appData,
        'gymId': gymId,
        'coachId': coachId,
        'sessionId': sessionId,
        'paymentId': paymentId,
        'amount': amount,
        'status': status,
        'createdAt': createdAt == null ? null : _writeDate(createdAt!),
      };
}

/// Firestore representation of `gyms/{gymId}/subscriptionPayments/{id}`.
class SubscriptionPaymentDocument {
  final String id;
  final String gymId;
  final num amount;
  final String method;
  final DateTime paidAt;
  final String plan;
  final Map<String, Object?> appData;

  const SubscriptionPaymentDocument({
    required this.id,
    required this.gymId,
    required this.amount,
    required this.method,
    required this.paidAt,
    required this.plan,
    this.appData = const {},
  });

  factory SubscriptionPaymentDocument.fromMap(Map<String, dynamic> map,
          {required String id}) =>
      SubscriptionPaymentDocument(
        id: id,
        gymId: map['gymId'] as String,
        amount: map['amount'] as num,
        method: map['method'] as String,
        paidAt: _readDate(map['paidAt'], 'paidAt'),
        plan: map['plan'] as String,
        appData:
            _extraFields(map, {'gymId', 'amount', 'method', 'paidAt', 'plan'}),
      );

  factory SubscriptionPaymentDocument.fromDoc(
          DocumentSnapshot<Map<String, dynamic>> doc) =>
      SubscriptionPaymentDocument.fromMap(doc.data()!, id: doc.id);

  Map<String, Object?> toMap() => {
        ...appData,
        'gymId': gymId,
        'amount': amount,
        'method': method,
        'paidAt': _writeDate(paidAt),
        'plan': plan,
      };
}

/// Firestore representation of `clients/{clientId}/packageHistory/{id}`.
class ClientPackageHistoryDocument {
  final String id;
  final String gymId;
  final String packageId;
  final DateTime startDate;
  final DateTime endDate;
  final num pricePaid;

  const ClientPackageHistoryDocument({
    required this.id,
    required this.gymId,
    required this.packageId,
    required this.startDate,
    required this.endDate,
    required this.pricePaid,
  });

  factory ClientPackageHistoryDocument.fromMap(Map<String, dynamic> map,
          {required String id}) =>
      ClientPackageHistoryDocument(
        id: id,
        gymId: map['gymId'] as String,
        packageId: map['packageId'] as String,
        startDate: _readDate(map['startDate'], 'startDate'),
        endDate: _readDate(map['endDate'], 'endDate'),
        pricePaid: map['pricePaid'] as num,
      );

  factory ClientPackageHistoryDocument.fromDoc(
          DocumentSnapshot<Map<String, dynamic>> doc) =>
      ClientPackageHistoryDocument.fromMap(doc.data()!, id: doc.id);

  Map<String, Object?> toMap() => {
        'gymId': gymId,
        'packageId': packageId,
        'startDate': _writeDate(startDate),
        'endDate': _writeDate(endDate),
        'pricePaid': pricePaid,
      };
}
