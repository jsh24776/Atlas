enum UserRole { admin, coach }

enum SessionStatus { pending, inProgress, completed, cancelled }

enum WorkoutType { push, pull, legs, upper, lower, fullBody, cardio, rest }

enum CommissionType { percentage, fixedPerSession }

enum PaymentStatus { paid, pending, partial, refunded }

enum CommissionStatus { pending, approved, paid }

class ExerciseSetResult {
  final int reps;
  final double weightKg;

  ExerciseSetResult({required this.reps, required this.weightKg}) {
    if (reps < 0 || !weightKg.isFinite || weightKg < 0) {
      throw ArgumentError(
        'Set results require nonnegative reps and a finite, nonnegative weight.',
      );
    }
  }

  Map<String, Object?> toJson() => {
        'reps': reps,
        'weightKg': weightKg,
      };

  factory ExerciseSetResult.fromJson(Map<String, dynamic> json) {
    final reps = json['reps'];
    final weightKg = json['weightKg'];
    if (reps is! int || weightKg is! num) {
      throw const FormatException('Invalid recorded exercise set.');
    }
    return ExerciseSetResult(reps: reps, weightKg: weightKg.toDouble());
  }
}

class Exercise {
  final String id;
  final String name;
  final String muscleGroup;
  final int targetSets;
  final String targetReps;
  final double targetWeightKg;
  final int restSeconds; // Default 120s (2:00)
  int completedSets;
  final List<ExerciseSetResult> completedSetResults;
  final bool hasRecordedSetResults;

  Exercise({
    required this.id,
    required this.name,
    required this.muscleGroup,
    this.targetSets = 3,
    this.targetReps = '8-12',
    this.targetWeightKg = 80.0,
    this.restSeconds = 120,
    this.completedSets = 0,
    List<ExerciseSetResult>? completedSetResults,
    this.hasRecordedSetResults = false,
  }) : completedSetResults =
            List<ExerciseSetResult>.of(completedSetResults ?? const []);

  Exercise copyWith({
    String? id,
    String? name,
    String? muscleGroup,
    int? targetSets,
    String? targetReps,
    double? targetWeightKg,
    int? restSeconds,
    int? completedSets,
    List<ExerciseSetResult>? completedSetResults,
    bool? hasRecordedSetResults,
  }) {
    return Exercise(
      id: id ?? this.id,
      name: name ?? this.name,
      muscleGroup: muscleGroup ?? this.muscleGroup,
      targetSets: targetSets ?? this.targetSets,
      targetReps: targetReps ?? this.targetReps,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      restSeconds: restSeconds ?? this.restSeconds,
      completedSets: completedSets ?? this.completedSets,
      completedSetResults: completedSetResults ?? this.completedSetResults,
      hasRecordedSetResults:
          hasRecordedSetResults ?? this.hasRecordedSetResults,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'muscleGroup': muscleGroup,
        'targetSets': targetSets,
        'targetReps': targetReps,
        'targetWeightKg': targetWeightKg,
        'restSeconds': restSeconds,
        'completedSets': completedSets,
        'completedSetResults':
            completedSetResults.map((result) => result.toJson()).toList(),
        'hasRecordedSetResults': hasRecordedSetResults,
      };

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
        id: json['id'] as String,
        name: json['name'] as String,
        muscleGroup: json['muscleGroup'] as String,
        targetSets: json['targetSets'] as int? ?? 3,
        targetReps: json['targetReps'] as String? ?? '8-12',
        targetWeightKg: (json['targetWeightKg'] as num?)?.toDouble() ?? 80,
        restSeconds: json['restSeconds'] as int? ?? 120,
        completedSets: json['completedSets'] as int? ?? 0,
        completedSetResults: (json['completedSetResults'] as List<dynamic>?)
                ?.map((item) =>
                    ExerciseSetResult.fromJson(item as Map<String, dynamic>))
                .toList() ??
            const [],
        hasRecordedSetResults: json['hasRecordedSetResults'] as bool? ??
            json.containsKey('completedSetResults'),
      );
}

class WeightLog {
  final DateTime date;
  final double weightKg;

  const WeightLog({required this.date, required this.weightKg});

  Map<String, Object?> toJson() => {
        'date': date.toIso8601String(),
        'weightKg': weightKg,
      };

  factory WeightLog.fromJson(Map<String, dynamic> json) => WeightLog(
        date: DateTime.parse(json['date'] as String),
        weightKg: (json['weightKg'] as num).toDouble(),
      );
}

