import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/firestore_models.dart';
import 'firestore_repository_helpers.dart';

class PackagesRepository {
  PackagesRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _packages =>
      _firestore.collection('packages');

  Stream<List<AtlasPackageDocument>> watchByGym(String gymId) =>
      watchMappedDocuments(
        _packages.where('gymId', isEqualTo: gymId),
        AtlasPackageDocument.fromDoc,
      );

  Future<AtlasPackageDocument?> get(String packageId) async {
    final doc = await _packages.doc(packageId).get();
    return doc.exists ? AtlasPackageDocument.fromDoc(doc) : null;
  }

  Future<String> create(AtlasPackageDocument package, {String? id}) =>
      createMappedDocument(
        _packages,
        package,
        (value) => value.toMap(),
        id: id ?? (package.id.isEmpty ? null : package.id),
      );

  Future<void> update(AtlasPackageDocument package) =>
      _packages.doc(package.id).update(package.toMap());

  Future<void> delete(String packageId) => _packages.doc(packageId).delete();
}
