import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/firestore_models.dart';
import 'firestore_repository_helpers.dart';

class PaymentsRepository {
  PaymentsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _payments =>
      _firestore.collection('payments');

  Stream<List<AtlasPaymentDocument>> watchByGym(String gymId) =>
      watchMappedDocuments(
        _payments
            .where('gymId', isEqualTo: gymId)
            .orderBy('paidAt', descending: true),
        AtlasPaymentDocument.fromDoc,
      );

  Stream<List<AtlasPaymentDocument>> watchForCoach(
          String gymId, String coachId) =>
      watchMappedDocuments(
        _payments
            .where('gymId', isEqualTo: gymId)
            .where('coachId', isEqualTo: coachId)
            .orderBy('paidAt', descending: true),
        AtlasPaymentDocument.fromDoc,
      );

  Future<String> create(AtlasPaymentDocument payment, {String? id}) =>
      createMappedDocument(
        _payments,
        payment,
        (value) => value.toMap(),
        id: id ?? (payment.id.isEmpty ? null : payment.id),
      );

  Future<void> update(AtlasPaymentDocument payment) =>
      _payments.doc(payment.id).update(payment.toMap());

  Future<void> delete(String paymentId) => _payments.doc(paymentId).delete();
}