class Coach {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String specialty;
  final String? avatarUrl;
  final String? photoBase64;
  final bool isActive;
  final CommissionType commissionType;
  final double commissionRate; // e.g. 0.40 for 40% or 500.0 for ₱500/session
  final DateTime joinedDate;
  final List<String> certifications;

  Coach({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.specialty,
    this.avatarUrl,
    this.photoBase64,
    this.isActive = true,
    this.commissionType = CommissionType.percentage,
    this.commissionRate = 0.40,
    required this.joinedDate,
    this.certifications = const ['NSCA-CSCS', 'CPR/AED'],
  });

  Coach copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? specialty,
    String? avatarUrl,
    bool clearAvatarUrl = false,
    String? photoBase64,
    bool clearPhotoBase64 = false,
    bool? isActive,
    CommissionType? commissionType,
    double? commissionRate,
    DateTime? joinedDate,
    List<String>? certifications,
  }) {
    return Coach(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      specialty: specialty ?? this.specialty,
      avatarUrl: clearAvatarUrl ? null : avatarUrl ?? this.avatarUrl,
      photoBase64: clearPhotoBase64 ? null : photoBase64 ?? this.photoBase64,
      isActive: isActive ?? this.isActive,
      commissionType: commissionType ?? this.commissionType,
      commissionRate: commissionRate ?? this.commissionRate,
      joinedDate: joinedDate ?? this.joinedDate,
      certifications: certifications ?? this.certifications,
    );
  }
}

class SessionPackage {
  final String id;
  final String title;
  final int totalSessions;
  final double price;
  final bool isActive;
  final String description;

  const SessionPackage({
    required this.id,
    required this.title,
    required this.totalSessions,
    required this.price,
    this.isActive = true,
    required this.description,
  });

  double get pricePerSession => totalSessions > 0 ? price / totalSessions : 0.0;
}

class PaymentRecord {
  final String id;
  final String clientId;
  final String clientName;
  final String packageId;
  final String packageTitle;
  final double amount;
  PaymentStatus status;
  final DateTime date;
  final String paymentMethod; // e.g., "Credit Card", "Bank Wire", "Cash"

  PaymentRecord({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.packageId,
    required this.packageTitle,
    required this.amount,
    required this.status,
    required this.date,
    this.paymentMethod = 'Credit Card',
  });
}

class CommissionRecord {
  final String id;
  final String coachId;
  final String coachName;
  final String sessionId;
  final String clientName;
  final double sessionRevenue;
  final double commissionAmount;
  CommissionStatus status;
  final DateTime createdAt;
  DateTime? paidAt;

  CommissionRecord({
    required this.id,
    required this.coachId,
    required this.coachName,
    required this.sessionId,
    required this.clientName,
    required this.sessionRevenue,
    required this.commissionAmount,
    this.status = CommissionStatus.pending,
    required this.createdAt,
    this.paidAt,
  });
}

class Client {
  final String id;
  final String name;
  final int age;
  final double weightKg;
  final String level; // Beginner, Intermediate, Advanced, Elite
  final String goal;
  final String phone;
  final String email;
  final WorkoutType currentWorkoutType;
  final List<WeightLog> weightHistory;
  final List<String> pastWorkouts;
  final List<Exercise> assignedExercises;
  final String? restrictions;
  final String coachId;
  final String packageId;
  final String? assignedWorkoutProgramId;
  final String? assignedWorkoutProgramTitle;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool isActive;
  final int totalSessionsPurchased;
  int remainingSessions;
  int completedSessionsCount;
  PaymentStatus paymentStatus;

  Client({
    required this.id,
    required this.name,
    required this.age,
    required this.weightKg,
    required this.level,
    required this.goal,
    required this.phone,
    required this.email,
    required this.currentWorkoutType,
    required this.weightHistory,
    required this.pastWorkouts,
    required this.assignedExercises,
    this.restrictions,
    this.coachId = 'coach_alex',
    this.packageId = 'pkg_10',
    this.assignedWorkoutProgramId,
    this.assignedWorkoutProgramTitle,
    this.startDate,
    this.endDate,
    this.isActive = true,
    this.totalSessionsPurchased = 10,
    this.remainingSessions = 6,
    this.completedSessionsCount = 4,
    this.paymentStatus = PaymentStatus.paid,
  });

  bool get isLowOnSessions => remainingSessions <= 2;

