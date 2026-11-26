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