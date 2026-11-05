import 'atlas_models.dart';

enum SubscriptionStatus {
  freeTrial,
  active,
  paymentPending,
  expired,
  cancelled,
}

class GymRecord {
  final String gymId;
  final String gymName;
  final String gymEmail;
  final String contactNumber;
  final String address;
  final String? gymType;
  final String? logoPath;
  final String ownerId;
  final DateTime createdAt;
  final DateTime trialStartDate;
  final DateTime trialEndDate;
  final SubscriptionStatus subscriptionStatus;
  final String? subscriptionId;
  final String? subscriptionPlanId;
  final DateTime? subscriptionStartDate;
  final DateTime? nextBillingDate;
  final DateTime? expirationDate;

  const GymRecord({
    required this.gymId,
    required this.gymName,
    required this.gymEmail,
    required this.contactNumber,
    required this.address,
    this.gymType,
    this.logoPath,
    required this.ownerId,
    required this.createdAt,
    required this.trialStartDate,
    required this.trialEndDate,
    this.subscriptionStatus = SubscriptionStatus.freeTrial,
    this.subscriptionId,
    this.subscriptionPlanId,
    this.subscriptionStartDate,
    this.nextBillingDate,
    this.expirationDate,
  });

  Map<String, Object?> toJson() => {
        'gymId': gymId,
        'gymName': gymName,
        'gymEmail': gymEmail,
        'contactNumber': contactNumber,
        'address': address,
        'gymType': gymType,
        'logoPath': logoPath,
        'ownerId': ownerId,
        'createdAt': createdAt.toIso8601String(),
        'trialStartDate': trialStartDate.toIso8601String(),
        'trialEndDate': trialEndDate.toIso8601String(),
        'subscriptionStatus': subscriptionStatus.name,
        'subscriptionId': subscriptionId,
        'subscriptionPlanId': subscriptionPlanId,
        'subscriptionStartDate': subscriptionStartDate?.toIso8601String(),
        'nextBillingDate': nextBillingDate?.toIso8601String(),
        'expirationDate': expirationDate?.toIso8601String(),
      };

  factory GymRecord.fromJson(Map<String, dynamic> json) {
    final createdAt = DateTime.parse(json['createdAt'] as String);
    final trialStartDate = json['trialStartDate'] == null
        ? DateTime.now()
        : DateTime.parse(json['trialStartDate'] as String);
    return GymRecord(
      gymId: json['gymId'] as String,
      gymName: json['gymName'] as String,
      gymEmail: json['gymEmail'] as String,
      contactNumber: json['contactNumber'] as String,
      address: json['address'] as String,
      gymType: json['gymType'] as String?,
      logoPath: json['logoPath'] as String?,
      ownerId: json['ownerId'] as String,
      createdAt: createdAt,
      trialStartDate: trialStartDate,
      trialEndDate: json['trialEndDate'] == null
          ? trialStartDate.add(const Duration(days: 7))
          : DateTime.parse(json['trialEndDate'] as String),
      subscriptionStatus: SubscriptionStatus.values.byName(
        json['subscriptionStatus'] as String? ?? 'freeTrial',
      ),
      subscriptionId: json['subscriptionId'] as String?,
      subscriptionPlanId: json['subscriptionPlanId'] as String?,
      subscriptionStartDate: json['subscriptionStartDate'] == null
          ? null
          : DateTime.parse(json['subscriptionStartDate'] as String),
      nextBillingDate: json['nextBillingDate'] == null
          ? null
          : DateTime.parse(json['nextBillingDate'] as String),
      expirationDate: json['expirationDate'] == null
          ? null
          : DateTime.parse(json['expirationDate'] as String),
    );
  }

  GymRecord copyWith({
    SubscriptionStatus? subscriptionStatus,
    String? subscriptionId,
    String? subscriptionPlanId,
    DateTime? subscriptionStartDate,
    DateTime? nextBillingDate,
    DateTime? expirationDate,
  }) =>
      GymRecord(
        gymId: gymId,
        gymName: gymName,
        gymEmail: gymEmail,
        contactNumber: contactNumber,
        address: address,
        gymType: gymType,
        logoPath: logoPath,
        ownerId: ownerId,
        createdAt: createdAt,
        trialStartDate: trialStartDate,
        trialEndDate: trialEndDate,
        subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
        subscriptionId: subscriptionId ?? this.subscriptionId,
        subscriptionPlanId: subscriptionPlanId ?? this.subscriptionPlanId,
        subscriptionStartDate:
            subscriptionStartDate ?? this.subscriptionStartDate,
        nextBillingDate: nextBillingDate ?? this.nextBillingDate,
        expirationDate: expirationDate ?? this.expirationDate,
      );
}

class AtlasAccount {
  final String userId;
  final String fullName;
  final String email;
  final String? username;
  final String contactNumber;
  final String? coachSpecialty;
  final String? avatarUrl;
  final UserRole role;
  final String gymId;
  final bool isActive;
  final bool passwordChangeRequired;
  final String passwordSalt;
  final String passwordHash;

  const AtlasAccount({
    required this.userId,
    required this.fullName,
    required this.email,
    this.username,
    required this.contactNumber,
    this.coachSpecialty,
    this.avatarUrl,
    required this.role,
    required this.gymId,
    this.isActive = true,
    this.passwordChangeRequired = false,
    required this.passwordSalt,
    required this.passwordHash,
  });

  AtlasAccount copyWith({
    String? fullName,
    String? email,
    String? contactNumber,
    String? coachSpecialty,
    String? avatarUrl,
    bool clearAvatarUrl = false,
    bool? isActive,
    bool? passwordChangeRequired,
    String? passwordSalt,
    String? passwordHash,
  }) =>
      AtlasAccount(
        userId: userId,
        fullName: fullName ?? this.fullName,
        email: email ?? this.email,
        username: username,
        contactNumber: contactNumber ?? this.contactNumber,
        coachSpecialty: coachSpecialty ?? this.coachSpecialty,
        avatarUrl: clearAvatarUrl ? null : avatarUrl ?? this.avatarUrl,
        role: role,
        gymId: gymId,
        isActive: isActive ?? this.isActive,
        passwordChangeRequired:
            passwordChangeRequired ?? this.passwordChangeRequired,
        passwordSalt: passwordSalt ?? this.passwordSalt,
        passwordHash: passwordHash ?? this.passwordHash,
      );

  Map<String, Object?> toJson() => {
        'userId': userId,
        'fullName': fullName,
        'email': email,
        'username': username,
        'contactNumber': contactNumber,
        'coachSpecialty': coachSpecialty,
        'avatarUrl': avatarUrl,
        'role': role.name,
        'gymId': gymId,
        'isActive': isActive,
        'passwordChangeRequired': passwordChangeRequired,
        'passwordSalt': passwordSalt,
        'passwordHash': passwordHash,
      };

  factory AtlasAccount.fromJson(Map<String, dynamic> json) => AtlasAccount(
        userId: json['userId'] as String,
        fullName: json['fullName'] as String,
        email: json['email'] as String,
        username: json['username'] as String?,
        contactNumber: json['contactNumber'] as String,
        coachSpecialty: json['coachSpecialty'] as String?,
        avatarUrl: json['avatarUrl'] as String?,
        role: UserRole.values.byName(json['role'] as String),
        gymId: json['gymId'] as String,
        isActive: json['isActive'] as bool? ?? true,
        passwordChangeRequired:
            json['passwordChangeRequired'] as bool? ?? false,
        passwordSalt: json['passwordSalt'] as String,
        passwordHash: json['passwordHash'] as String,
      );
}
