import 'package:flutter/material.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../widgets/apple_bottom_sheet.dart';
import '../widgets/inset_grouped_list.dart';
import 'live_workout_screen.dart';

class ScheduleScreen extends StatefulWidget {
  final AtlasState state;

  const ScheduleScreen({super.key, required this.state});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  DateTime _selectedDate = DateTime.now();

  void _showAddSessionSheet(BuildContext context) {
    final activeClients =
        widget.state.clients.where((client) => client.isActive).toList();
    if (activeClients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add or restore a client to schedule.')),
      );
      return;
    }
    String selectedClientId = activeClients.first.id;
    WorkoutType selectedType = WorkoutType.push;
    String startTime = '09:00';
    int duration = 60;

    showAppleModalSheet(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;

            return Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('New Coaching Session', style: AppTypography.headline),
                  const SizedBox(height: 16.0),
                  Text('CLIENT',
                      style: AppTypography.caption
                          .copyWith(color: AppColors.lightSecondaryText)),
                  const SizedBox(height: 6.0),
                  DropdownButtonFormField<String>(
                    value: selectedClientId,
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
                  Text('WORKOUT TYPE',
                      style: AppTypography.caption
                          .copyWith(color: AppColors.lightSecondaryText)),
                  const SizedBox(height: 6.0),
                  Wrap(
                    spacing: 8.0,
                    children: WorkoutType.values.map((type) {
                      final isSel = selectedType == type;
                      return ChoiceChip(
                        label: Text(type.name.toUpperCase()),
                        selected: isSel,
                        selectedColor: isDark ? Colors.white : Colors.black,
                        labelStyle: TextStyle(
                            color: isSel
                                ? (isDark ? Colors.black : Colors.white)
                                : null),
                        onSelected: (_) =>
                            setSheetState(() => selectedType = type),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24.0),
                  ApplePillButton(
                    label: 'Add to Schedule',
                    width: double.infinity,
                    onPressed: () {
                      final client = widget.state.clients
                          .firstWhere((c) => c.id == selectedClientId);
                      widget.state.addSession(
                        CoachingSession(
                          id: 's_${DateTime.now().millisecondsSinceEpoch}',
                          clientId: client.id,
                          clientName: client.name,
                          workoutType: selectedType,
                          date: _selectedDate,
                          startTime: startTime,
                          durationMinutes: duration,
                        ),
                      );
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final daySessions = widget.state.sessions.where((s) {
      return s.date.year == _selectedDate.year &&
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
                    Text('Schedule', style: AppTypography.largeTitle),
                    IconButton(
                      icon: const Icon(Icons.add_circle, size: 28.0),
                      onPressed: () => _showAddSessionSheet(context),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: InsetGroupedList(
                headerText: 'Timeline',
                children: daySessions.map((session) {
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 6.0),
                    leading: Text(session.startTime,
                        style: AppTypography.tabularDataMedium),
                    title: Text(session.clientName,
                        style: AppTypography.headline.copyWith(fontSize: 16.0)),
                    subtitle: Text(
                        '${session.workoutType.name.toUpperCase()} · ${session.durationMinutes}m'),
                    trailing: ApplePillButton(
                      label: session.status == SessionStatus.completed
                          ? 'Summary'
                          : 'Start',
                      height: 32.0,
                      onPressed: () {
                        final client = widget.state.clients
                            .firstWhere((c) => c.id == session.clientId);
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
