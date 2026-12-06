import 'package:flutter/material.dart';

import '../models/atlas_models.dart';
import '../theme/app_theme.dart';
import 'apple_button.dart';
import '../utils/firebase_error_mapper.dart';

class WorkoutSessionEditor extends StatefulWidget {
  final WorkoutTemplate? initialTemplate;
  final Future<void> Function(WorkoutTemplate template)? onSave;
  final bool isCopy;

  const WorkoutSessionEditor({
    super.key,
    this.initialTemplate,
    this.onSave,
    this.isCopy = false,
  });

  @override
  State<WorkoutSessionEditor> createState() => _WorkoutSessionEditorState();
}

class _WorkoutSessionEditorState extends State<WorkoutSessionEditor> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _newExerciseController;
  late final TextEditingController _newSetsController;
  late final TextEditingController _newRepsController;
  late final List<_ExerciseDraft> _exercises;
  late WorkoutType _focus;
  late String _difficulty;
  late int _duration;
  bool _isSaving = false;

  static const _difficulties = [
    'Beginner',
    'Intermediate',
    'Advanced',
    'Elite'
  ];
  static const _durations = [30, 45, 50, 55, 60, 75, 90];

  @override
  void initState() {
    super.initState();
    final template = widget.initialTemplate;
    _titleController = TextEditingController(text: template?.title ?? '');
    _descriptionController =
        TextEditingController(text: template?.description ?? '');
    _newExerciseController = TextEditingController();
    _newSetsController = TextEditingController(text: '3');
    _newRepsController = TextEditingController(text: '10');
    _exercises = template == null
        ? []
        : template.exercises.map(_ExerciseDraft.fromExercise).toList();
    _focus = template?.focus ?? WorkoutType.push;
    _difficulty = template?.difficulty ?? 'Intermediate';
    _duration = template?.durationMinutes ?? 50;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _newExerciseController.dispose();
    _newSetsController.dispose();
    _newRepsController.dispose();
    for (final exercise in _exercises) {
      exercise.dispose();
    }
    super.dispose();
  }

  String _formatFocus(WorkoutType type) {
    return switch (type) {
      WorkoutType.push => 'Push',
      WorkoutType.pull => 'Pull',
      WorkoutType.legs => 'Legs',
      WorkoutType.upper => 'Upper',
      WorkoutType.lower => 'Lower',
      WorkoutType.fullBody => 'Full Body',
      WorkoutType.cardio => 'Conditioning',
      WorkoutType.rest => 'Recovery',
    };
  }

  void _addExercise() {
    final name = _newExerciseController.text.trim();
    final sets = int.tryParse(_newSetsController.text.trim());
    final reps = _newRepsController.text.trim();
    if (name.isEmpty || sets == null || sets <= 0 || reps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter an exercise name, positive sets, and reps.'),
        ),
      );
      return;
    }
    setState(() {
      _exercises.add(
        _ExerciseDraft(
          id: 'ex_${DateTime.now().microsecondsSinceEpoch}',
          name: name,
          sets: '$sets',
          reps: reps,
        ),
      );
      _newExerciseController.clear();
      _newSetsController.text = '3';
      _newRepsController.text = '10';
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (_titleController.text.trim().isEmpty || _exercises.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a session name and add at least one exercise.'),
        ),
      );
      return;
    }
    final exercises = <Exercise>[];
    for (final draft in _exercises) {
      final sets = int.tryParse(draft.setsController.text.trim());
      final reps = draft.repsController.text.trim();
      if (draft.nameController.text.trim().isEmpty ||
          sets == null ||
          sets <= 0 ||
          reps.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Each exercise needs a name, positive sets, and reps.'),
          ),
        );
        return;
      }
      exercises.add(
        Exercise(
          id: draft.id,
          name: draft.nameController.text.trim(),
          muscleGroup: _formatFocus(_focus),
          targetSets: sets,
          targetReps: reps,
          targetWeightKg: 0,
          restSeconds: 120,
        ),
      );
    }
    final initialTemplate = widget.initialTemplate;
    final template = WorkoutTemplate(
      id: initialTemplate?.id ??
          'workout_${DateTime.now().microsecondsSinceEpoch}',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      focus: _focus,
      durationMinutes: _duration,
      difficulty: _difficulty,
      exercises: exercises,
      coachId: initialTemplate?.coachId,
      clientId: initialTemplate?.clientId ?? '',
      sourceTemplateId: initialTemplate?.sourceTemplateId,
      sourceProgramId: initialTemplate?.sourceProgramId,
    );
    if (widget.onSave == null) {
      Navigator.of(context).pop(template);
      return;
    }
    setState(() => _isSaving = true);
    try {
      await widget.onSave!(template);
      if (!mounted) return;
      Navigator.of(context).pop(template);
    } catch (error, stack) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(FirebaseErrorMapper.map(error, stackTrace: stack))),
      );
    }
  }

  Widget _input(
    TextEditingController controller, {
    String? hint,
    String? label,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF2C2C2E)
            : const Color(0xFFF2F2F7),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        8,
        AppSpacing.screenMargin,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.isCopy
                  ? 'Customize Program Copy'
                  : widget.initialTemplate == null
                      ? 'Create Workout Session'
                      : 'Edit Workout Session',
              style: AppTypography.headline,
            ),
            const SizedBox(height: 14),
            _input(_titleController,
                hint: 'e.g. Push Day', label: 'Session name'),
            const SizedBox(height: 12),
            _input(
              _descriptionController,
              hint: 'Optional coaching notes',
              label: 'Description',
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _duration,
                    decoration: const InputDecoration(
                      labelText: 'Duration (min)',
                      isDense: true,
                    ),
                    items: _durations
                        .map((value) => DropdownMenuItem(
                              value: value,
                              child: Text('$value'),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _duration = value);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _difficulty,
                    decoration: const InputDecoration(
                      labelText: 'Difficulty',
                      isDense: true,
                    ),
                    items: _difficulties
                        .map((value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _difficulty = value);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'FOCUS',
              style: AppTypography.caption
                  .copyWith(color: AppColors.lightSecondaryText),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: WorkoutType.values.take(7).map((type) {
                final selected = _focus == type;
                return ChoiceChip(
                  label: Text(_formatFocus(type)),
                  selected: selected,
                  onSelected: (_) => setState(() => _focus = type),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Text(
              'EXERCISES',
              style: AppTypography.caption
                  .copyWith(color: AppColors.lightSecondaryText),
            ),
            const SizedBox(height: 8),
            ..._exercises.asMap().entries.map((entry) {
              final index = entry.key;
              final draft = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 36,
                      child: Text(
                        '${index + 1}.',
                        style: AppTypography.footnote,
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: _input(
                        draft.nameController,
                        hint: 'Exercise',
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 2,
                      child: _input(
                        draft.setsController,
                        label: 'Sets',
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 2,
                      child: _input(draft.repsController, label: 'Reps'),
                    ),
                    IconButton(
                      tooltip: 'Remove exercise',
                      onPressed: () {
                        setState(() {
                          _exercises.removeAt(index).dispose();
                        });
                      },
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                  ],
                ),
              );
            }),
            Row(
              children: [
                Expanded(
                  flex: 5,
                  child: _input(
                    _newExerciseController,
                    hint: 'Add exercise',
                    label: 'Exercise name',
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 2,
                  child: _input(
                    _newSetsController,
                    label: 'Sets',
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 2,
                  child: _input(_newRepsController, label: 'Reps'),
                ),
                IconButton(
                  tooltip: 'Add exercise',
                  onPressed: _addExercise,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ApplePillButton(
              label: _isSaving ? 'Saving…' : 'Save Workout Session',
              width: double.infinity,
              onPressed: _isSaving ? null : _save,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ExerciseDraft {
  final String id;
  final TextEditingController nameController;
  final TextEditingController setsController;
  final TextEditingController repsController;

  _ExerciseDraft({
    required this.id,
    required String name,
    required String sets,
    required String reps,
  })  : nameController = TextEditingController(text: name),
        setsController = TextEditingController(text: sets),
        repsController = TextEditingController(text: reps);

  factory _ExerciseDraft.fromExercise(Exercise exercise) => _ExerciseDraft(
        id: exercise.id,
        name: exercise.name,
        sets: '${exercise.targetSets}',
        reps: exercise.targetReps,
      );

  void dispose() {
    nameController.dispose();
    setsController.dispose();
    repsController.dispose();
  }
}
