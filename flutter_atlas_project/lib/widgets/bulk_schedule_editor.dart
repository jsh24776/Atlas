import 'package:flutter/material.dart';

import '../data/atlas_workout_programs.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../utils/bulk_schedule.dart';
import '../utils/bulk_schedule_workouts.dart';
import '../utils/firebase_error_mapper.dart';
import '../utils/schedule_ux.dart';
import 'apple_button.dart';

class BulkScheduleEditor extends StatefulWidget {
  const BulkScheduleEditor({super.key, required this.state, this.onSaved});

  final AtlasState state;
  final ValueChanged<DateTime>? onSaved;

  @override
  State<BulkScheduleEditor> createState() => _BulkScheduleEditorState();
}

class _BulkScheduleEditorState extends State<BulkScheduleEditor> {
  final _countController = TextEditingController();
  late String _clientId;
  late DateTime _startDate;
  late TimeOfDay _startTime;
  String _selectedPlanKey = 'none';
  BulkScheduleMode _mode = BulkScheduleMode.restDays;
  final Set<int> _trainingDays = {
    DateTime.monday,
    DateTime.wednesday,
    DateTime.friday
  };
  final Set<int> _daysOff = {DateTime.saturday, DateTime.sunday};
  List<_BulkScheduleDraft>? _drafts;
  int _targetCount = 0;
  String? _errorMessage;
  bool _saving = false;

  List<Client> get _clients => widget.state.clients
      .where((client) =>
          client.isActive && client.coachId == widget.state.currentCoachId)
      .toList();

  Client? get _selectedClient =>
      _clients.where((client) => client.id == _clientId).firstOrNull;

  List<WorkoutTemplate> get _availablePrograms {
    final programs = <String, WorkoutTemplate>{
      for (final template in atlasWorkoutTemplates()) template.id: template,
    };
    for (final template in widget.state.templates) {
      programs.putIfAbsent(template.id, () => template);
    }
    return programs.values.toList();
  }

  List<WorkoutTemplate> get _assignmentSequence {
    if (_selectedPlanKey == 'none') return const [];
    if (_selectedPlanKey.startsWith('program:')) {
      final id = _selectedPlanKey.substring('program:'.length);
      return _availablePrograms.where((program) => program.id == id).toList();
    }
    if (_selectedPlanKey.startsWith('rotation:')) {
      final id = _selectedPlanKey.substring('rotation:'.length);
      final rotation = atlasWorkoutRotationPresets
          .where((preset) => preset.id == id)
          .firstOrNull;
      if (rotation == null) return const [];
      return [
        for (final programId in rotation.programIds)
          ..._availablePrograms.where((program) => program.id == programId),
      ];
    }
    return const [];
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().add(const Duration(hours: 1));
    _startDate = DateTime(now.year, now.month, now.day);
    _startTime = TimeOfDay.fromDateTime(now);
    _clientId = _clients.first.id;
    _setDefaultCount();
  }

  @override
  void dispose() {
    _countController.dispose();
    super.dispose();
  }

  int _remainingUnscheduled(Client client) {
    final scheduled = widget.state.sessions.where((session) =>
        session.clientId == client.id &&
        (session.status == SessionStatus.pending ||
            session.status == SessionStatus.inProgress));
    return (client.remainingSessions - scheduled.length).clamp(0, 1 << 30);
  }

  void _setDefaultCount() {
    final client = _selectedClient;
    final remaining = client == null ? 0 : _remainingUnscheduled(client);
    _countController.text = '$remaining';
  }

  void _invalidatePreview() {
    setState(() {
      _drafts = null;
      _errorMessage = null;
    });
  }

  String get _timeText =>
      '${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}';

