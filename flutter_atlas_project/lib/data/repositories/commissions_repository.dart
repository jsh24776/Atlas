import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/firestore_models.dart';
import 'firestore_repository_helpers.dart';

class CommissionsRepository {
  CommissionsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _commissions =>
      _firestore.collection('commissions');

  Stream<List<AtlasCommissionDocument>> watchByGym(String gymId) =>
      watchMappedDocuments(
        _commissions
            .where('gymId', isEqualTo: gymId)
            .orderBy('createdAt', descending: true),
        AtlasCommissionDocument.fromDoc,
      );

  Stream<List<AtlasCommissionDocument>> watchForCoach(
          String gymId, String coachId) =>
      watchMappedDocuments(
        _commissions
            .where('gymId', isEqualTo: gymId)
            .where('coachId', isEqualTo: coachId)
            .orderBy('createdAt', descending: true),
        AtlasCommissionDocument.fromDoc,
      );

  Future<String> create(AtlasCommissionDocument commission, {String? id}) =>
      createMappedDocument(
        _commissions,
        commission,
        (value) => value.toMap(),
        id: id ?? (commission.id.isEmpty ? null : commission.id),
        setCreatedAtServerTimestamp: true,
      );

  Future<void> update(AtlasCommissionDocument commission) => _commissions
      .doc(commission.id)
      .update(withoutCreatedAt(commission.toMap()));

  Future<void> delete(String commissionId) =>
      _commissions.doc(commissionId).delete();
}
