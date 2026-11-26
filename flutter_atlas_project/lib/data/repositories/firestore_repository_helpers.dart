import 'package:cloud_firestore/cloud_firestore.dart';

Stream<List<T>> watchMappedDocuments<T>(
  Query<Map<String, dynamic>> query,
  T Function(DocumentSnapshot<Map<String, dynamic>> doc) fromDoc,
) =>
    query.snapshots().map(
          (snapshot) => snapshot.docs.map(fromDoc).toList(growable: false),
        );

Future<String> createMappedDocument<T>(
  CollectionReference<Map<String, dynamic>> collection,
  T value,
  Map<String, Object?> Function(T value) toMap, {
  String? id,
  bool setCreatedAtServerTimestamp = false,
}) async {
  final reference = id == null ? collection.doc() : collection.doc(id);
  final data = Map<String, dynamic>.from(toMap(value));
  if (setCreatedAtServerTimestamp) {
    data['createdAt'] = FieldValue.serverTimestamp();
  }
  await reference.set(data);
  return reference.id;
}

Map<String, Object?> withoutCreatedAt(Map<String, Object?> data) {
  final result = Map<String, Object?>.from(data)..remove('createdAt');
  return result;
}
