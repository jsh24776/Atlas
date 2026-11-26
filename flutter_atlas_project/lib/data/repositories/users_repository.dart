import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/firestore_models.dart';
import 'firestore_repository_helpers.dart';

class UsersRepository {
  UsersRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Future<AtlasUserDocument?> get(String uid) async {
    final doc = await _users.doc(uid).get();
    return doc.exists ? AtlasUserDocument.fromDoc(doc) : null;
  }

  Stream<AtlasUserDocument?> watch(String uid) =>
      _users.doc(uid).snapshots().map(
            (doc) => doc.exists ? AtlasUserDocument.fromDoc(doc) : null,
          );

  Stream<List<AtlasUserDocument>> watchByGym(String gymId) =>
      watchMappedDocuments(
        _users.where('gymId', isEqualTo: gymId),
        AtlasUserDocument.fromDoc,
      );

  Future<void> create(AtlasUserDocument user) async {
    await createMappedDocument(
      _users,
      user,
      (value) => value.toMap(),
      id: user.id,
      setCreatedAtServerTimestamp: true,
    );
  }

  Future<void> update(AtlasUserDocument user) =>
      _users.doc(user.id).update(withoutCreatedAt(user.toMap()));

  Future<void> delete(String uid) => _users.doc(uid).delete();
}
