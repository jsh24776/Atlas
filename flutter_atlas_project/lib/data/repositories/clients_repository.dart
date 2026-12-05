import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/firestore_models.dart';
import 'firestore_repository_helpers.dart';

class ClientsRepository {
  ClientsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _clients =>
      _firestore.collection('clients');

  Future<AtlasClientDocument?> get(String clientId) async {
    final doc = await _clients.doc(clientId).get();
    return doc.exists ? AtlasClientDocument.fromDoc(doc) : null;
  }

  Stream<List<AtlasClientDocument>> watchByGym(String gymId) =>
      watchMappedDocuments(
        _clients.where('gymId', isEqualTo: gymId),
        AtlasClientDocument.fromDoc,
      );

  Stream<List<AtlasClientDocument>> watchAssignedToCoach(
          String gymId, String coachId) =>
      watchMappedDocuments(
        _clients
            .where('gymId', isEqualTo: gymId)
            .where('assignedCoachId', isEqualTo: coachId),
        AtlasClientDocument.fromDoc,
      );

  Future<String?> duplicateContact({
    required String gymId,
    required String email,
    required String phone,
    String? excludeClientId,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedPhone = phone.trim();
    final snapshot = await _clients.where('gymId', isEqualTo: gymId).get();
    for (final document in snapshot.docs) {
      if (document.id == excludeClientId) continue;
      final existingEmail =
          (document.data()['email'] as String? ?? '').trim().toLowerCase();
      if (normalizedEmail.isNotEmpty && existingEmail == normalizedEmail) {
        return 'email';
      }
      final existingPhone =
          (document.data()['phone'] as String? ?? '').trim();
      if (normalizedPhone.isNotEmpty && existingPhone == normalizedPhone) {
        return 'phone';
      }
    }
    return null;
  }

  Future<String> create(AtlasClientDocument client, {String? id}) =>
      createMappedDocument(
        _clients,
        client,
        (value) => value.toMap(),
        id: id ?? (client.id.isEmpty ? null : client.id),
        setCreatedAtServerTimestamp: true,
      );

  Future<void> update(AtlasClientDocument client) =>
      _clients.doc(client.id).update(withoutCreatedAt(client.toMap()));

  Future<void> delete(String clientId) => _clients.doc(clientId).delete();
}
