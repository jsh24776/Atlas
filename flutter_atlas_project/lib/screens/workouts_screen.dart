import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../widgets/apple_bottom_sheet.dart';

class WorkoutsScreen extends StatefulWidget {
  final AtlasState state;

  const WorkoutsScreen({super.key, required this.state});

  @override
  State<WorkoutsScreen> createState() => _WorkoutsScreenState();
}

class _WorkoutsScreenState extends State<WorkoutsScreen> {
  String _searchQuery = '';
  String _selectedFilter = 'All';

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
                                '${ex.targetSets} sets × ${ex.targetReps} · ${ex.targetWeightKg > 0 ? "${ex.targetWeightKg}kg" : "Bodyweight"} · Rest ${ex.restSeconds}s',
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

  void _showCreateTemplateSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleController = TextEditingController();
    final descController = TextEditingController();
    WorkoutType selectedType = WorkoutType.push;
    String selectedDifficulty = 'Intermediate';
    int duration = 50;

    showAppleModalSheet(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final bottomInset = MediaQuery.of(context).viewInsets.bottom;

            return Padding(
              padding: EdgeInsets.only(
                left: AppSpacing.screenMargin,
                right: AppSpacing.screenMargin,
                top: 16.0,
                bottom: bottomInset + 20.0,
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('New Workout Template', style: AppTypography.headline),
                    const SizedBox(height: 14.0),
                    Text('TEMPLATE NAME',
                        style: AppTypography.caption
                            .copyWith(color: AppColors.lightSecondaryText)),
                    const SizedBox(height: 6.0),
                    Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF2C2C2E)
                            : const Color(0xFFF2F2F7),
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14.0),
                      child: TextField(
                        controller: titleController,
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black,
                            fontSize: 15.0),
                        decoration: const InputDecoration(
                          hintText: 'e.g. Upper Body Volume Day',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14.0),
                    Text('FOCUS CATEGORY',
                        style: AppTypography.caption
                            .copyWith(color: AppColors.lightSecondaryText)),
                    const SizedBox(height: 6.0),
                    Wrap(
                      spacing: 8.0,
                      children: WorkoutType.values.take(6).map((type) {
                        final isSel = selectedType == type;
                        return ChoiceChip(
                          label: Text(_formatWorkoutType(type)),
                          selected: isSel,
                          selectedColor: isDark ? Colors.white : Colors.black,
                          labelStyle: TextStyle(
                            color: isSel
                                ? (isDark ? Colors.black : Colors.white)
                                : (isDark ? Colors.white70 : Colors.black87),
                            fontWeight:
                                isSel ? FontWeight.w700 : FontWeight.w400,
                            fontSize: 12.0,
                          ),
                          onSelected: (_) =>
                              setSheetState(() => selectedType = type),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14.0),
                    Text('DESCRIPTION & COACHING CUES',
                        style: AppTypography.caption
                            .copyWith(color: AppColors.lightSecondaryText)),
                    const SizedBox(height: 6.0),
                    Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF2C2C2E)
                            : const Color(0xFFF2F2F7),
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14.0),
                      child: TextField(
                        controller: descController,
                        maxLines: 2,
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black,
                            fontSize: 14.0),
                        decoration: const InputDecoration(
                          hintText: 'Cues, load progressions, or intent...',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20.0),
                    ApplePillButton(
                      label: 'Save Workout Template',
                      width: double.infinity,
                      onPressed: () {
                        if (titleController.text.trim().isEmpty) return;
                        HapticFeedback.lightImpact();

                        final newTemplate = WorkoutTemplate(
                          id: 't_${DateTime.now().millisecondsSinceEpoch}',
                          title: titleController.text.trim(),
                          description: descController.text.trim().isEmpty
                              ? 'Custom trainer programmed protocol.'
                              : descController.text.trim(),
                          focus: selectedType,
                          durationMinutes: duration,
                          difficulty: selectedDifficulty,
                          exercises: [
                            Exercise(
                                id: 'ex_1',
                                name: 'Primary Compound Lift',
                                muscleGroup: 'Core',
                                targetSets: 4,
                                targetReps: '8 reps',
                                targetWeightKg: 80.0),
                            Exercise(
                                id: 'ex_2',
                                name: 'Secondary Accessory Movement',
                                muscleGroup: 'Accessory',
                                targetSets: 3,
                                targetReps: '12 reps',
                                targetWeightKg: 24.0),
                            Exercise(
                                id: 'ex_3',
                                name: 'Finisher Isolation Burnout',
                                muscleGroup: 'Target',
                                targetSets: 3,
                                targetReps: '15 reps',
                                targetWeightKg: 14.0),
                          ],
                        );

                        widget.state.addWorkoutTemplate(newTemplate);
                        Navigator.pop(ctx);
                      },
                    ),
                    const SizedBox(height: 10.0),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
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
                        Text('Workouts', style: AppTypography.largeTitle),
                        Text(
                          '${widget.state.templates.length} Verified Programming Templates',
                          style: AppTypography.footnote.copyWith(
                            color: isDark
                                ? AppColors.darkSecondaryText
                                : AppColors.lightSecondaryText,
                          ),
                        ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: () => _showCreateTemplateSheet(context),
                      icon: const Icon(Icons.add, size: 16.0),
                      label: const Text('Create',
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
                          color:
                              isDark ? AppColors.darkCard : AppColors.lightCard,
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                      borderRadius: BorderRadius.circular(8.0),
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
                                      borderRadius: BorderRadius.circular(8.0),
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
