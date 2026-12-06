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

  Future<List<AtlasScheduleDocument>> fetchForCoachBefore(
    String gymId,
    String coachId,
    DateTime endAt,
  ) async {
    final snapshot = await _schedules
        .where('gymId', isEqualTo: gymId)
        .where('coachId', isEqualTo: coachId)
        .where('startAt', isLessThan: endAt)
        .get(const GetOptions(source: Source.server));
    return snapshot.docs.map(AtlasScheduleDocument.fromDoc).toList();
  }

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

  Future<void> cancel(String scheduleId) async {
    final scheduleRef = _schedules.doc(scheduleId);
    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(scheduleRef);
      if (!snapshot.exists) {
        throw StateError('The session no longer exists.');
      }
      final status = snapshot.data()?['status'];
      if (status == 'completed') {
        throw StateError('A completed session cannot be cancelled.');
      }
      if (status == 'cancelled') {
        throw StateError('This session is already cancelled.');
      }
      transaction.update(scheduleRef, {
        'status': 'cancelled',
        'appStatus': 'cancelled',
      });
    });
  }

  Future<void> delete(String scheduleId) => _schedules.doc(scheduleId).delete();
}
