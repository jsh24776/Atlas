import '../models/atlas_models.dart';

class AtlasExerciseDefinition {
  const AtlasExerciseDefinition({
    required this.id,
    required this.name,
    required this.muscleGroup,
    required this.sets,
    required this.reps,
    this.restSeconds = 90,
  });

  final String id;
  final String name;
  final String muscleGroup;
  final int sets;
  final String reps;
  final int restSeconds;

  Exercise toExercise() => Exercise(
        id: id,
        name: name,
        muscleGroup: muscleGroup,
        targetSets: sets,
        targetReps: reps,
        targetWeightKg: 0,
        restSeconds: restSeconds,
      );
}

class AtlasWorkoutProgramDefinition {
  const AtlasWorkoutProgramDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.focus,
    required this.difficulty,
    required this.durationMinutes,
    required this.exercises,
  });

  final String id;
  final String title;
  final String description;
  final WorkoutType focus;
  final String difficulty;
  final int durationMinutes;
  final List<AtlasExerciseDefinition> exercises;

  WorkoutTemplate toTemplate() => WorkoutTemplate(
        id: id,
        title: title,
        description: description,
        focus: focus,
        durationMinutes: durationMinutes,
        difficulty: difficulty,
        clientId: '',
        exercises: exercises.map((exercise) => exercise.toExercise()).toList(),
      );
}

class AtlasWorkoutRotationPreset {
  const AtlasWorkoutRotationPreset({
    required this.id,
    required this.title,
    required this.description,
    required this.programIds,
  });

  final String id;
  final String title;
  final String description;
  final List<String> programIds;
}

