import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../utils/weight_units.dart';
import '../widgets/apple_button.dart';
import '../widgets/apple_segmented_control.dart';
import '../widgets/inset_grouped_list.dart';
import '../utils/firebase_error_mapper.dart';
import 'live_workout_screen.dart';

class ClientDetailScreen extends StatefulWidget {
  final Client client;
  final AtlasState state;

  const ClientDetailScreen(
      {super.key, required this.client, required this.state});

  @override
  State<ClientDetailScreen> createState() => _ClientDetailScreenState();
}

class _ClientDetailScreenState extends State<ClientDetailScreen> {
  String _activeTab = 'Workout';
  late String? _assignedProgramId;
  bool _isStartingWorkout = false;

  @override
  void initState() {
    super.initState();
    _assignedProgramId = widget.client.assignedWorkoutProgramId;
  }

  Future<void> _chooseWorkoutProgram() async {
    final programs = widget.state.templates;
    if (programs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a workout program first.')),
      );
      return;
    }
    final program = await showModalBottomSheet<WorkoutTemplate>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final item in programs)
              ListTile(
                title: Text(item.title),
                subtitle: Text('${item.exercises.length} exercises'),
                onTap: () => Navigator.pop(ctx, item),
              ),
          ],
        ),
      ),
    );
    if (program == null || !mounted) return;
    try {
      await widget.state.assignWorkoutProgramToClient(
        clientId: widget.client.id,
        workoutProgramId: program.id,
      );
      if (mounted) setState(() => _assignedProgramId = program.id);
    } catch (error, stack) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(FirebaseErrorMapper.map(error, stackTrace: stack))),
      );
    }
  }

  Future<void> _startWorkoutWithClient() async {
    if (_isStartingWorkout) return;
    final client = widget.state.clients
            .where((item) => item.id == widget.client.id)
            .firstOrNull ??
        widget.client;
    final assignedCoach = widget.state.coaches
        .where((coach) => coach.id == client.coachId && coach.isActive)
        .firstOrNull;
    if (assignedCoach == null ||
        (widget.state.currentRole == UserRole.coach &&
            widget.state.currentCoachId != assignedCoach.id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This client does not have an active coach assigned.'),
        ),
      );
      return;
    }
    if (client.assignedExercises.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Assign workout exercises before starting a session.'),
        ),
      );
      return;
    }

    final assignedProgramId =
        client.assignedWorkoutProgramId ?? _assignedProgramId;
    final assignedProgram = widget.state.templates
        .where((program) => program.id == assignedProgramId)
        .firstOrNull;
    final now = DateTime.now();
    final session = CoachingSession(
      id: 's_${now.microsecondsSinceEpoch}',
      clientId: client.id,
      clientName: client.name,
      coachId: assignedCoach.id,
      workoutType: client.currentWorkoutType,
      workoutProgramId: assignedProgram?.id,
      workoutProgramTitle:
          assignedProgram?.title ?? client.assignedWorkoutProgramTitle,
      workoutExercises: client.assignedExercises
          .map((exercise) => exercise.copyWith(completedSets: 0))
          .toList(),
      date: now,
      startTime:
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      durationMinutes: assignedProgram?.durationMinutes ?? 60,
      status: SessionStatus.pending,
    );

    HapticFeedback.mediumImpact();
    setState(() => _isStartingWorkout = true);
    try {
      await widget.state.addSession(session);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => LiveWorkoutScreen(
            session: session,
            client: client,
            state: widget.state,
            deleteIfAbandoned: true,
          ),
        ),
      );
    } catch (error, stack) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(FirebaseErrorMapper.map(error, stackTrace: stack))),
      );
    } finally {
      if (mounted) setState(() => _isStartingWorkout = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentClient = widget.state.clients
            .where((item) => item.id == widget.client.id)
            .firstOrNull ??
        widget.client;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.client.name, style: AppTypography.headline),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18.0),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Athlete Header Hero Card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenMargin, vertical: 8.0),
              child: Container(
                padding: const EdgeInsets.all(20.0),
                decoration: ShapeDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  shape: ContinuousRectangleBorder(
                    borderRadius: const BorderRadius.all(Radius.circular(36.0)),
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
                      children: [
                        CircleAvatar(
                          radius: 28.0,
                          backgroundColor: isDark
                              ? const Color(0xFF2C2C2E)
                              : const Color(0xFFE5E5EA),
                          child: Text(
                            widget.client.name
                                .split(' ')
                                .map((n) => n[0])
                                .take(2)
                                .join(),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 18.0),
                          ),
                        ),
                        const SizedBox(width: 16.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(widget.client.name,
                                  style: AppTypography.title
                                      .copyWith(fontSize: 20.0)),
                              const SizedBox(height: 2.0),
                              Text(
                                '${widget.client.level} · ${widget.client.age} yrs · ${WeightUnits.format(widget.client.weightKg, isKg: widget.state.isKg)} ${WeightUnits.label(widget.state.isKg)}',
                                style: AppTypography.footnote.copyWith(
                                  color: isDark
                                      ? AppColors.darkSecondaryText
                                      : AppColors.lightSecondaryText,
                                ),
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                widget.client.goal,
                                style: AppTypography.caption.copyWith(
                                  color:
                                      isDark ? Colors.white70 : Colors.black87,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16.0),

                    // Restrictions warning if present
                    if (widget.client.restrictions != null &&
                        widget.client.restrictions!.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16.0),
                        padding: const EdgeInsets.all(12.0),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2A2010)
                              : const Color(0xFFFFF9E6),
                          borderRadius: BorderRadius.circular(12.0),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF554015)
                                : const Color(0xFFFFD580),
                            width: 0.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded,
                                size: 18.0, color: Color(0xFFFFA500)),
                            const SizedBox(width: 10.0),
                            Expanded(
                              child: Text(
                                widget.client.restrictions!,
                                style: TextStyle(
                                  fontSize: 12.0,
                                  color: isDark
                                      ? const Color(0xFFFFD580)
                                      : const Color(0xFF7A5200),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Session Package Balance Indicator
                    Container(
                      margin: const EdgeInsets.only(bottom: 12.0),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14.0, vertical: 10.0),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1C1C1E)
                            : const Color(0xFFF2F2F7),
                        borderRadius: BorderRadius.circular(14.0),
                        border: Border.all(
                          color: widget.client.isLowOnSessions
                              ? Colors.orange.withValues(alpha: 0.5)
                              : AppTheme.hairline(isDark),
                          width: widget.client.isLowOnSessions ? 1.0 : 0.5,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                widget.client.isLowOnSessions
                                    ? Icons.timelapse_outlined
                                    : Icons.check_circle_outline,
                                size: 16.0,
                                color: widget.client.isLowOnSessions
                                    ? Colors.orange
                                    : AppColors.successGreen,
                              ),
                              const SizedBox(width: 8.0),
                              Text(
                                'Sessions Balance',
                                style: AppTypography.footnote.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color:
                                      isDark ? Colors.white70 : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8.0, vertical: 3.0),
                            decoration: BoxDecoration(
                              color: widget.client.isLowOnSessions
                                  ? Colors.orange.withValues(alpha: 0.15)
                                  : AppColors.successGreen
                                      .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6.0),
                            ),
                            child: Text(
                              '${widget.client.remainingSessions} / ${widget.client.totalSessionsPurchased} REMAINING',
                              style: TextStyle(
                                fontSize: 10.0,
                                fontWeight: FontWeight.w800,
                                color: widget.client.isLowOnSessions
                                    ? Colors.orange
                                    : AppColors.successGreen,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Primary Action: Start Session with Client
                    ApplePillButton(
                      label: _isStartingWorkout
                          ? 'Preparing Session…'
                          : 'Start Live Workout Session',
                      icon: const Icon(Icons.play_arrow, size: 18.0),
                      width: double.infinity,
                      variant: AppleButtonVariant.primary,
                      onPressed:
                          _isStartingWorkout ? null : _startWorkoutWithClient,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Segmented Navigation
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenMargin, vertical: 8.0),
              child: AppleSegmentedControl<String>(
                values: const ['Workout', 'Progress', 'History'],
                labels: const ['Workout', 'Progress', 'History'],
                selectedValue: _activeTab,
                onValueChanged: (v) => setState(() => _activeTab = v),
              ),
            ),
          ),

          if (_activeTab == 'Workout')
            SliverToBoxAdapter(
              child: InsetGroupedList(
                headerText: 'WORKOUT PROGRAM',
                children: [
                  ListTile(
                    title: Text(widget.state.templates
                            .where((item) => item.id == _assignedProgramId)
                            .firstOrNull
                            ?.title ??
                        currentClient.assignedWorkoutProgramTitle ??
                        'No program assigned'),
                    subtitle:
                        const Text('Programs can be reused across clients.'),
                    trailing: TextButton(
                      onPressed: _chooseWorkoutProgram,
                      child: Text(
                          _assignedProgramId == null ? 'Assign' : 'Change'),
                    ),
                  ),
                ],
              ),
            ),
          if (_activeTab == 'Workout')
            SliverToBoxAdapter(
              child: InsetGroupedList(
                headerText:
                    'Assigned Exercises (${currentClient.assignedExercises.length})',
                children: currentClient.assignedExercises.map((e) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 12.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.name,
                                style: AppTypography.headline
                                    .copyWith(fontSize: 15.0)),
                            const SizedBox(height: 2.0),
                            Text(
                              '${e.targetSets} sets × ${e.targetReps} · Rest ${e.restSeconds}s',
                              style: AppTypography.footnote.copyWith(
                                color: isDark
                                    ? AppColors.darkSecondaryText
                                    : AppColors.lightSecondaryText,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10.0, vertical: 4.0),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF2C2C2E)
                                : const Color(0xFFE5E5EA),
                            borderRadius: BorderRadius.circular(8.0),
                          ),
                          child: Text(
                            e.targetWeightKg > 0
                                ? '${WeightUnits.format(e.targetWeightKg, isKg: widget.state.isKg)} ${WeightUnits.label(widget.state.isKg)}'
                                : 'BW',
                            style: AppTypography.tabularDataSmall,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            )
          else if (_activeTab == 'Progress')
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.screenMargin),
                child: Column(
                  children: [
                    Container(
                      height: 180.0,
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
                              width: 0.5),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Body Weight Trend',
                                  style: AppTypography.headline
                                      .copyWith(fontSize: 15.0)),
                              Text(
                                '${WeightUnits.format(widget.client.weightKg, isKg: widget.state.isKg)} ${WeightUnits.label(widget.state.isKg)}',
                                style: AppTypography.tabularDataMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10.0),
                          Expanded(
                            child: CustomPaint(
                              painter: _BodyWeightChartPainter(
                                  logs: widget.client.weightHistory,
                                  isDark: isDark),
                              child: Container(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16.0),
                    InsetGroupedList(
                      headerText: 'Weigh-In Logs',
                      children: widget.client.weightHistory.reversed.map((log) {
                        return ListTile(
                          title: Text(
                              '${log.date.month}/${log.date.day}/${log.date.year}',
                              style: AppTypography.body),
                          trailing: Text(
                              '${WeightUnits.format(log.weightKg, isKg: widget.state.isKg)} ${WeightUnits.label(widget.state.isKg)}',
                              style: AppTypography.tabularDataSmall),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: InsetGroupedList(
                headerText: 'Coaching Session History',
                children: widget.client.pastWorkouts.map((w) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 12.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle_outline,
                            size: 18.0, color: AppColors.successGreen),
                        const SizedBox(width: 12.0),
                        Expanded(
                          child: Text(
                            w,
                            style: AppTypography.footnote.copyWith(
                              color: isDark ? Colors.white : Colors.black,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 80.0)),
        ],
      ),
    );
  }
}

class _BodyWeightChartPainter extends CustomPainter {
  final List<WeightLog> logs;
  final bool isDark;

  _BodyWeightChartPainter({required this.logs, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    if (logs.length < 2) return;
    final paint = Paint()
      ..color = isDark ? Colors.white : Colors.black
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final minW =
        logs.map((l) => l.weightKg).reduce((a, b) => a < b ? a : b) - 1.0;
    final maxW =
        logs.map((l) => l.weightKg).reduce((a, b) => a > b ? a : b) + 1.0;
    final range = (maxW - minW) == 0 ? 1.0 : (maxW - minW);

    final path = Path();
    for (int i = 0; i < logs.length; i++) {
      final x = (i / (logs.length - 1)) * size.width;
      final y = size.height - ((logs[i].weightKg - minW) / range) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);

    // Draw endpoint dot
    final lastX = size.width;
    final lastY =
        size.height - ((logs.last.weightKg - minW) / range) * size.height;
    final dotPaint = Paint()..color = AppColors.successGreen;
    canvas.drawCircle(Offset(lastX, lastY), 4.5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
