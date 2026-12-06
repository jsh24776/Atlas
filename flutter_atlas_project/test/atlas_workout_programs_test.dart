import 'package:atlas/data/atlas_workout_programs.dart';
import 'package:atlas/data/firestore_atlas_mappers.dart';
import 'package:atlas/models/atlas_models.dart';
import 'package:atlas/models/firestore_models.dart';
import 'package:atlas/screens/workouts_screen.dart';
import 'package:atlas/state/atlas_state.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('bundled Atlas programs contain five valid beginner-intermediate plans',
      () {
    final programs = atlasWorkoutTemplates();

    expect(
      programs.map((program) => program.title).toList(),
      ['Atlas Push', 'Atlas Pull', 'Atlas Legs', 'Atlas Upper', 'Atlas Lower'],
    );
    expect(
      programs.map((program) => program.focus).toList(),
      [
        WorkoutType.push,
        WorkoutType.pull,
        WorkoutType.legs,
        WorkoutType.upper,
        WorkoutType.lower,
      ],
    );
    const supportedDifficulties = {'Beginner', 'Intermediate'};
    for (final program in programs) {
      expect(program.exercises, isNotEmpty);
      expect(supportedDifficulties.contains(program.difficulty), isTrue);
      expect(
        program.exercises.every((exercise) =>
            exercise.targetSets > 0 &&
            exercise.targetReps.isNotEmpty &&
            exercise.targetWeightKg == 0),
        isTrue,
      );
    }
    final lower = programs.last;
    expect(lower.exercises.first.name, 'Dumbbell Romanian Deadlift');
    expect(lower.exercises.first.targetSets, 3);
    expect(lower.exercises.first.targetReps, '8-10');
    expect(
      lower.exercises.any((exercise) => exercise.name == 'Trap-Bar Deadlift'),
      isFalse,
    );
  });

  test('Atlas rotation presets reference programs in the intended order', () {
    expect(
      atlasWorkoutRotationPresets.map((preset) => preset.programIds).toList(),
      [
        ['atlas-push', 'atlas-pull', 'atlas-legs'],
        ['atlas-upper', 'atlas-lower'],
      ],
    );
    final programIds =
        atlasWorkoutProgramDefinitions.map((program) => program.id).toSet();
    expect(
      atlasWorkoutRotationPresets.every(
        (preset) => preset.programIds.every(programIds.contains),
      ),
      isTrue,
    );
  });

  test('Atlas and saved-program copies deep-copy exercises and record origin',
      () {
    final source = atlasWorkoutTemplates().first;
    source.exercises.first.completedSets = 2;
    final atlasCopy = copyWorkoutTemplate(
      source,
      id: 'copy-atlas-push',
      sourceTemplateId: source.id,
    );
    final savedCopy = copyWorkoutTemplate(
      source,
      id: 'copy-from-saved',
      sourceProgramId: source.id,
    );

    atlasCopy.exercises.first.completedSets = 1;
    atlasCopy.exercises.removeLast();

    expect(source.exercises.first.completedSets, 2);
    expect(source.exercises, hasLength(5));
    expect(atlasCopy.exercises.first, isNot(same(source.exercises.first)));
    expect(atlasCopy.exercises.first.completedSets, 1);
    expect(savedCopy.exercises.first.completedSets, 0);
    expect(atlasCopy.sourceTemplateId, source.id);
    expect(atlasCopy.sourceProgramId, isNull);
    expect(savedCopy.sourceTemplateId, isNull);
    expect(savedCopy.sourceProgramId, source.id);
    expect(savedCopy.exercises.first.id, 'copy-from-saved_exercise_0');
  });

  test('copy source metadata round-trips through Firestore mapping', () {
    final atlasSource = atlasWorkoutTemplates().first;
    final atlasCopy = copyWorkoutTemplate(
      atlasSource,
      id: 'copy-push',
      sourceTemplateId: 'atlas-push',
    );
    final previousSource = copyWorkoutTemplate(
      atlasSource,
      id: 'coach-program-1',
      sourceTemplateId: atlasSource.id,
    );
    final previousCopy = copyWorkoutTemplate(
      previousSource,
      id: 'copy-from-coach-program',
      sourceProgramId: previousSource.id,
    );
    final atlasDocument = workoutToDocument(
      atlasCopy,
      gymId: 'gym-1',
      coachId: 'coach-1',
    );
    final previousDocument = workoutToDocument(
      previousCopy,
      gymId: 'gym-1',
      coachId: 'coach-1',
    );
    final restoredAtlasCopy = workoutFromDocument(
      AtlasWorkoutProgramDocument.fromMap(
        atlasDocument.toMap(),
        id: atlasDocument.id,
      ),
    );
    final restoredPreviousCopy = workoutFromDocument(
      AtlasWorkoutProgramDocument.fromMap(
        previousDocument.toMap(),
        id: previousDocument.id,
      ),
    );

    expect(restoredAtlasCopy.id, 'copy-push');
    expect(restoredAtlasCopy.sourceTemplateId, 'atlas-push');
    expect(restoredAtlasCopy.sourceProgramId, isNull);
    expect(restoredPreviousCopy.sourceTemplateId, isNull);
    expect(restoredPreviousCopy.sourceProgramId, previousSource.id);
    expect(restoredAtlasCopy.exercises, hasLength(atlasCopy.exercises.length));
    expect(
      restoredAtlasCopy.exercises.first.name,
      atlasCopy.exercises.first.name,
    );
    final jsonRoundTrip = WorkoutTemplate.fromJson(previousCopy.toJson());
    expect(jsonRoundTrip.sourceProgramId, previousSource.id);
  });

  test('a previous-program copy belongs to this coach and has no client', () {
    final source = WorkoutTemplate(
      id: 'client-program',
      title: 'Client-specific source',
      description: '',
      focus: WorkoutType.push,
      durationMinutes: 50,
      difficulty: 'Beginner',
      coachId: 'coach-1',
      clientId: 'client-source',
      exercises: atlasWorkoutTemplates().first.exercises,
    );
    final copy = copyWorkoutTemplate(
      source,
      id: 'unassigned-copy',
      coachId: 'coach-1',
      sourceProgramId: source.id,
    );
    final document = workoutToDocument(
      copy,
      gymId: 'gym-1',
      coachId: 'coach-1',
    );

    expect(copy.clientId, isEmpty);
    expect(document.coachId, 'coach-1');
    expect(document.clientId, isEmpty);
    expect(source.clientId, 'client-source');
  });

  test('editing a copied program updates only the copy document', () async {
    final firestore = FakeFirebaseFirestore();
    final state = _state(firestore);
    final source = atlasWorkoutTemplates().first;
    final copy = copyWorkoutTemplate(
      source,
      id: 'copy-push',
      sourceTemplateId: source.id,
    );
    final sourceDocument = workoutToDocument(
      source,
      gymId: 'gym-1',
      coachId: 'coach-1',
    );
    await firestore
        .collection('workoutPrograms')
        .doc(source.id)
        .set(sourceDocument.toMap());
    state.templates.add(source);
    await state.addWorkoutTemplate(copy);
    state.templates.add(copy);

    final editedCopy = WorkoutTemplate(
      id: copy.id,
      title: 'Jordan Push',
      description: copy.description,
      focus: copy.focus,
      durationMinutes: copy.durationMinutes,
      difficulty: copy.difficulty,
      sourceTemplateId: copy.sourceTemplateId,
      sourceProgramId: copy.sourceProgramId,
      exercises: [
        copy.exercises.first.copyWith(name: 'Client-specific bench press'),
      ],
    );
    await state.updateWorkoutTemplate(editedCopy);

    final sourceAfter =
        (await firestore.collection('workoutPrograms').doc(source.id).get())
            .data()!;
    final copyAfter =
        (await firestore.collection('workoutPrograms').doc(copy.id).get())
            .data()!;
    expect(sourceAfter['name'], source.title);
    expect((sourceAfter['exercises'] as List).first['name'],
        source.exercises.first.name);
    expect(copyAfter['name'], 'Jordan Push');
    expect((copyAfter['exercises'] as List).single['name'],
        'Client-specific bench press');
    expect(copyAfter['sourceTemplateId'], source.id);
    expect(copyAfter['coachId'], 'coach-1');
    expect(copyAfter['clientId'], isEmpty);
  });

  testWidgets('Create Program offers Atlas, reuse, and custom choices',
      (tester) async {
    final state = _state(FakeFirebaseFirestore());
    await tester.pumpWidget(
      MaterialApp(home: WorkoutsScreen(state: state)),
    );
    await tester.tap(find.text('Create Program'));
    await tester.pumpAndSettle();

    expect(find.text('Do you want to use an Atlas workout program?'),
        findsOneWidget);
    expect(find.text('Use an Atlas program'), findsOneWidget);
    expect(
        find.text('Reuse one of my previous programs (copy)'), findsOneWidget);
    expect(find.text('Create my own'), findsOneWidget);

    await tester.tap(find.text('Use an Atlas program'));
    await tester.pumpAndSettle();
    expect(find.text('Choose an Atlas program'), findsOneWidget);
    expect(find.text('Atlas Push'), findsOneWidget);
    expect(find.text('Atlas Lower'), findsOneWidget);

    await tester.tap(find.text('Atlas Push'));
    await tester.pumpAndSettle();
    expect(find.text('Customize Program Copy'), findsOneWidget);
  });

  testWidgets('Reuse previous program opens a separate editable copy',
      (tester) async {
    final state = _state(FakeFirebaseFirestore());
    state.templates.add(
      WorkoutTemplate(
        id: 'coach-program-1',
        title: 'Coach Push A',
        description: 'Existing routine',
        focus: WorkoutType.push,
        durationMinutes: 50,
        difficulty: 'Beginner',
        coachId: 'coach-1',
        clientId: 'client-source',
        exercises: atlasWorkoutTemplates().first.exercises,
      ),
    );
    state.templates.add(
      WorkoutTemplate(
        id: 'other-coach-program',
        title: 'Other Coach Program',
        description: '',
        focus: WorkoutType.pull,
        durationMinutes: 50,
        difficulty: 'Beginner',
        coachId: 'coach-2',
        exercises: atlasWorkoutTemplates()[1].exercises,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(home: WorkoutsScreen(state: state)),
    );
    await tester.tap(find.text('Create Program'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reuse one of my previous programs (copy)'));
    await tester.pumpAndSettle();
    final selectionSheet = find.byType(BottomSheet).last;
    expect(
      find.descendant(
        of: selectionSheet,
        matching: find.text('Coach Push A'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: selectionSheet,
        matching: find.text('Other Coach Program'),
      ),
      findsNothing,
    );
    await tester.tap(find.text('Coach Push A').last);
    await tester.pumpAndSettle();

    expect(find.text('Customize Program Copy'), findsOneWidget);
    expect(find.text('Coach Push A'), findsWidgets);
  });

  testWidgets('Create my own keeps the existing blank program editor',
      (tester) async {
    final state = _state(FakeFirebaseFirestore());
    await tester.pumpWidget(
      MaterialApp(home: WorkoutsScreen(state: state)),
    );
    await tester.tap(find.text('Create Program'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create my own'));
    await tester.pumpAndSettle();

    expect(find.text('Create Workout Session'), findsOneWidget);
  });
}

AtlasState _state(FakeFirebaseFirestore firestore) => AtlasState(
      auth: MockFirebaseAuth(),
      firestore: firestore,
    )
      ..currentRole = UserRole.coach
      ..currentCoachId = 'coach-1'
      ..currentGymId = 'gym-1'
      ..isLoggedIn = true;
