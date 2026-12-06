import 'package:atlas/models/atlas_models.dart';
import 'package:atlas/utils/bulk_schedule_workouts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final programs = [
    _program('push'),
    _program('pull'),
    _program('legs'),
  ];

  test('assigns Push / Pull / Legs repeatedly in session order', () {
    final assignments = assignWorkoutsInOrder(
      count: 8,
      sequence: programs,
    );

    expect(
      assignments.map((program) => program?.id).toList(),
      ['push', 'pull', 'legs', 'push', 'pull', 'legs', 'push', 'pull'],
    );
  });

  test('assigns Upper / Lower by alternating the rotation sequence', () {
    final assignments = assignWorkoutsInOrder(
      count: 5,
      sequence: [_program('upper'), _program('lower')],
    );

    expect(
      assignments.map((program) => program?.id).toList(),
      ['upper', 'lower', 'upper', 'lower', 'upper'],
    );
  });

  test('supports a per-session workout override and explicit no-workout choice',
      () {
    final assignments = assignWorkoutsInOrder(
      count: 4,
      sequence: programs,
      overrides: {1: _program('upper'), 2: null},
    );

    expect(
      assignments.map((program) => program?.id).toList(),
      ['push', 'upper', null, 'push'],
    );
  });

  test('an empty sequence leaves every session without an attached workout',
      () {
    expect(
      assignWorkoutsInOrder(count: 3, sequence: const []),
      [null, null, null],
    );
  });
}

WorkoutTemplate _program(String id) => WorkoutTemplate(
      id: id,
      title: id,
      description: '',
      focus: WorkoutType.push,
      durationMinutes: 45,
      difficulty: 'Beginner',
      exercises: const [],
    );
