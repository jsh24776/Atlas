import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/firestore_models.dart';
import 'firestore_repository_helpers.dart';

class WorkoutProgramsRepository {
  WorkoutProgramsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _programs =>
      _firestore.collection('workoutPrograms');

  Stream<List<AtlasWorkoutProgramDocument>> watchByGym(String gymId) =>
      watchMappedDocuments(
        _programs.where('gymId', isEqualTo: gymId),
        AtlasWorkoutProgramDocument.fromDoc,
      );

  Stream<List<AtlasWorkoutProgramDocument>> watchForCoach(
          String gymId, String coachId) =>
      watchMappedDocuments(
        _programs
            .where('gymId', isEqualTo: gymId)
            .where('coachId', isEqualTo: coachId),
        AtlasWorkoutProgramDocument.fromDoc,
      );

  Future<String> create(AtlasWorkoutProgramDocument program, {String? id}) =>
      createMappedDocument(
        _programs,
        program,
        (value) => value.toMap(),
        id: id ?? (program.id.isEmpty ? null : program.id),
        setCreatedAtServerTimestamp: true,
      );

  Future<void> update(AtlasWorkoutProgramDocument program) =>
      _programs.doc(program.id).update(withoutCreatedAt(program.toMap()));

  Future<void> delete(String programId) => _programs.doc(programId).delete();
}
