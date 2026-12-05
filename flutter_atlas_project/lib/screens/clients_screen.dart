import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../widgets/apple_bottom_sheet.dart';
import '../widgets/apple_segmented_control.dart';
import '../utils/firebase_error_mapper.dart';
import '../utils/weight_units.dart';
import 'client_detail_screen.dart';

class ClientsScreen extends StatefulWidget {
  final AtlasState state;

  const ClientsScreen({super.key, required this.state});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  String _filter = 'All';
  String _searchQuery = '';

  void _showAddClientSheet(BuildContext context) {
    if (widget.state.currentRole != UserRole.admin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ask your gym administrator to create and assign this client.',
          ),
        ),
      );
      return;
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nameController = TextEditingController();
    final ageController = TextEditingController(text: '28');
    final weightController = TextEditingController(
      text: WeightUnits.formatInput(75.0, isKg: widget.state.isKg),
    );
    final goalController = TextEditingController();
    final phoneController = TextEditingController();
    final emailController = TextEditingController();
    final restrictionsController = TextEditingController();
    String selectedLevel = 'Intermediate';
    WorkoutType selectedWorkoutType = WorkoutType.push;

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
                    const Text('Add New Athlete',
                        style: AppTypography.headline),
                    const SizedBox(height: 14.0),
                    Text('ATHLETE FULL NAME',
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
                        controller: nameController,
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black,
                            fontSize: 15.0),
                        decoration: const InputDecoration(
                          hintText: 'e.g. Jordan Hayes',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14.0),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('AGE',
                                  style: AppTypography.caption.copyWith(
                                      color: AppColors.lightSecondaryText)),
                              const SizedBox(height: 6.0),
                              Container(
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF2C2C2E)
                                      : const Color(0xFFF2F2F7),
                                  borderRadius: BorderRadius.circular(12.0),
                                ),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14.0),
                                child: TextField(
                                  controller: ageController,
                                  keyboardType: TextInputType.number,
                                  style: TextStyle(
                                      color:
                                          isDark ? Colors.white : Colors.black,
                                      fontSize: 15.0),
                                  decoration: const InputDecoration(
                                      border: InputBorder.none),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  'WEIGHT (${WeightUnits.label(widget.state.isKg).toUpperCase()})',
                                  style: AppTypography.caption.copyWith(
                                      color: AppColors.lightSecondaryText)),
                              const SizedBox(height: 6.0),
                              Container(
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF2C2C2E)
                                      : const Color(0xFFF2F2F7),
                                  borderRadius: BorderRadius.circular(12.0),
                                ),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14.0),
                                child: TextField(
                                  controller: weightController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  style: TextStyle(
                                      color:
                                          isDark ? Colors.white : Colors.black,
                                      fontSize: 15.0),
                                  decoration: const InputDecoration(
                                      border: InputBorder.none),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14.0),
                    Text('PRIMARY GOAL',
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
                        controller: goalController,
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black,
                            fontSize: 14.0),
                        decoration: const InputDecoration(
                          hintText: 'e.g. Strength block, body recomposition',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14.0),
                    Text('EXPERIENCE LEVEL',
                        style: AppTypography.caption
                            .copyWith(color: AppColors.lightSecondaryText)),
                    const SizedBox(height: 6.0),
                    Wrap(
                      spacing: 8.0,
                      children: [
                        'Beginner',
                        'Intermediate',
                        'Advanced',
                        'Elite'
                      ].map((level) {
                        final isSel = selectedLevel == level;
                        return ChoiceChip(
                          label: Text(level),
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
                              setSheetState(() => selectedLevel = level),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14.0),
                    Text('PHYSICAL RESTRICTIONS / SENSITIVITIES',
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
                        controller: restrictionsController,
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black,
                            fontSize: 14.0),
                        decoration: const InputDecoration(
                          hintText:
                              'e.g. Prior shoulder impingement, avoid axial load',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20.0),
                    ApplePillButton(
                      label: 'Save & Onboard Client',
                      width: double.infinity,
                      onPressed: () async {
                        if (nameController.text.trim().isEmpty) return;
                        HapticFeedback.lightImpact();

                        final enteredWeight = double.tryParse(
                              weightController.text,
                            ) ??
                            WeightUnits.fromKilograms(
                              75.0,
                              isKg: widget.state.isKg,
                            );
                        final weightKg = WeightUnits.toKilograms(
                          enteredWeight,
                          isKg: widget.state.isKg,
                        );
                        final newClient = Client(
                          id: 'c_${DateTime.now().millisecondsSinceEpoch}',
                          name: nameController.text.trim(),
                          age: int.tryParse(ageController.text) ?? 28,
                          weightKg: weightKg,
                          level: selectedLevel,
                          goal: goalController.text.trim().isEmpty
                              ? 'Strength & Conditioning'
                              : goalController.text.trim(),
                          phone: phoneController.text.trim().isEmpty
                              ? '+1 (555) 019-2834'
                              : phoneController.text.trim(),
                          email: emailController.text.trim().isEmpty
                              ? '${nameController.text.toLowerCase().replaceAll(' ', '.')}@atlas.co'
                              : emailController.text.trim(),
                          currentWorkoutType: selectedWorkoutType,
                          restrictions:
                              restrictionsController.text.trim().isEmpty
                                  ? null
                                  : restrictionsController.text.trim(),
                          weightHistory: [
                            WeightLog(date: DateTime.now(), weightKg: weightKg),
                          ],
                          pastWorkouts: [
                            'Initial baseline evaluation completed.'
                          ],
                          assignedExercises: [
                            Exercise(
                                id: 'new_e1',
                                name: 'Barbell Compound Movement',
                                muscleGroup: 'Primary',
                                targetSets: 4,
                                targetReps: '8 reps',
                                targetWeightKg: 70.0),
                            Exercise(
                                id: 'new_e2',
                                name: 'Accessory Movement',
                                muscleGroup: 'Secondary',
                                targetSets: 3,
                                targetReps: '12 reps',
                                targetWeightKg: 20.0),
                          ],
                          coachId: widget.state.currentCoachId,
                        );

                        try {
                          await widget.state.addClient(newClient);
                        } on Object catch (error, stack) {
                          if (!ctx.mounted) return;
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Could not add client: ${FirebaseErrorMapper.map(error, stackTrace: stack)}',
                              ),
                            ),
                          );
                          return;
                        }
                        if (!ctx.mounted) return;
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

    final filteredClients = widget.state.clients.where((client) {
      if (!client.isActive || client.coachId != widget.state.currentCoachId) {
        return false;
      }
      final matchesSearch =
          client.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              client.goal.toLowerCase().contains(_searchQuery.toLowerCase());
      if (!matchesSearch) return false;
      if (_filter == 'Training today') {
        final today = DateTime.now();
        return widget.state.sessions.any(
          (session) =>
              session.clientId == client.id &&
              session.status != SessionStatus.cancelled &&
              DateUtils.isSameDay(session.date, today),
        );
      }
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
                        const Text('Clients', style: AppTypography.largeTitle),
                        Text(
                          '${widget.state.currentCoachClientsCount} Active Athletes',
                          style: AppTypography.footnote.copyWith(
                            color: isDark
                                ? AppColors.darkSecondaryText
                                : AppColors.lightSecondaryText,
                          ),
                        ),
                      ],
                    ),
                    if (widget.state.currentRole == UserRole.admin)
                      TextButton.icon(
                        onPressed: () => _showAddClientSheet(context),
                        icon: const Icon(Icons.person_add_outlined, size: 16.0),
                        label: const Text('Add Client',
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
                    hintText: 'Search athlete by name, focus or goal...',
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

            // Segmented Filter
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenMargin, vertical: 8.0),
                child: AppleSegmentedControl<String>(
                  values: const ['All', 'Training today', 'Completed', 'Rest'],
                  labels: const ['All', 'Today', 'Done', 'Rest'],
                  selectedValue: _filter,
                  onValueChanged: (v) => setState(() => _filter = v),
                ),
              ),
            ),

            if (filteredClients.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenMargin,
                    vertical: 44.0,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 44,
                        color: isDark
                            ? AppColors.darkSecondaryText
                            : AppColors.lightSecondaryText,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _searchQuery.isEmpty
                            ? 'No clients are assigned to you yet.'
                            : 'No clients match your search.',
                        textAlign: TextAlign.center,
                        style: AppTypography.subhead.copyWith(
                          color: isDark
                              ? AppColors.darkSecondaryText
                              : AppColors.lightSecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Client Cards
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenMargin, vertical: 6.0),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final client = filteredClients[index];
                    final hasTodaySession = widget.state.sessions
                        .any((s) => s.clientId == client.id);

                    return GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ClientDetailScreen(
                                client: client, state: widget.state),
                          ),
                        );
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12.0),
                        padding: const EdgeInsets.all(16.0),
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
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 24.0,
                              backgroundColor: isDark
                                  ? const Color(0xFF2C2C2E)
                                  : const Color(0xFFE5E5EA),
                              child: Text(
                                client.name
                                    .split(' ')
                                    .map((n) => n[0])
                                    .take(2)
                                    .join(),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16.0),
                              ),
                            ),
                            const SizedBox(width: 14.0),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    client.name,
                                    style: AppTypography.headline
                                        .copyWith(fontSize: 16.0),
                                  ),
                                  const SizedBox(height: 5.0),
                                  Wrap(
                                    spacing: 6.0,
                                    runSpacing: 4.0,
                                    children: [
                                      if (hasTodaySession)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6.0, vertical: 2.0),
                                          decoration: BoxDecoration(
                                            color: AppColors.successGreen
                                                .withValues(alpha: 0.18),
                                            borderRadius:
                                                BorderRadius.circular(4.0),
                                          ),
                                          child: const Text(
                                            'TODAY',
                                            style: TextStyle(
                                              color: AppColors.successGreen,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6.0, vertical: 2.0),
                                        decoration: BoxDecoration(
                                          color: client.isLowOnSessions
                                              ? Colors.orange
                                                  .withValues(alpha: 0.18)
                                              : (isDark
                                                  ? Colors.white12
                                                  : Colors.black12),
                                          borderRadius:
                                              BorderRadius.circular(4.0),
                                        ),
                                        child: Text(
                                          '${client.remainingSessions} SESSIONS',
                                          style: TextStyle(
                                            color: client.isLowOnSessions
                                                ? Colors.orange
                                                : (isDark
                                                    ? Colors.white70
                                                    : Colors.black87),
                                            fontSize: 9.0,
                                            fontWeight: FontWeight.w800,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures()
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3.0),
                                  Text(
                                    client.goal,
                                    style: AppTypography.footnote.copyWith(
                                      color: isDark
                                          ? AppColors.darkSecondaryText
                                          : AppColors.lightSecondaryText,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4.0),
                                  Text(
                                    '${client.age}y · ${WeightUnits.format(client.weightKg, isKg: widget.state.isKg)} ${WeightUnits.label(widget.state.isKg)} · ${client.level} · ${client.assignedExercises.length} Exercises',
                                    style: AppTypography.caption.copyWith(
                                      color: isDark
                                          ? Colors.white38
                                          : Colors.black38,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right,
                                color: Color(0xFF8E8E93)),
                          ],
                        ),
                      ),
                    );
                  },
                  childCount: filteredClients.length,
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