  Client copyWith({
    String? id,
    String? name,
    int? age,
    double? weightKg,
    String? level,
    String? goal,
    String? phone,
    String? email,
    WorkoutType? currentWorkoutType,
    List<WeightLog>? weightHistory,
    List<String>? pastWorkouts,
    List<Exercise>? assignedExercises,
    String? restrictions,
    String? coachId,
    String? packageId,
    String? assignedWorkoutProgramId,
    String? assignedWorkoutProgramTitle,
    DateTime? startDate,
    DateTime? endDate,
    bool? isActive,
    int? totalSessionsPurchased,
    int? remainingSessions,
    int? completedSessionsCount,
    PaymentStatus? paymentStatus,
  }) {
    return Client(
      id: id ?? this.id,
      name: name ?? this.name,
      age: age ?? this.age,
      weightKg: weightKg ?? this.weightKg,
      level: level ?? this.level,
      goal: goal ?? this.goal,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      currentWorkoutType: currentWorkoutType ?? this.currentWorkoutType,
      weightHistory: weightHistory ?? this.weightHistory,
      pastWorkouts: pastWorkouts ?? this.pastWorkouts,
      assignedExercises: assignedExercises ?? this.assignedExercises,
      restrictions: restrictions ?? this.restrictions,
      coachId: coachId ?? this.coachId,
      packageId: packageId ?? this.packageId,
      assignedWorkoutProgramId:
          assignedWorkoutProgramId ?? this.assignedWorkoutProgramId,
      assignedWorkoutProgramTitle:
          assignedWorkoutProgramTitle ?? this.assignedWorkoutProgramTitle,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isActive: isActive ?? this.isActive,
      totalSessionsPurchased:
          totalSessionsPurchased ?? this.totalSessionsPurchased,
      remainingSessions: remainingSessions ?? this.remainingSessions,
      completedSessionsCount:
          completedSessionsCount ?? this.completedSessionsCount,
      paymentStatus: paymentStatus ?? this.paymentStatus,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'age': age,
        'weightKg': weightKg,
        'level': level,
        'goal': goal,
        'phone': phone,
        'email': email,
        'currentWorkoutType': currentWorkoutType.name,
        'weightHistory': weightHistory.map((item) => item.toJson()).toList(),
        'pastWorkouts': pastWorkouts,
        'assignedExercises':
            assignedExercises.map((item) => item.toJson()).toList(),
        'restrictions': restrictions,
        'coachId': coachId,
        'packageId': packageId,
        'startDate': startDate?.toIso8601String(),
        'endDate': endDate?.toIso8601String(),
        'isActive': isActive,
        'totalSessionsPurchased': totalSessionsPurchased,
        'remainingSessions': remainingSessions,
        'completedSessionsCount': completedSessionsCount,
        'paymentStatus': paymentStatus.name,
      };

  factory Client.fromJson(Map<String, dynamic> json) => Client(
        id: json['id'] as String,
        name: json['name'] as String,
        age: json['age'] as int,
        weightKg: (json['weightKg'] as num).toDouble(),
        level: json['level'] as String,
        goal: json['goal'] as String,
        phone: json['phone'] as String,
        email: json['email'] as String,
        currentWorkoutType: WorkoutType.values.byName(
          json['currentWorkoutType'] as String,
        ),
        weightHistory: (json['weightHistory'] as List<dynamic>)
            .map((item) => WeightLog.fromJson(item as Map<String, dynamic>))
            .toList(),
        pastWorkouts: (json['pastWorkouts'] as List<dynamic>).cast<String>(),
        assignedExercises: (json['assignedExercises'] as List<dynamic>)
            .map((item) => Exercise.fromJson(item as Map<String, dynamic>))
            .toList(),
        restrictions: json['restrictions'] as String?,
        coachId: json['coachId'] as String? ?? 'coach_alex',
        packageId: json['packageId'] as String? ?? 'pkg_10',
        startDate: json['startDate'] == null
            ? null
            : DateTime.parse(json['startDate'] as String),
        endDate: json['endDate'] == null
            ? null
            : DateTime.parse(json['endDate'] as String),
        isActive: json['isActive'] as bool? ?? true,
        totalSessionsPurchased: json['totalSessionsPurchased'] as int? ?? 10,
        remainingSessions: json['remainingSessions'] as int? ?? 6,
        completedSessionsCount: json['completedSessionsCount'] as int? ?? 4,
        paymentStatus: PaymentStatus.values.byName(
          json['paymentStatus'] as String? ?? 'paid',
        ),
      );
}

class CoachingSession {
  final String id;
  final String clientId;
  final String clientName;
  final String coachId;
  final WorkoutType workoutType;
  final String? workoutProgramId;
  final String? workoutProgramTitle;
  final List<Exercise>? workoutExercises;
  final DateTime date;
  final String startTime; // "07:00"
  final int durationMinutes;
  SessionStatus status;
  final String location;
  final String? notes;
  final double sessionValue;

