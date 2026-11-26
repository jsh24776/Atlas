import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/firestore_models.dart';
import 'firestore_repository_helpers.dart';

class GymsRepository {
  GymsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _gyms =>
      _firestore.collection('gyms');

  Future<AtlasGymDocument?> get(String gymId) async {
    final doc = await _gyms.doc(gymId).get();
    return doc.exists ? AtlasGymDocument.fromDoc(doc) : null;
  }

  Stream<AtlasGymDocument?> watch(String gymId) =>
      _gyms.doc(gymId).snapshots().map(
            (doc) => doc.exists ? AtlasGymDocument.fromDoc(doc) : null,
          );

  Future<void> create(AtlasGymDocument gym) async {
    await createMappedDocument(
      _gyms,
      gym,
      (value) => value.toMap(),
      id: gym.id,
      setCreatedAtServerTimestamp: true,
    );
  }

  Future<void> update(AtlasGymDocument gym) =>
      _gyms.doc(gym.id).update(withoutCreatedAt(gym.toMap()));
}
