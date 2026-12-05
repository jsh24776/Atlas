import 'package:flutter/material.dart';

import '../models/atlas_models.dart';
import '../theme/app_theme.dart';
import '../utils/weight_units.dart';
import '../widgets/inset_grouped_list.dart';

class SessionSummaryScreen extends StatelessWidget {
  final CoachingSession session;
  final bool isKg;

  const SessionSummaryScreen({
    super.key,
    required this.session,
    this.isKg = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final exercises = session.workoutExercises ?? const <Exercise>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Session Summary'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenMargin),
        children: [
          Text(
            session.clientName,
            style: AppTypography.largeTitle,
          ),
          const SizedBox(height: 8),
          Text(
            'COMPLETED SESSION',
            style: AppTypography.caption.copyWith(
              color: isDark
                  ? AppColors.darkSecondaryText
                  : AppColors.lightSecondaryText,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 20),
          InsetGroupedList(
            headerText: 'SESSION DETAILS',
            children: [
              ListTile(
                title: const Text('Date'),
                trailing: Text(
                  MaterialLocalizations.of(context)
                      .formatMediumDate(session.date),
                ),
              ),
              ListTile(
                title: const Text('Start time'),
                trailing: Text(session.startTime),
              ),
              ListTile(
                title: const Text('Duration'),
                trailing: Text('${session.durationMinutes} min'),
              ),
              ListTile(
                title: const Text('Workout'),
                trailing: Text(
                  session.workoutProgramTitle ?? session.workoutType.name,
                ),
              ),
            ],
          ),
          if (exercises.isNotEmpty) ...[
            const SizedBox(height: 16),
            InsetGroupedList(
              headerText: 'ACTUAL SETS',
              children: [
                for (final exercise in exercises)
                  ListTile(
                    title: Text(exercise.name),
                    subtitle: Text(
                      exercise.hasRecordedSetResults
                          ? exercise.completedSetResults.isEmpty
                              ? '0 completed sets'
                              : exercise.completedSetResults
                                  .asMap()
                                  .entries
                                  .map((entry) =>
                                      'Set ${entry.key + 1}: ${entry.value.reps} reps · ${WeightUnits.format(entry.value.weightKg, isKg: isKg)} ${WeightUnits.label(isKg)}')
                                  .join('\n')
                          : 'Not recorded',
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            InsetGroupedList(
              headerText: 'WORKOUT PLAN',
              children: [
                for (final exercise in exercises)
                  ListTile(
                    title: Text(exercise.name),
                    subtitle: Text(
                      '${exercise.targetSets} sets · ${exercise.targetReps} reps',
                    ),
                  ),
              ],
            ),
          ] else
            const InsetGroupedList(
              headerText: 'ACTUAL SETS',
              children: [
                ListTile(
                  title: Text('Session results'),
                  subtitle: Text('Not recorded'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