  CoachingSession({
    required this.id,
    required this.clientId,
    required this.clientName,
    this.coachId = 'coach_alex',
    required this.workoutType,
    this.workoutProgramId,
    this.workoutProgramTitle,
    this.workoutExercises,
    required this.date,
    required this.startTime,
    required this.durationMinutes,
    this.status = SessionStatus.pending,
    this.location = 'Bay 1',
    this.notes,
    this.sessionValue = 85.0,
  });

  CoachingSession copyWith({
    double? sessionValue,
    SessionStatus? status,
    List<Exercise>? workoutExercises,
  }) =>
      CoachingSession(
        id: id,
        clientId: clientId,
        clientName: clientName,
        coachId: coachId,
        workoutType: workoutType,
        workoutProgramId: workoutProgramId,
        workoutProgramTitle: workoutProgramTitle,
        workoutExercises: workoutExercises ?? this.workoutExercises,
        date: date,
        startTime: startTime,
        durationMinutes: durationMinutes,
        status: status ?? this.status,
        location: location,
        notes: notes,
        sessionValue: sessionValue ?? this.sessionValue,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'clientId': clientId,
        'clientName': clientName,
        'coachId': coachId,
        'workoutType': workoutType.name,
        'workoutProgramId': workoutProgramId,
        'workoutProgramTitle': workoutProgramTitle,
        'workoutExercises':
            workoutExercises?.map((exercise) => exercise.toJson()).toList(),
        'date': date.toIso8601String(),
        'startTime': startTime,
        'durationMinutes': durationMinutes,
        'status': status.name,
        'location': location,
        'notes': notes,
        'sessionValue': sessionValue,
      };

  factory CoachingSession.fromJson(Map<String, dynamic> json) =>
      CoachingSession(
        id: json['id'] as String,
        clientId: json['clientId'] as String,
        clientName: json['clientName'] as String,
        coachId: json['coachId'] as String? ?? 'coach_alex',
        workoutType: WorkoutType.values.byName(
          json['workoutType'] as String,
        ),
        workoutProgramId: json['workoutProgramId'] as String?,
        workoutProgramTitle: json['workoutProgramTitle'] as String?,
        workoutExercises: (json['workoutExercises'] as List<dynamic>?)
            ?.map((item) => Exercise.fromJson(item as Map<String, dynamic>))
            .toList(),
        date: DateTime.parse(json['date'] as String),
        startTime: json['startTime'] as String,
        durationMinutes: json['durationMinutes'] as int,
        status: SessionStatus.values.byName(
          json['status'] as String? ?? 'pending',
        ),
        location: json['location'] as String? ?? 'Bay 1',
        notes: json['notes'] as String?,
        sessionValue: (json['sessionValue'] as num?)?.toDouble() ?? 85.0,
      );
}

class WorkoutTemplate {
  final String id;
  final String title;
  final String description;
  final WorkoutType focus;
  final int durationMinutes;
  final String difficulty; // Beginner, Intermediate, Advanced, Elite
  final List<Exercise> exercises;
  final String? coachId;
  final String clientId;
  final String? sourceTemplateId;
  final String? sourceProgramId;

  WorkoutTemplate({
    required this.id,
    required this.title,
    required this.description,
    required this.focus,
    required this.durationMinutes,
    required this.difficulty,
    required this.exercises,
    this.coachId,
    this.clientId = '',
    this.sourceTemplateId,
    this.sourceProgramId,
  });

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'focus': focus.name,
        'durationMinutes': durationMinutes,
        'difficulty': difficulty,
        'exercises': exercises.map((exercise) => exercise.toJson()).toList(),
        'coachId': coachId,
        'clientId': clientId,
        'sourceTemplateId': sourceTemplateId,
        'sourceProgramId': sourceProgramId,
      };

  factory WorkoutTemplate.fromJson(Map<String, dynamic> json) =>
      WorkoutTemplate(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        focus: WorkoutType.values.byName(json['focus'] as String),
        durationMinutes: json['durationMinutes'] as int,
        difficulty: json['difficulty'] as String,
        exercises: (json['exercises'] as List<dynamic>)
            .map((item) => Exercise.fromJson(item as Map<String, dynamic>))
            .toList(),
        coachId: json['coachId'] as String?,
        clientId: json['clientId'] as String? ?? '',
        sourceTemplateId: json['sourceTemplateId'] as String?,
        sourceProgramId: json['sourceProgramId'] as String?,
      );
}