  void _generatePreview() {
    final client = _selectedClient;
    final count = int.tryParse(_countController.text);
    if (client == null || count == null || count < 1) {
      setState(() => _errorMessage = 'Choose a client and session count.');
      return;
    }
    final remaining = _remainingUnscheduled(client);
    if (count > remaining) {
      setState(() => _errorMessage =
          'You can schedule at most $remaining unscheduled sessions for this client.');
      return;
    }
    if (count > 500) {
      setState(() => _errorMessage =
          'A single atomic batch can schedule at most 500 sessions. Reduce the number and try again.');
      return;
    }
    try {
      final dates = generateBulkScheduleDates(
        startDate: _startDate,
        startTime: _timeText,
        count: count,
        mode: _mode,
        trainingDays: _trainingDays,
        daysOff: _daysOff,
      );
      setState(() {
        _targetCount = count;
        final assignments = assignWorkoutsInOrder(
          count: dates.length,
          sequence: _assignmentSequence,
        );
        _drafts = [
          for (var index = 0; index < dates.length; index++)
            _BulkScheduleDraft(
              id: 'bulk_${DateTime.now().microsecondsSinceEpoch}_$index',
              startAt: dates[index],
              workout: assignments[index],
            ),
        ];
        _errorMessage = null;
      });
    } catch (error, stack) {
      setState(() =>
          _errorMessage = FirebaseErrorMapper.map(error, stackTrace: stack));
    }
  }

  List<CoachingSession> _buildSessions() {
    final client = _selectedClient!;
    return _drafts!.map((draft) {
      final startAt = draft.startAt;
      final program = draft.workout;
      return CoachingSession(
        id: draft.id,
        clientId: client.id,
        clientName: client.name,
        coachId: widget.state.currentCoachId,
        workoutType: program?.focus ?? WorkoutType.fullBody,
        workoutProgramId: program?.id,
        workoutProgramTitle: program?.title,
        workoutExercises: program?.exercises
                .map((exercise) => exercise.copyWith(
                      completedSets: 0,
                      completedSetResults: const [],
                      hasRecordedSetResults: false,
                    ))
                .toList() ??
            const [],
        date: startAt,
        startTime:
            '${startAt.hour.toString().padLeft(2, '0')}:${startAt.minute.toString().padLeft(2, '0')}',
        durationMinutes: program?.durationMinutes ?? 60,
      );
    }).toList();
  }

  List<_BulkScheduleDraft> _reassignAutomaticWorkouts(
    List<_BulkScheduleDraft> drafts,
  ) {
    final overrides = <int, WorkoutTemplate?>{};
    for (var index = 0; index < drafts.length; index++) {
      if (drafts[index].hasWorkoutOverride) {
        overrides[index] = drafts[index].workout;
      }
    }
    final assignments = assignWorkoutsInOrder(
      count: drafts.length,
      sequence: _assignmentSequence,
      overrides: overrides,
    );
    return [
      for (var index = 0; index < drafts.length; index++)
        drafts[index].copyWith(
          workout: assignments[index],
          clearWorkout: assignments[index] == null,
        ),
    ];
  }

  List<_BulkScheduleDraft> _sortAndReassignWorkouts(
    Iterable<_BulkScheduleDraft> drafts,
  ) {
    final orderedDrafts = drafts.toList()
      ..sort((first, second) {
        final byStart = first.startAt.compareTo(second.startAt);
        return byStart != 0 ? byStart : first.id.compareTo(second.id);
      });
    return _reassignAutomaticWorkouts(orderedDrafts);
  }

  bool _isPast(_BulkScheduleDraft draft) =>
      draft.startAt.isBefore(DateTime.now());

  int _durationFor(_BulkScheduleDraft draft) =>
      draft.workout?.durationMinutes ?? 60;

  bool _hasConflict(int index) {
    final draft = _drafts![index];
    final existingConflict = widget.state.sessions.any((session) {
      if (session.coachId != widget.state.currentCoachId ||
          session.status == SessionStatus.completed ||
          session.status == SessionStatus.cancelled) {
        return false;
      }
      final startAt = sessionStartAt(session.date, session.startTime);
      return scheduleTimesOverlap(
        startAt: draft.startAt,
        durationMinutes: _durationFor(draft),
        otherStartAt: startAt,
        otherEndAt: startAt.add(Duration(minutes: session.durationMinutes)),
      );
    });
    if (existingConflict) return true;
    return _drafts!.asMap().entries.any((entry) {
      if (entry.key == index) return false;
      return scheduleTimesOverlap(
        startAt: draft.startAt,
        durationMinutes: _durationFor(draft),
        otherStartAt: entry.value.startAt,
        otherEndAt: entry.value.startAt
            .add(Duration(minutes: _durationFor(entry.value))),
      );
    });
  }

