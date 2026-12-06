import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/atlas_models.dart';
import '../data/atlas_workout_programs.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../utils/weight_units.dart';
import '../widgets/apple_button.dart';
import '../widgets/apple_bottom_sheet.dart';
import '../widgets/workout_session_editor.dart';
import '../utils/firebase_error_mapper.dart';

enum _ProgramCreationChoice { atlas, previous, custom }

class WorkoutsScreen extends StatefulWidget {
  final AtlasState state;

  const WorkoutsScreen({super.key, required this.state});

  @override
  State<WorkoutsScreen> createState() => _WorkoutsScreenState();
}

class _WorkoutsScreenState extends State<WorkoutsScreen> {
  String _searchQuery = '';
  String _selectedFilter = 'All';

  List<WorkoutTemplate> get _previousPrograms => widget.state.templates
      .where((program) => program.coachId == widget.state.currentCoachId)
      .toList();

  Future<void> _showProgramCreationOptions(BuildContext context) async {
    final choice = await showDialog<_ProgramCreationChoice>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Do you want to use an Atlas workout program?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Use an Atlas program'),
              onTap: () => Navigator.pop(
                dialogContext,
                _ProgramCreationChoice.atlas,
              ),
            ),
            ListTile(
              title: const Text('Reuse one of my previous programs (copy)'),
              onTap: () => Navigator.pop(
                dialogContext,
                _ProgramCreationChoice.previous,
              ),
            ),
            ListTile(
              title: const Text('Create my own'),
              onTap: () => Navigator.pop(
                dialogContext,
                _ProgramCreationChoice.custom,
              ),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case _ProgramCreationChoice.atlas:
        final source = await _chooseProgram(
          context,
          atlasWorkoutTemplates(),
          title: 'Choose an Atlas program',
        );
        if (source == null || !context.mounted) return;
        await _showCreateTemplateSheet(
          context,
          template: copyWorkoutTemplate(
            source,
            id: 'program_${DateTime.now().microsecondsSinceEpoch}',
            coachId: widget.state.currentCoachId,
            sourceTemplateId: source.id,
          ),
          isCopy: true,
        );
      case _ProgramCreationChoice.previous:
        final previousPrograms = _previousPrograms;
        if (previousPrograms.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You have no previous programs to copy yet.'),
            ),
          );
          return;
        }
        final source = await _chooseProgram(
          context,
          previousPrograms,
          title: 'Choose a program to copy',
        );
        if (source == null || !context.mounted) return;
        await _showCreateTemplateSheet(
          context,
          template: copyWorkoutTemplate(
            source,
            id: 'program_${DateTime.now().microsecondsSinceEpoch}',
            coachId: widget.state.currentCoachId,
            sourceProgramId: source.id,
          ),
          isCopy: true,
        );
      case _ProgramCreationChoice.custom:
        await _showCreateTemplateSheet(context);
    }
  }

  Future<WorkoutTemplate?> _chooseProgram(
    BuildContext context,
    List<WorkoutTemplate> programs, {
    required String title,
  }) =>
      showAppleModalSheet<WorkoutTemplate>(
        context: context,
        builder: (sheetContext) => SizedBox(
          height: MediaQuery.of(sheetContext).size.height * 0.6,
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenMargin,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(title, style: AppTypography.headline),
              ),
              for (final program in programs)
                Material(
                  color: Theme.of(sheetContext).colorScheme.surface,
                  child: ListTile(
                    title: Text(program.title),
                    subtitle: Text(
                      '${_formatWorkoutType(program.focus)} · ${program.exercises.length} exercises · ${program.durationMinutes} min',
                    ),
                    onTap: () => Navigator.pop(sheetContext, program),
                  ),
                ),
            ],
          ),
        ),
      );

  String _formatWorkoutType(WorkoutType type) {
    switch (type) {
      case WorkoutType.push:
        return 'Push';
      case WorkoutType.pull:
        return 'Pull';
      case WorkoutType.legs:
        return 'Legs';
      case WorkoutType.upper:
        return 'Upper';
      case WorkoutType.lower:
        return 'Lower';
      case WorkoutType.fullBody:
        return 'Full Body';
      case WorkoutType.cardio:
        return 'Conditioning';
      case WorkoutType.rest:
        return 'Recovery';
    }
  }

  void _showWorkoutDetail(BuildContext context, WorkoutTemplate template) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showAppleModalSheet(
      context: context,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenMargin, vertical: 16.0),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10.0, vertical: 4.0),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white12 : Colors.black12,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Text(
                        '${_formatWorkoutType(template.focus).toUpperCase()} · ${template.difficulty.toUpperCase()}',
                        style: AppTypography.caption
                            .copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      '${template.durationMinutes} min',
                      style: AppTypography.headline.copyWith(
                        fontSize: 15.0,
                        color: isDark
                            ? AppColors.darkSecondaryText
                            : AppColors.lightSecondaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12.0),
                Text(template.title,
                    style: AppTypography.title.copyWith(fontSize: 24.0)),
                const SizedBox(height: 6.0),
                Text(
                  template.description,
                  style: AppTypography.subhead.copyWith(
                    color: isDark
                        ? AppColors.darkSecondaryText
                        : AppColors.lightSecondaryText,
                  ),
                ),
                const SizedBox(height: 20.0),
                Text(
                  'EXERCISE PROGRESSION (${template.exercises.length})',
                  style: AppTypography.caption.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: isDark
                        ? AppColors.darkSecondaryText
                        : AppColors.lightSecondaryText,
                  ),
                ),
                const SizedBox(height: 10.0),
                ...template.exercises.asMap().entries.map((entry) {
                  final idx = entry.key + 1;
                  final ex = entry.value;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10.0),
                    padding: const EdgeInsets.all(14.0),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF2C2C2E)
                          : const Color(0xFFF2F2F7),
                      borderRadius: BorderRadius.circular(16.0),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 28.0,
                          height: 28.0,
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white12 : Colors.black12,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$idx',
                            style: AppTypography.caption
                                .copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 12.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(ex.name,
                                  style: AppTypography.headline
                                      .copyWith(fontSize: 15.0)),
                              const SizedBox(height: 2.0),
                              Text(
                                '${ex.targetSets} sets × ${ex.targetReps} · ${ex.targetWeightKg > 0 ? "${WeightUnits.format(ex.targetWeightKg, isKg: widget.state.isKg)} ${WeightUnits.label(widget.state.isKg)}" : "Bodyweight"} · Rest ${ex.restSeconds}s',
                                style: AppTypography.footnote.copyWith(
                                  color: isDark
                                      ? AppColors.darkSecondaryText
                                      : AppColors.lightSecondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 16.0),
                ApplePillButton(
                  label: 'Edit Workout Session',
                  width: double.infinity,
                  onPressed: () {
                    Navigator.pop(ctx);
                    _showCreateTemplateSheet(context, template: template);
                  },
                ),
                const SizedBox(height: 8.0),
                ApplePillButton(
                  label: 'Delete Workout Session',
                  width: double.infinity,
                  variant: AppleButtonVariant.secondary,
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Delete workout session?'),
                        content: Text(
                          'Delete "${template.title}" from saved workouts?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.pop(dialogContext, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext, true),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true || !context.mounted) return;
                    try {
                      await widget.state.deleteWorkoutTemplate(template.id);
                    } catch (error, stack) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(FirebaseErrorMapper.map(
                            error,
                            stackTrace: stack,
                          )),
                        ),
                      );
                      return;
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 8.0),
                ApplePillButton(
                  label: 'Close Protocol',
                  width: double.infinity,
                  variant: AppleButtonVariant.primary,
                  onPressed: () => Navigator.pop(ctx),
                ),
                const SizedBox(height: 16.0),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showCreateTemplateSheet(
    BuildContext context, {
    WorkoutTemplate? template,
    bool isCopy = false,
  }) async {
    final editedTemplate = await showAppleModalSheet<WorkoutTemplate>(
      context: context,
      builder: (_) => WorkoutSessionEditor(
        initialTemplate: template,
        isCopy: isCopy,
        onSave: (editedTemplate) async {
          if (template == null || isCopy) {
            await widget.state.addWorkoutTemplate(editedTemplate);
          } else {
            await widget.state.updateWorkoutTemplate(editedTemplate);
          }
        },
      ),
    );
    if (editedTemplate == null || !context.mounted) return;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final filteredTemplates = widget.state.templates.where((t) {
      final matchesSearch = t.title
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          t.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          t.exercises.any(
              (e) => e.name.toLowerCase().contains(_searchQuery.toLowerCase()));

      if (!matchesSearch) return false;

      if (_selectedFilter == 'All') return true;
      if (_selectedFilter == 'Push') return t.focus == WorkoutType.push;
      if (_selectedFilter == 'Pull') return t.focus == WorkoutType.pull;
      if (_selectedFilter == 'Legs') return t.focus == WorkoutType.legs;
      if (_selectedFilter == 'Upper') return t.focus == WorkoutType.upper;
      return true;
    }).toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Header Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screenMargin,
                    16.0, AppSpacing.screenMargin, 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Workouts', style: AppTypography.largeTitle),
                        Text(
                          '${widget.state.templates.length} Workout Sessions',
                          style: AppTypography.footnote.copyWith(
                            color: isDark
                                ? AppColors.darkSecondaryText
                                : AppColors.lightSecondaryText,
                          ),
                        ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: () => _showProgramCreationOptions(context),
                      icon: const Icon(Icons.add, size: 16.0),
                      label: const Text('Create Program',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      style: TextButton.styleFrom(
                        foregroundColor: isDark ? Colors.black : Colors.white,
                        backgroundColor: isDark ? Colors.white : Colors.black,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20.0)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14.0, vertical: 8.0),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Search Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenMargin, vertical: 6.0),
                child: TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, size: 20.0),
                    hintText: 'Search exercises, protocols, focus...',
                    filled: true,
                    fillColor: isDark
                        ? AppColors.darkGroupedBackground
                        : AppColors.lightGroupedBackground,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16.0),
                        borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0.0),
                  ),
                  onChanged: (q) => setState(() => _searchQuery = q),
                ),
              ),
            ),

            // Focus Filter Chips
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenMargin, vertical: 8.0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: ['All', 'Push', 'Pull', 'Legs', 'Upper'].map((f) {
                      final isSel = _selectedFilter == f;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedFilter = f);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14.0, vertical: 6.0),
                            decoration: BoxDecoration(
                              color: isSel
                                  ? (isDark ? Colors.white : Colors.black)
                                  : (isDark
                                      ? const Color(0xFF2C2C2E)
                                      : const Color(0xFFE5E5EA)),
                              borderRadius:
                                  BorderRadius.circular(AppRadii.pill),
                            ),
                            child: Text(
                              f,
                              style: AppTypography.caption.copyWith(
                                fontWeight:
                                    isSel ? FontWeight.w700 : FontWeight.w500,
                                color: isSel
                                    ? (isDark ? Colors.black : Colors.white)
                                    : (isDark
                                        ? Colors.white70
                                        : Colors.black87),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),

            if (filteredTemplates.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenMargin,
                    vertical: 44,
                  ),
                  child: Center(
                    child: Text(
                      widget.state.templates.isEmpty
                          ? 'No workout sessions saved yet. Create one to get started.'
                          : 'No workout sessions match your search or filter.',
                      textAlign: TextAlign.center,
                      style: AppTypography.subhead.copyWith(
                        color: isDark
                            ? AppColors.darkSecondaryText
                            : AppColors.lightSecondaryText,
                      ),
                    ),
                  ),
                ),
              )
            else
              // Templates List
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenMargin, vertical: 6.0),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final template = filteredTemplates[index];

                      return GestureDetector(
                        onTap: () => _showWorkoutDetail(context, template),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12.0),
                          padding: const EdgeInsets.all(18.0),
                          decoration: ShapeDecoration(
                            color: isDark
                                ? AppColors.darkCard
                                : AppColors.lightCard,
                            shape: ContinuousRectangleBorder(
                              borderRadius:
                                  const BorderRadius.all(Radius.circular(36.0)),
                              side: BorderSide(
                                color: isDark
                                    ? AppColors.darkHairline
                                    : AppColors.lightHairline,
                                width: 0.5,
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8.0, vertical: 3.0),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? Colors.white12
                                              : Colors.black12,
                                          borderRadius: BorderRadius.circular(
                                              AppRadii.pill),
                                        ),
                                        child: Text(
                                          _formatWorkoutType(template.focus)
                                              .toUpperCase(),
                                          style: AppTypography.caption.copyWith(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 10.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6.0),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8.0, vertical: 3.0),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? Colors.white12
                                              : Colors.black12,
                                          borderRadius: BorderRadius.circular(
                                              AppRadii.pill),
                                        ),
                                        child: Text(
                                          template.difficulty.toUpperCase(),
                                          style: AppTypography.caption.copyWith(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 10.5,
                                            color: isDark
                                                ? AppColors.darkSecondaryText
                                                : AppColors.lightSecondaryText,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      Icon(Icons.schedule,
                                          size: 14.0,
                                          color: isDark
                                              ? Colors.white60
                                              : Colors.black54),
                                      const SizedBox(width: 4.0),
                                      Text(
                                        '${template.durationMinutes}m',
                                        style: AppTypography.footnote.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? Colors.white70
                                              : Colors.black87,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10.0),

                              Text(
                                template.title,
                                style: AppTypography.headline
                                    .copyWith(fontSize: 17.0),
                              ),
                              const SizedBox(height: 4.0),
                              Text(
                                template.description,
                                style: AppTypography.footnote.copyWith(
                                  color: isDark
                                      ? AppColors.darkSecondaryText
                                      : AppColors.lightSecondaryText,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 14.0),

                              // Exercises pills
                              Wrap(
                                spacing: 6.0,
                                runSpacing: 6.0,
                                children: [
                                  ...template.exercises.take(3).map((e) {
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8.0, vertical: 4.0),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? const Color(0xFF2C2C2E)
                                            : const Color(0xFFF2F2F7),
                                        borderRadius:
                                            BorderRadius.circular(8.0),
                                      ),
                                      child: Text(
                                        e.name,
                                        style: AppTypography.caption
                                            .copyWith(fontSize: 11.0),
                                      ),
                                    );
                                  }),
                                  if (template.exercises.length > 3)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8.0, vertical: 4.0),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? const Color(0xFF2C2C2E)
                                            : const Color(0xFFF2F2F7),
                                        borderRadius:
                                            BorderRadius.circular(8.0),
                                      ),
                                      child: Text(
                                        '+${template.exercises.length - 3} more',
                                        style: AppTypography.caption.copyWith(
                                          fontSize: 11.0,
                                          color: isDark
                                              ? AppColors.darkSecondaryText
                                              : AppColors.lightSecondaryText,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: filteredTemplates.length,
                  ),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 80.0)),
          ],
        ),
      ),
    );
  }
}
