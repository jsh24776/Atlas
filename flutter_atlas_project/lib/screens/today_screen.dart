import 'package:flutter/material.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../widgets/inset_grouped_list.dart';
import 'live_workout_screen.dart';
import 'session_cancel_confirmation.dart';
import 'session_summary_screen.dart';

class TodayScreen extends StatefulWidget {
  final AtlasState state;
  final ValueChanged<String> onOpenClientDetail;

  const TodayScreen({
    super.key,
    required this.state,
    required this.onOpenClientDetail,
  });

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDay = DateTime(now.year, now.month, now.day);
  }

  String _formatWorkoutLabel(WorkoutType type) {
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
        return 'Cardio';
      case WorkoutType.rest:
        return 'Rest';
    }
  }

  DateTime _sessionStartAt(CoachingSession session) {
    final timeParts = session.startTime.split(':');
    final hour = int.tryParse(timeParts.first) ?? session.date.hour;
    final minute = timeParts.length > 1 ? int.tryParse(timeParts[1]) ?? 0 : 0;
    return DateTime(
      session.date.year,
      session.date.month,
      session.date.day,
      hour.clamp(0, 23).toInt(),
      minute.clamp(0, 59).toInt(),
    );
  }

  String _relativeStartLabel(CoachingSession session, DateTime now) {
    final difference = _sessionStartAt(session).difference(now);
    if (difference.inSeconds >= 0) {
      if (difference.inSeconds < 60) return 'Starts now';
      return 'Starts in ${(difference.inSeconds / 60).ceil()}m';
    }
    if (difference.inSeconds > -60) return 'Started just now';
    return 'Started ${difference.inMinutes.abs()}m ago';
  }

  String _greeting(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final todaySessions = widget.state.sessions.where((s) {
      return DateUtils.isSameDay(s.date, _selectedDay);
    }).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
    final now = DateTime.now();
    final isSelectedDayToday = DateUtils.isSameDay(_selectedDay, now);

    final totalScheduled = todaySessions.length;
    final completedCount =
        todaySessions.where((s) => s.status == SessionStatus.completed).length;
    final allDone = totalScheduled > 0 && completedCount == totalScheduled;

    final upNext = todaySessions.firstWhere(
      (s) =>
          s.status == SessionStatus.pending ||
          s.status == SessionStatus.inProgress,
      orElse: () => CoachingSession(
        id: '',
        clientId: '',
        clientName: '',
        workoutType: WorkoutType.rest,
        date: DateTime.now(),
        startTime: '',
        durationMinutes: 0,
      ),
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screenMargin,
                    16.0, AppSpacing.screenMargin, 4.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      MaterialLocalizations.of(context)
                          .formatFullDate(_selectedDay)
                          .toUpperCase(),
                      style: AppTypography.caption.copyWith(
                        color: isDark
                            ? AppColors.darkSecondaryText
                            : AppColors.lightSecondaryText,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      isSelectedDayToday
                          ? 'Today'
                          : MaterialLocalizations.of(context)
                              .formatMediumDate(_selectedDay),
                      style: AppTypography.largeTitle.copyWith(
                        color: isDark
                            ? AppColors.darkPrimaryText
                            : AppColors.lightPrimaryText,
                      ),
                    ),
                    Text(
                      '${_greeting(now.hour)}, ${widget.state.coachName.split(' ').first}.',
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

            // Week Strip: M T W T F S S
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenMargin, vertical: 12.0),
                padding:
                    const EdgeInsets.symmetric(vertical: 8.0, horizontal: 6.0),
                decoration: ShapeDecoration(
                  color: isDark
                      ? AppColors.darkGroupedBackground
                      : AppColors.lightGroupedBackground,
                  shape: const ContinuousRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(36.0)),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(7, (index) {
                    final today = DateTime(now.year, now.month, now.day);
                    final monday =
                        today.subtract(Duration(days: today.weekday - 1));
                    final dayDate = monday.add(Duration(days: index));
                    final isSelected =
                        DateUtils.isSameDay(dayDate, _selectedDay);
                    final letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                    final hasSessions = widget.state.sessions.any(
                      (s) =>
                          DateUtils.isSameDay(s.date, dayDate) &&
                          s.status != SessionStatus.cancelled,
                    );

                    return GestureDetector(
                      onTap: () => setState(() => _selectedDay =
                          DateTime(dayDate.year, dayDate.month, dayDate.day)),
                      child: Container(
                        width: 42.0,
                        padding: const EdgeInsets.symmetric(vertical: 6.0),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? (isDark ? Colors.white : Colors.black)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14.0),
                        ),
                        child: Column(
                          children: [
                            Text(
                              letters[index],
                              style: AppTypography.caption.copyWith(
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? (isDark ? Colors.black : Colors.white)
                                    : (isDark
                                        ? AppColors.darkSecondaryText
                                        : AppColors.lightSecondaryText),
                              ),
                            ),
                            const SizedBox(height: 2.0),
                            Text(
                              '${dayDate.day}',
                              style: AppTypography.tabularDataSmall.copyWith(
                                color: isSelected
                                    ? (isDark ? Colors.black : Colors.white)
                                    : (isDark ? Colors.white : Colors.black),
                              ),
                            ),
                            const SizedBox(height: 4.0),
                            Container(
                              width: 4.0,
                              height: 4.0,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: hasSessions
                                    ? (isSelected
                                        ? (isDark ? Colors.black : Colors.white)
                                        : (isDark
                                            ? Colors.white70
                                            : Colors.black87))
                                    : Colors.transparent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),

            // Progress Bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenMargin, vertical: 4.0),
                child: Container(
                  padding: const EdgeInsets.all(14.0),
                  decoration: ShapeDecoration(
                    color: isDark ? AppColors.darkCard : AppColors.lightCard,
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
                          Text('Daily Target',
                              style: AppTypography.footnote.copyWith(
                                  color: AppColors.lightSecondaryText)),
                          Text(
                            '$completedCount of $totalScheduled completed',
                            style: AppTypography.footnote.copyWith(
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8.0),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4.0),
                        child: LinearProgressIndicator(
                          value: totalScheduled > 0
                              ? (completedCount / totalScheduled)
                              : 0,
                          minHeight: 6.0,
                          backgroundColor: isDark
                              ? const Color(0xFF2C2C2E)
                              : const Color(0xFFE5E5EA),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            allDone
                                ? AppColors.successGreen
                                : (isDark ? Colors.white : Colors.black),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Low-Session Warning Alert for Coach
            if (widget.state.lowSessionClients.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenMargin, vertical: 4.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14.0, vertical: 10.0),
                    decoration: ShapeDecoration(
                      color: isDark
                          ? const Color(0xFF2C2010)
                          : const Color(0xFFFFF7ED),
                      shape: ContinuousRectangleBorder(
                        borderRadius:
                            const BorderRadius.all(Radius.circular(28.0)),
                        side: BorderSide(
                          color: isDark
                              ? Colors.orange.withValues(alpha: 0.3)
                              : Colors.orange.withValues(alpha: 0.4),
                          width: 1.0,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            size: 20, color: Colors.orange),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SESSION RENEWAL DUE',
                                style: AppTypography.caption.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: Colors.orange,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              Text(
                                '${widget.state.lowSessionClients.first.name} has ${widget.state.lowSessionClients.first.remainingSessions} sessions left.',
                                style: AppTypography.footnote.copyWith(
                                  color:
                                      isDark ? Colors.white70 : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'RENEWAL',
                            style: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w800,
                              color: Colors.orange,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // "Up Next" Hero Card
            if (upNext.id.isNotEmpty && !allDone)
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenMargin, vertical: 8.0),
                  padding: const EdgeInsets.all(20.0),
                  decoration: ShapeDecoration(
                    color: Colors.black,
                    shape: const ContinuousRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(44.0)),
                    ),
                    shadows: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 18.0,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10.0, vertical: 4.0),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius:
                                  BorderRadius.circular(AppRadii.pill),
                            ),
                            child: Text(
                              'UP NEXT · ${upNext.startTime}',
                              style: AppTypography.caption.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          Text('${upNext.durationMinutes}m',
                              style: AppTypography.footnote
                                  .copyWith(color: Colors.white70)),
                        ],
                      ),
                      const SizedBox(height: 12.0),
                      Text(
                        upNext.clientName,
                        style: AppTypography.title
                            .copyWith(color: Colors.white, fontSize: 22.0),
                      ),
                      Text(
                        '${_formatWorkoutLabel(upNext.workoutType)} Focus · ${upNext.location}',
                        style: AppTypography.footnote
                            .copyWith(color: const Color(0xFF8E8E93)),
                      ),
                      const SizedBox(height: 16.0),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ApplePillButton(
                          label: upNext.status == SessionStatus.inProgress
                              ? 'Resume'
                              : 'Start session',
                          icon: const Icon(Icons.play_arrow,
                              size: 16.0, color: Colors.black),
                          variant: AppleButtonVariant.primary,
                          height: 38.0,
                          onPressed: () {
                            final client = widget.state.clients
                                .where((c) => c.id == upNext.clientId)
                                .firstOrNull;
                            if (client == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'This client is no longer available.'),
                                ),
                              );
                              return;
                            }
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => LiveWorkoutScreen(
                                  session: upNext,
                                  client: client,
                                  state: widget.state,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // All Done For Today Celebration Card
            if (allDone)
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.all(AppSpacing.screenMargin),
                  padding: const EdgeInsets.all(24.0),
                  decoration: ShapeDecoration(
                    color: isDark ? AppColors.darkCard : AppColors.lightCard,
                    shape: ContinuousRectangleBorder(
                      borderRadius:
                          const BorderRadius.all(Radius.circular(44.0)),
                      side: BorderSide(
                          color: isDark
                              ? AppColors.darkHairline
                              : AppColors.lightHairline,
                          width: 0.5),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.check_circle_rounded,
                          color: AppColors.successGreen, size: 48.0),
                      const SizedBox(height: 10.0),
                      const Text('All done for today!',
                          style: AppTypography.headline),
                      const SizedBox(height: 4.0),
                      Text(
                        'Every athlete completed their session. Solid coaching work.',
                        textAlign: TextAlign.center,
                        style: AppTypography.footnote
                            .copyWith(color: AppColors.lightSecondaryText),
                      ),
                    ],
                  ),
                ),
              ),

            // Today's Inset Grouped Schedule List
            SliverToBoxAdapter(
              child: InsetGroupedList(
                headerText: "Today's Schedule",
                children: todaySessions.map((session) {
                  final isCompleted = session.status == SessionStatus.completed;
                  final isInProgress =
                      session.status == SessionStatus.inProgress;
                  final isCancelled = session.status == SessionStatus.cancelled;
                  final isRest = session.workoutType == WorkoutType.rest;

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14.0, vertical: 12.0),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20.0,
                          backgroundColor: isDark
                              ? const Color(0xFF2C2C2E)
                              : const Color(0xFFE5E5EA),
                          child: Text(
                            session.clientName
                                .split(' ')
                                .map((n) => n[0])
                                .take(2)
                                .join(),
                            style: AppTypography.footnote.copyWith(
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(session.clientName,
                                      style: AppTypography.headline
                                          .copyWith(fontSize: 15.0)),
                                  if (isCompleted) ...[
                                    const SizedBox(width: 4.0),
                                    const Icon(Icons.check_circle,
                                        size: 14.0,
                                        color: AppColors.successGreen),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                '${_formatWorkoutLabel(session.workoutType)} · ${session.startTime}',
                                style: AppTypography.footnote.copyWith(
                                    color: AppColors.lightSecondaryText),
                              ),
                              Text(
                                isCompleted
                                    ? 'Duration: ${session.durationMinutes}m'
                                    : isCancelled
                                        ? 'Cancelled'
                                        : isInProgress
                                            ? 'Live · In Progress'
                                            : _relativeStartLabel(
                                                session, DateTime.now()),
                                style: AppTypography.caption.copyWith(
                                  color: isInProgress
                                      ? AppColors.successGreen
                                      : AppColors.lightSecondaryText,
                                  fontWeight: isInProgress
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isCompleted && !isCancelled)
                          IconButton(
                            tooltip: 'Cancel session',
                            icon: const Icon(Icons.event_busy_outlined),
                            onPressed: () => showSessionCancelConfirmation(
                              context,
                              widget.state,
                              session,
                            ),
                          ),
                        if (!isRest && !isCancelled)
                          ApplePillButton(
                            label: isCompleted
                                ? 'Summary'
                                : (isInProgress ? 'Resume' : 'Start'),
                            variant: isCompleted
                                ? AppleButtonVariant.secondary
                                : AppleButtonVariant.primary,
                            height: 32.0,
                            onPressed: () {
                              if (isCompleted) {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => SessionSummaryScreen(
                                      session: session,
                                      isKg: widget.state.isKg,
                                    ),
                                  ),
                                );
                                return;
                              }
                              final client = widget.state.clients
                                  .where((c) => c.id == session.clientId)
                                  .firstOrNull;
                              if (client == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'This client is no longer available.'),
                                  ),
                                );
                                return;
                              }
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => LiveWorkoutScreen(
                                    session: session,
                                    client: client,
                                    state: widget.state,
                                  ),
                                ),
                              );
                            },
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
      ),
    );
  }
}
