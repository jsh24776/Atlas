import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/firestore_models.dart';
import 'firestore_repository_helpers.dart';

class ClientPackageHistoryRepository {
  ClientPackageHistoryRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _history(String clientId) =>
      _firestore
          .collection('clients')
          .doc(clientId)
          .collection('packageHistory');

  Stream<List<ClientPackageHistoryDocument>> watchForClient(
          String clientId, String gymId) =>
      watchMappedDocuments(
        _history(clientId)
            .where('gymId', isEqualTo: gymId)
            .orderBy('startDate', descending: true),
        ClientPackageHistoryDocument.fromDoc,
      );

  Future<String> create(
    String clientId,
    ClientPackageHistoryDocument history, {
    String? id,
  }) =>
      createMappedDocument(
        _history(clientId),
        history,
        (value) => value.toMap(),
        id: id ?? (history.id.isEmpty ? null : history.id),
      );

  Future<void> update(String clientId, ClientPackageHistoryDocument history) =>
      _history(clientId).doc(history.id).update(history.toMap());

  Future<void> delete(String clientId, String historyId) =>
      _history(clientId).doc(historyId).delete();
}
