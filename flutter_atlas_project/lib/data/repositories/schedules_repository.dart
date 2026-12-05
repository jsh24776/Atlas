import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/firestore_models.dart';
import 'firestore_repository_helpers.dart';

class SchedulesRepository {
  SchedulesRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _schedules =>
      _firestore.collection('schedules');

  Stream<List<AtlasScheduleDocument>> watchByGym(String gymId) =>
      watchMappedDocuments(
        _schedules.where('gymId', isEqualTo: gymId).orderBy('startAt'),
        AtlasScheduleDocument.fromDoc,
      );

  Stream<List<AtlasScheduleDocument>> watchForCoach(
          String gymId, String coachId) =>
      watchMappedDocuments(
        _schedules
            .where('gymId', isEqualTo: gymId)
            .where('coachId', isEqualTo: coachId)
            .orderBy('startAt'),
        AtlasScheduleDocument.fromDoc,
      );

  Future<String> create(AtlasScheduleDocument schedule, {String? id}) =>
      createMappedDocument(
        _schedules,
        schedule,
        (value) => value.toMap(),
        id: id ?? (schedule.id.isEmpty ? null : schedule.id),
      );

  Future<void> update(AtlasScheduleDocument schedule) =>
      _schedules.doc(schedule.id).update(schedule.toMap());

  Future<void> updateStatus(
    String scheduleId, {
    required String status,
    required String appStatus,
  }) =>
      _schedules.doc(scheduleId).update({
        'status': status,
        'appStatus': appStatus,
      });

  Future<void> delete(String scheduleId) => _schedules.doc(scheduleId).delete();
}