  bool get _hasUnresolvedDrafts {
    if (_drafts == null || _drafts!.isEmpty) return true;
    for (var index = 0; index < _drafts!.length; index++) {
      if (_isPast(_drafts![index]) || _hasConflict(index)) return true;
    }
    return false;
  }

  Future<void> _editDate(int index) async {
    final draft = _drafts![index];
    final today = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: draft.startAt,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    setState(() {
      final updatedDrafts = [..._drafts!];
      updatedDrafts[index] = draft.copyWith(
        startAt: DateTime(date.year, date.month, date.day, draft.startAt.hour,
            draft.startAt.minute),
      );
      _drafts = _sortAndReassignWorkouts(updatedDrafts);
    });
  }

  Future<void> _editTime(int index) async {
    final draft = _drafts![index];
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(draft.startAt),
    );
    if (time == null || !mounted) return;
    setState(() {
      final updatedDrafts = [..._drafts!];
      updatedDrafts[index] = draft.copyWith(
        startAt: DateTime(
          draft.startAt.year,
          draft.startAt.month,
          draft.startAt.day,
          time.hour,
          time.minute,
        ),
      );
      _drafts = _sortAndReassignWorkouts(updatedDrafts);
    });
  }

  void _extendPreview() {
    final drafts = _drafts;
    if (drafts == null || drafts.isEmpty) return;
    final missing = _targetCount - drafts.length;
    if (missing <= 0) return;
    final lastDate = drafts
        .map((draft) => draft.startAt)
        .reduce((latest, value) => value.isAfter(latest) ? value : latest);
    try {
      final extraDates = generateBulkScheduleDates(
        startDate: DateTime(lastDate.year, lastDate.month, lastDate.day)
            .add(const Duration(days: 1)),
        startTime: _timeText,
        count: missing,
        mode: _mode,
        trainingDays: _trainingDays,
        daysOff: _daysOff,
      );
      final assignments = assignWorkoutsInOrder(
        count: _targetCount,
        sequence: _assignmentSequence,
      );
      setState(() {
        _drafts = [
          ...drafts,
          for (var index = 0; index < extraDates.length; index++)
            _BulkScheduleDraft(
              id: 'bulk_${DateTime.now().microsecondsSinceEpoch}_$index',
              startAt: extraDates[index],
              workout: assignments[drafts.length + index],
            ),
        ];
        _errorMessage = null;
      });
    } catch (error, stack) {
      setState(() =>
          _errorMessage = FirebaseErrorMapper.map(error, stackTrace: stack));
    }
  }

  Future<void> _save() async {
    if (_saving || _drafts == null || _hasUnresolvedDrafts) return;
    setState(() {
      _saving = true;
      _errorMessage = null;
    });
    try {
      await widget.state.addBulkSessions(_buildSessions());
      if (!mounted) return;
      final savedDates = _drafts!.map((draft) => draft.startAt).toList()
        ..sort();
      widget.onSaved?.call(savedDates.first);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_drafts!.length} sessions scheduled, '
            '${formatScheduleDateRange(savedDates.first, savedDates.last)}.',
          ),
        ),
      );
      Navigator.pop(context);
    } catch (error, stack) {
      if (!mounted) return;
      setState(() =>
          _errorMessage = FirebaseErrorMapper.map(error, stackTrace: stack));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final client = _selectedClient;
    final remaining = client == null ? 0 : _remainingUnscheduled(client);
    final dateLabel =
        MaterialLocalizations.of(context).formatMediumDate(_startDate);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_clients.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text('An active client is required.'),
      );
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Schedule all sessions',
                  style: AppTypography.headline),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _clientId,
                decoration: const InputDecoration(labelText: 'CLIENT'),
                items: _clients
                    .map((client) => DropdownMenuItem(
                          value: client.id,
                          child: Text(client.name),
                        ))
                    .toList(),
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value == null) return;
                        setState(() {
                          _clientId = value;
                          _setDefaultCount();
                          _drafts = null;
                          _errorMessage = null;
                        });
                      },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedPlanKey,
                decoration: const InputDecoration(
                  labelText: 'WORKOUT PLAN (OPTIONAL)',
                ),
                items: [
                  const DropdownMenuItem(
                    value: 'none',
                    child: Text('No workout attached'),
                  ),
                  for (final program in _availablePrograms)
                    DropdownMenuItem(
                      value: 'program:${program.id}',
                      child: Text(program.title),
                    ),
                  for (final rotation in atlasWorkoutRotationPresets)
                    DropdownMenuItem(
                      value: 'rotation:${rotation.id}',
                      child: Text(rotation.title),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value == null) return;
                        setState(() {
                          _selectedPlanKey = value;
                          _drafts = null;
                          _errorMessage = null;
                        });
                      },
              ),
              const SizedBox(height: 4),
              Text(
                'A selected program or rotation is copied into each session. Each session keeps its own workout snapshot.',
                style: AppTypography.footnote.copyWith(
                  color: isDark
                      ? AppColors.darkSecondaryText
                      : AppColors.lightSecondaryText,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving
                          ? null
                          : () async {
                              final today = DateTime.now();
                              final date = await showDatePicker(
                                context: context,
                                initialDate: _startDate,
                                firstDate: DateTime(
                                    today.year, today.month, today.day),
                                lastDate: DateTime(2100),
                              );
                              if (date != null && mounted) {
                                setState(() {
                                  _startDate = date;
                                  _drafts = null;
                                });
                              }
                            },
                      child: Text(dateLabel),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving
                          ? null
                          : () async {
                              final time = await showTimePicker(
                                context: context,
                                initialTime: _startTime,
                              );
                              if (time != null && mounted) {
                                setState(() {
                                  _startTime = time;
                                  _drafts = null;
                                });
                              }
                            },
                      child: Text(_startTime.format(context)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _countController,
                enabled: !_saving,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'NUMBER OF SESSIONS',
                  helperText: '$remaining unscheduled sessions available',
                  errorText: int.tryParse(_countController.text) != null &&
                          int.parse(_countController.text) > remaining
                      ? 'Cannot exceed $remaining'
                      : null,
                ),
                onChanged: (_) => _invalidatePreview(),
              ),
              const SizedBox(height: 12),
              SegmentedButton<BulkScheduleMode>(
                segments: const [
                  ButtonSegment(
                    value: BulkScheduleMode.restDays,
                    label: Text('Rest days'),
                  ),
                  ButtonSegment(
                    value: BulkScheduleMode.weeklyPattern,
                    label: Text('Weekly pattern'),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: _saving
                    ? null
                    : (values) {
                        setState(() {
                          _mode = values.first;
                          _drafts = null;
                        });
                      },
              ),
              const SizedBox(height: 8),
              if (_mode == BulkScheduleMode.weeklyPattern)
                Wrap(
                  spacing: 4,
                  children: [
                    for (var day = DateTime.monday;
                        day <= DateTime.sunday;
                        day++)
                      FilterChip(
                        label: Text(_weekdayLabel(day)),
                        selected: _trainingDays.contains(day),
                        onSelected: _saving
                            ? null
                            : (selected) {
                                setState(() {
                                  if (selected) {
                                    _trainingDays.add(day);
                                  } else {
                                    _trainingDays.remove(day);
                                  }
                                  _drafts = null;
                                });
                              },
                      ),
                  ],
                )
              else
                Wrap(
                  spacing: 4,
                  children: [
                    for (var day = DateTime.monday;
                        day <= DateTime.sunday;
                        day++)
                      FilterChip(
                        label: Text('${_weekdayLabel(day)} off'),
                        selected: _daysOff.contains(day),
                        onSelected: _saving
                            ? null
                            : (selected) {
                                setState(() {
                                  if (selected) {
                                    _daysOff.add(day);
                                  } else {
                                    _daysOff.remove(day);
                                  }
                                  _drafts = null;
                                });
                              },
                      ),
                  ],
                ),
              const SizedBox(height: 12),
              ApplePillButton(
                label: 'Preview sessions',
                width: double.infinity,
                onPressed: _saving ? null : _generatePreview,
              ),
              if (_drafts != null) ...[
                const SizedBox(height: 16),
                Text('PREVIEW · ${_drafts!.length} SESSIONS',
                    style: AppTypography.caption.copyWith(
                      color: isDark
                          ? AppColors.darkSecondaryText
                          : AppColors.lightSecondaryText,
                    )),
                const SizedBox(height: 8),
                for (var index = 0; index < _drafts!.length; index++)
                  _buildDraftRow(index),
                if (_drafts!.length < _targetCount)
                  TextButton.icon(
                    onPressed: _saving ? null : _extendPreview,
                    icon: const Icon(Icons.add),
                    label: Text(
                      'Extend to $_targetCount sessions',
                    ),
                  ),
                if (_hasUnresolvedDrafts)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Resolve past times and conflicts by changing or skipping those sessions.',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                const SizedBox(height: 12),
                ApplePillButton(
                  label: _saving ? 'Saving…' : 'Save all sessions',
                  width: double.infinity,
                  onPressed: _saving || _hasUnresolvedDrafts ? null : _save,
                ),
              ],
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDraftRow(int index) {
    final draft = _drafts![index];
    final isPast = _isPast(draft);
    final hasConflict = _hasConflict(index);
    final selectedWorkoutId = draft.workout?.id ?? 'none';
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        MaterialLocalizations.of(context)
                            .formatMediumDate(draft.startAt),
                      ),
                      Text(
                        MaterialLocalizations.of(context).formatTimeOfDay(
                          TimeOfDay.fromDateTime(draft.startAt),
                        ),
                      ),
                      if (isPast || hasConflict)
                        Text(
                          isPast
                              ? 'Past time'
                              : 'Conflicts with another session',
                          style:
                              const TextStyle(color: Colors.red, fontSize: 12),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Change date',
                  onPressed: _saving ? null : () => _editDate(index),
                  icon: const Icon(Icons.calendar_today_outlined),
                ),
                IconButton(
                  tooltip: 'Change time',
                  onPressed: _saving ? null : () => _editTime(index),
                  icon: const Icon(Icons.access_time),
                ),
                IconButton(
                  tooltip: 'Skip session',
                  onPressed: _saving
                      ? null
                      : () => setState(() {
                            final updatedDrafts = [..._drafts!]
                              ..removeAt(index);
                            _drafts = _sortAndReassignWorkouts(updatedDrafts);
                          }),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            ),
            DropdownButtonFormField<String>(
              initialValue: selectedWorkoutId,
              decoration: const InputDecoration(
                labelText: 'Workout for this session',
                isDense: true,
              ),
              items: [
                const DropdownMenuItem(
                  value: 'none',
                  child: Text('No workout attached'),
                ),
                for (final program in _availablePrograms)
                  DropdownMenuItem(
                    value: program.id,
                    child: Text(program.title),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (programId) {
                      if (programId == null) return;
                      final program = programId == 'none'
                          ? null
                          : _availablePrograms
                              .where((item) => item.id == programId)
                              .firstOrNull;
                      setState(() {
                        _drafts![index] = draft.copyWith(
                          workout: program,
                          clearWorkout: program == null,
                          hasWorkoutOverride: true,
                        );
                      });
                    },
            ),
          ],
        ),
      ),
    );
  }

  String _weekdayLabel(int weekday) =>
      const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekday - 1];
}

class _BulkScheduleDraft {
  const _BulkScheduleDraft({
    required this.id,
    required this.startAt,
    this.workout,
    this.hasWorkoutOverride = false,
  });

  final String id;
  final DateTime startAt;
  final WorkoutTemplate? workout;
  final bool hasWorkoutOverride;

  _BulkScheduleDraft copyWith({
    DateTime? startAt,
    WorkoutTemplate? workout,
    bool clearWorkout = false,
    bool? hasWorkoutOverride,
  }) =>
      _BulkScheduleDraft(
        id: id,
        startAt: startAt ?? this.startAt,
        workout: clearWorkout ? null : workout ?? this.workout,
        hasWorkoutOverride: hasWorkoutOverride ?? this.hasWorkoutOverride,
      );
}
