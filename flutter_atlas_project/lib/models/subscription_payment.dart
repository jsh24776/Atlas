enum SubscriptionPaymentMethod {
  gcash,
  maya,
  bankTransfer,
}

enum SubscriptionPaymentStatus {
  successful,
  pending,
  failed,
  cancelled,
}

class SubscriptionPaymentRecord {
  final String transactionId;
  final String gymId;
  final String subscriptionId;
  final String planId;
  final int amount;
  final SubscriptionPaymentMethod paymentMethod;
  final SubscriptionPaymentStatus paymentStatus;
  final String referenceNumber;
  final DateTime createdAt;
  final bool demoTransaction;
  final String? bankReference;
  final String? proofPath;

  const SubscriptionPaymentRecord({
    required this.transactionId,
    required this.gymId,
    required this.subscriptionId,
    required this.planId,
    required this.amount,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.referenceNumber,
    required this.createdAt,
    this.demoTransaction = true,
    this.bankReference,
    this.proofPath,
  });

  Map<String, Object?> toJson() => {
        'transactionId': transactionId,
        'gymId': gymId,
        'subscriptionId': subscriptionId,
        'planId': planId,
        'amount': amount,
        'paymentMethod': paymentMethod.name,
        'paymentStatus': paymentStatus.name,
        'referenceNumber': referenceNumber,
        'createdAt': createdAt.toIso8601String(),
        'demoTransaction': demoTransaction,
        'bankReference': bankReference,
        'proofPath': proofPath,
      };

  factory SubscriptionPaymentRecord.fromJson(Map<String, dynamic> json) =>
      SubscriptionPaymentRecord(
        transactionId: json['transactionId'] as String,
        gymId: json['gymId'] as String,
        subscriptionId: json['subscriptionId'] as String,
        planId: json['planId'] as String,
        amount: json['amount'] as int,
        paymentMethod: SubscriptionPaymentMethod.values.byName(
          json['paymentMethod'] as String,
        ),
        paymentStatus: SubscriptionPaymentStatus.values.byName(
          json['paymentStatus'] as String,
        ),
        referenceNumber: json['referenceNumber'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        demoTransaction: json['demoTransaction'] as bool? ?? true,
        bankReference: json['bankReference'] as String?,
        proofPath: json['proofPath'] as String?,
      );
}
