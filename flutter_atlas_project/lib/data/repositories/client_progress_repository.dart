import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/firestore_models.dart';
import 'firestore_repository_helpers.dart';

class ClientProgressRepository {
  ClientProgressRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _progress(String clientId) =>
      _firestore.collection('clients').doc(clientId).collection('progress');

  Stream<List<ClientProgressDocument>> watchForClient(
          String clientId, String gymId) =>
      watchMappedDocuments(
        _progress(clientId)
            .where('gymId', isEqualTo: gymId)
            .orderBy('date', descending: true),
        ClientProgressDocument.fromDoc,
      );

  Future<String> create(
    String clientId,
    ClientProgressDocument entry, {
    String? id,
  }) =>
      createMappedDocument(
        _progress(clientId),
        entry,
        (value) => value.toMap(),
        id: id ?? (entry.id.isEmpty ? null : entry.id),
      );

  Future<void> update(String clientId, ClientProgressDocument entry) =>
      _progress(clientId).doc(entry.id).update(entry.toMap());

  Future<void> delete(String clientId, String entryId) =>
      _progress(clientId).doc(entryId).delete();
}
