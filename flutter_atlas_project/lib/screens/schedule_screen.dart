import 'package:flutter/material.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../widgets/apple_bottom_sheet.dart';
import '../widgets/inset_grouped_list.dart';
import 'live_workout_screen.dart';
import 'session_cancel_confirmation.dart';
import 'session_summary_screen.dart';
import '../utils/firebase_error_mapper.dart';
import '../widgets/bulk_schedule_editor.dart';
import '../widgets/shift_sessions_editor.dart';

class ScheduleScreen extends StatefulWidget {
  final AtlasState state;

  const ScheduleScreen({super.key, required this.state});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  DateTime _selectedDate = DateTime.now();

  void _showScheduleOptions(BuildContext context) {
    showAppleModalSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Schedule one workout'),
              onTap: () {
                Navigator.pop(sheetContext);
                _showAddSessionSheet(context);
              },
            ),
            ListTile(
              title: const Text('Schedule all sessions'),
              onTap: () {
                Navigator.pop(sheetContext);
                _showBulkScheduleSheet(context);
              },
            ),
            ListTile(
              title: const Text('Shift remaining sessions'),
              onTap: () {
                Navigator.pop(sheetContext);
                _showShiftSessionsSheet(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showBulkScheduleSheet(BuildContext context) {
    final activeClients = widget.state.clients.where((client) =>
        client.isActive && client.coachId == widget.state.currentCoachId);
    if (activeClients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No assigned clients are available to schedule.'),
        ),
      );
      return;
    }
    showAppleModalSheet(
      context: context,
      builder: (_) => BulkScheduleEditor(
        state: widget.state,
        onSaved: (date) {
          if (mounted) setState(() => _selectedDate = date);
        },
      ),
    );
  }

  void _showShiftSessionsSheet(BuildContext context) {
    final activeClients = widget.state.clients.where((client) =>
        client.isActive && client.coachId == widget.state.currentCoachId);
    if (activeClients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No assigned clients are available to shift.'),
        ),
      );
      return;
    }
    showAppleModalSheet(
      context: context,
      builder: (_) => ShiftSessionsEditor(
        state: widget.state,
        onSaved: (date) {
          if (mounted) setState(() => _selectedDate = date);
        },
      ),
    );
  }

  void _showAddSessionSheet(BuildContext context) {
    final activeClients = widget.state.clients
        .where((client) =>
            client.isActive && client.coachId == widget.state.currentCoachId)
        .toList();
    if (activeClients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('No assigned clients are available to schedule.')),
      );
      return;
    }
    if (widget.state.templates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a workout program to schedule.')),
      );
      return;
    }
    String selectedClientId = activeClients.first.id;
    String selectedProgramId = widget.state.templates.first.id;
    DateTime selectedDate = _selectedDate;
    TimeOfDay selectedTime = TimeOfDay.now();

    showAppleModalSheet(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final selectedProgram = widget.state.templates
                .where((program) => program.id == selectedProgramId)
                .firstOrNull;
            if (selectedProgram == null) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Text('This workout program is no longer available.'),
              );
            }
            final formattedDate =
                '${selectedDate.month}/${selectedDate.day}/${selectedDate.year}';
            final formattedTime =
                '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}';

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20.0,
                20.0,
                20.0,
                MediaQuery.of(context).viewInsets.bottom + 20.0,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Schedule Workout',
                        style: AppTypography.headline),
                    const SizedBox(height: 16.0),
                    Text('CLIENT',
                        style: AppTypography.caption
                            .copyWith(color: AppColors.lightSecondaryText)),
                    const SizedBox(height: 6.0),
                    DropdownButtonFormField<String>(
                      initialValue: selectedClientId,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: isDark
                            ? AppColors.darkGroupedBackground
                            : AppColors.lightGroupedBackground,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12.0),
                            borderSide: BorderSide.none),
                      ),
                      items: activeClients.map((c) {
                        return DropdownMenuItem(
                            value: c.id,
                            child: Text(c.name, style: AppTypography.body));
                      }).toList(),
                      onChanged: (v) =>
                          setSheetState(() => selectedClientId = v!),
                    ),
                    const SizedBox(height: 16.0),
                    Text('WORKOUT PROGRAM',
                        style: AppTypography.caption
                            .copyWith(color: AppColors.lightSecondaryText)),
                    const SizedBox(height: 6.0),
                    DropdownButtonFormField<String>(
                      initialValue: selectedProgramId,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: isDark
                            ? AppColors.darkGroupedBackground
                            : AppColors.lightGroupedBackground,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.0),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: widget.state.templates.map((program) {
                        return DropdownMenuItem(
                          value: program.id,
                          child: Text(program.title, style: AppTypography.body),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setSheetState(() => selectedProgramId = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12.0),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: Text(formattedDate),
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: selectedDate,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (date != null) {
                                setSheetState(() => selectedDate = date);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8.0),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.access_time),
                            label: Text(formattedTime),
                            onPressed: () async {
                              final time = await showTimePicker(
                                context: context,
                                initialTime: selectedTime,
                              );
                              if (time != null) {
                                setSheetState(() => selectedTime = time);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16.0),
                    ApplePillButton(
                      label: 'Add to Schedule',
                      width: double.infinity,
                      onPressed: () async {
                        final client = widget.state.clients
                            .where((c) => c.id == selectedClientId)
                            .firstOrNull;
                        if (client == null) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('This client is no longer available.'),
                            ),
                          );
                          return;
                        }
                        try {
                          await widget.state.addSession(
                            CoachingSession(
                              id: 's_${DateTime.now().microsecondsSinceEpoch}',
                              clientId: client.id,
                              clientName: client.name,
                              coachId: widget.state.currentCoachId,
                              workoutType: selectedProgram.focus,
                              workoutProgramId: selectedProgram.id,
                              workoutProgramTitle: selectedProgram.title,
                              workoutExercises: selectedProgram.exercises
                                  .map((exercise) =>
                                      exercise.copyWith(completedSets: 0))
                                  .toList(),
                              date: selectedDate,
                              startTime: formattedTime,
                              durationMinutes: selectedProgram.durationMinutes,
                            ),
                          );
                        } catch (error, stack) {
                          if (!ctx.mounted) return;
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text(FirebaseErrorMapper.map(
                                error,
                                stackTrace: stack,
                              )),
                            ),
                          );
                          return;
                        }
                        if (!ctx.mounted) return;
                        setState(() => _selectedDate = selectedDate);
                        Navigator.pop(ctx);
                      },
                    ),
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
    final daySessions = widget.state.sessions.where((s) {
      return s.coachId == widget.state.currentCoachId &&
          s.date.year == _selectedDate.year &&
          s.date.month == _selectedDate.month &&
          s.date.day == _selectedDate.day;
    }).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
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
                        const Text('Schedule', style: AppTypography.largeTitle),
                        Text(
                          MaterialLocalizations.of(context)
                              .formatMediumDate(_selectedDate),
                          style: AppTypography.footnote.copyWith(
                            color: isDark
                                ? AppColors.darkSecondaryText
                                : AppColors.lightSecondaryText,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.calendar_month, size: 24.0),
                      tooltip: 'Choose schedule date',
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (date != null) {
                          setState(() => _selectedDate = date);
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle, size: 28.0),
                      tooltip: 'Schedule workouts',
                      onPressed: () => _showScheduleOptions(context),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: InsetGroupedList(
                headerText: 'Timeline',
                children: daySessions.isEmpty
                    ? [
                        Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Center(
                            child: Text(
                              widget.state.sessions.any((session) =>
                                      session.coachId ==
                                      widget.state.currentCoachId)
                                  ? 'No workouts scheduled for this date.'
                                  : 'No workouts scheduled yet.',
                              textAlign: TextAlign.center,
                              style: AppTypography.subhead.copyWith(
                                color: isDark
                                    ? AppColors.darkSecondaryText
                                    : AppColors.lightSecondaryText,
                              ),
                            ),
                          ),
                        ),
                      ]
                    : daySessions.map((session) {
                        final matchingClients = widget.state.clients
                            .where((item) => item.id == session.clientId)
                            .toList();
                        final client = matchingClients.isEmpty
                            ? null
                            : matchingClients.first;
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16.0, vertical: 6.0),
                          leading: Text(session.startTime,
                              style: AppTypography.tabularDataMedium),
                          title: Text(client?.name ?? session.clientName,
                              style: AppTypography.headline
                                  .copyWith(fontSize: 16.0)),
                          subtitle: Text(
                              '${session.workoutProgramTitle ?? ((session.workoutExercises?.isNotEmpty ?? false) ? session.workoutType.name.toUpperCase() : 'No workout attached')} · ${session.durationMinutes}m'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (session.status != SessionStatus.completed &&
                                  session.status != SessionStatus.cancelled)
                                IconButton(
                                  tooltip: 'Cancel session',
                                  icon: const Icon(Icons.event_busy_outlined),
                                  onPressed: () =>
                                      showSessionCancelConfirmation(
                                    context,
                                    widget.state,
                                    session,
                                  ),
                                ),
                              if (session.status == SessionStatus.cancelled)
                                const Text('Cancelled')
                              else
                                ApplePillButton(
                                  label:
                                      session.status == SessionStatus.completed
                                          ? 'Summary'
                                          : session.status ==
                                                  SessionStatus.inProgress
                                              ? 'Resume'
                                              : 'Start',
                                  height: 32.0,
                                  onPressed: () {
                                    if (session.status ==
                                        SessionStatus.completed) {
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
                                    if (client == null) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'This client is no longer available.',
                                          ),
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
          ],
        ),
      ),
    );
  }
}
