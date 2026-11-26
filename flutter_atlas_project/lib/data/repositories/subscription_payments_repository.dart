import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/firestore_models.dart';
import 'firestore_repository_helpers.dart';

class SubscriptionPaymentsRepository {
  SubscriptionPaymentsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _payments(String gymId) =>
      _firestore
          .collection('gyms')
          .doc(gymId)
          .collection('subscriptionPayments');

  Stream<List<SubscriptionPaymentDocument>> watchForGym(String gymId) =>
      watchMappedDocuments(
        _payments(gymId)
            .where('gymId', isEqualTo: gymId)
            .orderBy('paidAt', descending: true),
        SubscriptionPaymentDocument.fromDoc,
      );

  Future<String> create(
    String gymId,
    SubscriptionPaymentDocument payment, {
    String? id,
  }) =>
      createMappedDocument(
        _payments(gymId),
        payment,
        (value) => value.toMap(),
        id: id ?? (payment.id.isEmpty ? null : payment.id),
      );

  Future<void> update(String gymId, SubscriptionPaymentDocument payment) =>
      _payments(gymId).doc(payment.id).update(payment.toMap());

  Future<void> delete(String gymId, String paymentId) =>
      _payments(gymId).doc(paymentId).delete();
}