const atlasWorkoutProgramDefinitions = [
  AtlasWorkoutProgramDefinition(
    id: 'atlas-push',
    title: 'Atlas Push',
    description:
        'A balanced chest, shoulder, and triceps session with controlled rep ranges.',
    focus: WorkoutType.push,
    difficulty: 'Beginner',
    durationMinutes: 55,
    exercises: [
      AtlasExerciseDefinition(
        id: 'atlas-push-dumbbell-bench',
        name: 'Dumbbell Bench Press',
        muscleGroup: 'Chest',
        sets: 3,
        reps: '8-12',
        restSeconds: 120,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-push-incline-press',
        name: 'Incline Dumbbell Press',
        muscleGroup: 'Chest',
        sets: 3,
        reps: '8-12',
        restSeconds: 90,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-push-shoulder-press',
        name: 'Seated Dumbbell Shoulder Press',
        muscleGroup: 'Shoulders',
        sets: 3,
        reps: '8-10',
        restSeconds: 90,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-push-lateral-raise',
        name: 'Cable Lateral Raise',
        muscleGroup: 'Shoulders',
        sets: 2,
        reps: '12-15',
        restSeconds: 60,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-push-triceps-pressdown',
        name: 'Rope Triceps Pressdown',
        muscleGroup: 'Triceps',
        sets: 3,
        reps: '10-15',
        restSeconds: 60,
      ),
    ],
  ),
  AtlasWorkoutProgramDefinition(
    id: 'atlas-pull',
    title: 'Atlas Pull',
    description:
        'A back and biceps session built around supported pulls and steady progression.',
    focus: WorkoutType.pull,
    difficulty: 'Beginner',
    durationMinutes: 55,
    exercises: [
      AtlasExerciseDefinition(
        id: 'atlas-pull-lat-pulldown',
        name: 'Neutral-Grip Lat Pulldown',
        muscleGroup: 'Back',
        sets: 3,
        reps: '8-12',
        restSeconds: 90,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-pull-chest-supported-row',
        name: 'Chest-Supported Dumbbell Row',
        muscleGroup: 'Back',
        sets: 3,
        reps: '8-12',
        restSeconds: 90,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-pull-seated-row',
        name: 'Seated Cable Row',
        muscleGroup: 'Back',
        sets: 2,
        reps: '10-12',
        restSeconds: 90,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-pull-face-pull',
        name: 'Cable Face Pull',
        muscleGroup: 'Rear shoulders',
        sets: 2,
        reps: '12-15',
        restSeconds: 60,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-pull-hammer-curl',
        name: 'Dumbbell Hammer Curl',
        muscleGroup: 'Biceps',
        sets: 3,
        reps: '10-12',
        restSeconds: 60,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-pull-curl',
        name: 'Cable Biceps Curl',
        muscleGroup: 'Biceps',
        sets: 2,
        reps: '10-15',
        restSeconds: 60,
      ),
    ],
  ),
  AtlasWorkoutProgramDefinition(
    id: 'atlas-legs',
    title: 'Atlas Legs',
    description:
        'A lower-body foundation using stable squat and hinge variations.',
    focus: WorkoutType.legs,
    difficulty: 'Beginner',
    durationMinutes: 60,
    exercises: [
      AtlasExerciseDefinition(
        id: 'atlas-legs-goblet-squat',
        name: 'Goblet Squat',
        muscleGroup: 'Quads',
        sets: 3,
        reps: '8-12',
        restSeconds: 120,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-legs-dumbbell-rdl',
        name: 'Dumbbell Romanian Deadlift',
        muscleGroup: 'Hamstrings',
        sets: 3,
        reps: '8-10',
        restSeconds: 120,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-legs-leg-press',
        name: 'Leg Press',
        muscleGroup: 'Quads',
        sets: 3,
        reps: '10-12',
        restSeconds: 90,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-legs-seated-curl',
        name: 'Seated Leg Curl',
        muscleGroup: 'Hamstrings',
        sets: 3,
        reps: '10-15',
        restSeconds: 75,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-legs-calf-raise',
        name: 'Standing Calf Raise',
        muscleGroup: 'Calves',
        sets: 3,
        reps: '12-15',
        restSeconds: 60,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-legs-dead-bug',
        name: 'Dead Bug',
        muscleGroup: 'Core',
        sets: 3,
        reps: '8-10 per side',
        restSeconds: 45,
      ),
    ],
  ),
  AtlasWorkoutProgramDefinition(
    id: 'atlas-upper',
    title: 'Atlas Upper',
    description:
        'A time-efficient upper-body session with balanced push and pull volume.',
    focus: WorkoutType.upper,
    difficulty: 'Intermediate',
    durationMinutes: 60,
    exercises: [
      AtlasExerciseDefinition(
        id: 'atlas-upper-bench',
        name: 'Dumbbell Bench Press',
        muscleGroup: 'Chest',
        sets: 3,
        reps: '8-12',
        restSeconds: 120,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-upper-lat-pulldown',
        name: 'Lat Pulldown',
        muscleGroup: 'Back',
        sets: 3,
        reps: '8-12',
        restSeconds: 90,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-upper-supported-row',
        name: 'Chest-Supported Row',
        muscleGroup: 'Back',
        sets: 3,
        reps: '8-12',
        restSeconds: 90,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-upper-shoulder-press',
        name: 'Seated Dumbbell Shoulder Press',
        muscleGroup: 'Shoulders',
        sets: 2,
        reps: '8-10',
        restSeconds: 90,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-upper-lateral-raise',
        name: 'Cable Lateral Raise',
        muscleGroup: 'Shoulders',
        sets: 2,
        reps: '12-15',
        restSeconds: 60,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-upper-triceps',
        name: 'Rope Triceps Pressdown',
        muscleGroup: 'Triceps',
        sets: 2,
        reps: '10-15',
        restSeconds: 60,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-upper-curl',
        name: 'Dumbbell Curl',
        muscleGroup: 'Biceps',
        sets: 2,
        reps: '10-15',
        restSeconds: 60,
      ),
    ],
  ),
  AtlasWorkoutProgramDefinition(
    id: 'atlas-lower',
    title: 'Atlas Lower',
    description:
        'A lower-body session pairing a manageable hinge with single-leg and hip work.',
    focus: WorkoutType.lower,
    difficulty: 'Intermediate',
    durationMinutes: 60,
    exercises: [
      AtlasExerciseDefinition(
        id: 'atlas-lower-dumbbell-rdl',
        name: 'Dumbbell Romanian Deadlift',
        muscleGroup: 'Hamstrings and glutes',
        sets: 3,
        reps: '8-10',
        restSeconds: 120,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-lower-supported-split-squat',
        name: 'Supported Split Squat',
        muscleGroup: 'Quads and glutes',
        sets: 3,
        reps: '8-10 per side',
        restSeconds: 90,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-lower-hip-thrust',
        name: 'Hip Thrust',
        muscleGroup: 'Glutes',
        sets: 3,
        reps: '8-12',
        restSeconds: 90,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-lower-hamstring-curl',
        name: 'Lying Leg Curl',
        muscleGroup: 'Hamstrings',
        sets: 3,
        reps: '10-12',
        restSeconds: 75,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-lower-calf-raise',
        name: 'Seated Calf Raise',
        muscleGroup: 'Calves',
        sets: 3,
        reps: '12-15',
        restSeconds: 60,
      ),
      AtlasExerciseDefinition(
        id: 'atlas-lower-plank',
        name: 'Front Plank',
        muscleGroup: 'Core',
        sets: 3,
        reps: '30-45 seconds',
        restSeconds: 45,
      ),
    ],
  ),
];

const atlasWorkoutRotationPresets = [
  AtlasWorkoutRotationPreset(
    id: 'atlas-ppl-rotation',
    title: 'Push / Pull / Legs',
    description: 'Repeat the three workouts in order.',
    programIds: ['atlas-push', 'atlas-pull', 'atlas-legs'],
  ),
  AtlasWorkoutRotationPreset(
    id: 'atlas-upper-lower-rotation',
    title: 'Upper / Lower',
    description: 'Alternate upper- and lower-body workouts.',
    programIds: ['atlas-upper', 'atlas-lower'],
  ),
];

List<WorkoutTemplate> atlasWorkoutTemplates() => atlasWorkoutProgramDefinitions
    .map((definition) => definition.toTemplate())
    .toList();

WorkoutTemplate copyWorkoutTemplate(
  WorkoutTemplate source, {
  required String id,
  String? coachId,
  String? sourceTemplateId,
  String? sourceProgramId,
}) =>
    WorkoutTemplate(
      id: id,
      title: source.title,
      description: source.description,
      focus: source.focus,
      durationMinutes: source.durationMinutes,
      difficulty: source.difficulty,
      coachId: coachId ?? source.coachId,
      clientId: '',
      sourceTemplateId: sourceTemplateId,
      sourceProgramId: sourceProgramId,
      exercises: [
        for (var index = 0; index < source.exercises.length; index++)
          source.exercises[index].copyWith(
            id: '${id}_exercise_$index',
            completedSets: 0,
            completedSetResults: const [],
            hasRecordedSetResults: false,
          ),
      ],
    );
