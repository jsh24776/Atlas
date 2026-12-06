import '../models/atlas_models.dart';

List<WorkoutTemplate?> assignWorkoutsInOrder({
  required int count,
  required List<WorkoutTemplate> sequence,
  Map<int, WorkoutTemplate?> overrides = const {},
}) {
  if (count < 0) {
    throw ArgumentError.value(count, 'count', 'Count cannot be negative.');
  }
  if (overrides.keys.any((index) => index < 0 || index >= count)) {
    throw ArgumentError.value(
      overrides.keys,
      'overrides',
      'Workout overrides must refer to an existing session.',
    );
  }
  return List<WorkoutTemplate?>.generate(
    count,
    (index) => overrides.containsKey(index)
        ? overrides[index]
        : sequence.isEmpty
            ? null
            : sequence[index % sequence.length],
  );
}
