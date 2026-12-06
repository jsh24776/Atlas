import 'package:flutter/material.dart';

import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../utils/bulk_schedule.dart';
import '../utils/firebase_error_mapper.dart';
import '../utils/schedule_ux.dart';
import 'apple_button.dart';

class ShiftSessionsEditor extends StatefulWidget {
  const ShiftSessionsEditor({super.key, required this.state, this.onSaved});

  final AtlasState state;
  final ValueChanged<DateTime>? onSaved;

  @override
  State<ShiftSessionsEditor> createState() => _ShiftSessionsEditorState();
}

class _ShiftSessionsEditorState extends State<ShiftSessionsEditor> {
  late String _clientId;
  late DateTime _startDate;
  late TimeOfDay _startTime;
  BulkScheduleMode _mode = BulkScheduleMode.restDays;
  final Set<int> _trainingDays = {
    DateTime.monday,
    DateTime.wednesday,
    DateTime.friday,
  };
  final Set<int> _daysOff = {DateTime.saturday, DateTime.sunday};
  List<_ShiftDraft>? _drafts;
  String? _errorMessage;
  bool _saving = false;

  List<Client> get _clients => widget.state.clients
      .where((client) =>
          client.isActive && client.coachId == widget.state.currentCoachId)
      .toList();

  Client? get _selectedClient =>
      _clients.where((client) => client.id == _clientId).firstOrNull;

  List<CoachingSession> get _remainingSessions {
    final client = _selectedClient;
    if (client == null) return const [];
    final remaining = widget.state.sessions
        .where((session) =>
            session.clientId == client.id &&
            session.coachId == client.coachId &&
            (session.status == SessionStatus.pending ||
                session.status == SessionStatus.inProgress))
        .toList();
    remaining.sort((first, second) {
      final byDate = sessionStartAt(first.date, first.startTime)
          .compareTo(sessionStartAt(second.date, second.startTime));
      return byDate != 0 ? byDate : first.id.compareTo(second.id);
    });
    return remaining;
  }

  @override
  void initState() {
    super.initState();
    final nextHour = DateTime.now().add(const Duration(hours: 1));
    _startDate = DateTime(nextHour.year, nextHour.month, nextHour.day);
    _startTime = TimeOfDay.fromDateTime(nextHour);
    _clientId = _clients.first.id;
  }

  String get _timeText =>
      '${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}';

  void _generatePreview() {
    final sessions = _remainingSessions;
    if (sessions.isEmpty) {
      setState(
          () => _errorMessage = 'There are no remaining sessions to shift.');
      return;
    }
    if (sessions.length > 500) {
      setState(() => _errorMessage =
          'Firestore can shift at most 500 sessions in one batch.');
      return;
    }
    try {
      final dates = generateBulkScheduleDates(
        startDate: _startDate,
        startTime: _timeText,
        count: sessions.length,
        mode: _mode,
        trainingDays: _trainingDays,
        daysOff: _daysOff,
      );
      setState(() {
        _drafts = [
          for (var index = 0; index < sessions.length; index++)
            _ShiftDraft(
              sessionId: sessions[index].id,
              startAt: dates[index],
            ),
        ];
        _errorMessage = null;
      });
    } catch (error, stack) {
      setState(() =>
          _errorMessage = FirebaseErrorMapper.map(error, stackTrace: stack));
    }
  }

  bool _isPast(_ShiftDraft draft) => draft.startAt.isBefore(DateTime.now());

  bool _hasConflict(int index) {
    final draft = _drafts![index];
    final session = _remainingSessions
        .where((item) => item.id == draft.sessionId)
        .firstOrNull;
    if (session == null) return true;

    final movedIds = _drafts!.map((item) => item.sessionId).toSet();
    final existingConflict = widget.state.sessions.any((other) {
      if (movedIds.contains(other.id) ||
          other.coachId != session.coachId ||
          other.status == SessionStatus.completed ||
          other.status == SessionStatus.cancelled) {
        return false;
      }
      final otherStartAt = sessionStartAt(other.date, other.startTime);
      return scheduleTimesOverlap(
        startAt: draft.startAt,
        durationMinutes: session.durationMinutes,
        otherStartAt: otherStartAt,
        otherEndAt: otherStartAt.add(Duration(minutes: other.durationMinutes)),
      );
    });
    if (existingConflict) return true;

    return _drafts!.asMap().entries.any((entry) {
      if (entry.key == index) return false;
      final otherSession = _remainingSessions
          .where((item) => item.id == entry.value.sessionId)
          .firstOrNull;
      if (otherSession == null) return true;
      return scheduleTimesOverlap(
        startAt: draft.startAt,
        durationMinutes: session.durationMinutes,
        otherStartAt: entry.value.startAt,
        otherEndAt: entry.value.startAt
            .add(Duration(minutes: otherSession.durationMinutes)),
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
      _drafts![index] = draft.copyWith(
        startAt: DateTime(
          date.year,
          date.month,
          date.day,
          draft.startAt.hour,
          draft.startAt.minute,
        ),
      );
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
      _drafts![index] = draft.copyWith(
        startAt: DateTime(
          draft.startAt.year,
          draft.startAt.month,
          draft.startAt.day,
          time.hour,
          time.minute,
        ),
      );
    });
  }

  Future<void> _save() async {
    if (_saving || _drafts == null || _hasUnresolvedDrafts) return;
    setState(() {
      _saving = true;
      _errorMessage = null;
    });
    try {
      await widget.state.shiftRemainingSessions(
        clientId: _clientId,
        startAtBySessionId: {
          for (final draft in _drafts!) draft.sessionId: draft.startAt,
        },
      );
      if (!mounted) return;
      final shiftedDates = _drafts!.map((draft) => draft.startAt).toList()
        ..sort();
      widget.onSaved?.call(shiftedDates.first);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_drafts!.length} sessions shifted, '
            '${formatScheduleDateRange(shiftedDates.first, shiftedDates.last)}.',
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
    final sessions = _remainingSessions;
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
              const Text('Shift remaining sessions',
                  style: AppTypography.headline),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _clientId,
                decoration: const InputDecoration(labelText: 'CLIENT'),
                items: _clients
                    .map((item) => DropdownMenuItem(
                          value: item.id,
                          child: Text(item.name),
                        ))
                    .toList(),
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value == null) return;
                        setState(() {
                          _clientId = value;
                          _drafts = null;
                          _errorMessage = null;
                        });
                      },
              ),
              if (client != null && sessions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'This client has no pending or in-progress sessions to shift.',
                  ),
                ),
              if (sessions.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  '${sessions.length} remaining sessions will be moved. Completed and cancelled sessions are excluded.',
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
                        child: Text(MaterialLocalizations.of(context)
                            .formatMediumDate(_startDate)),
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
                      : (values) => setState(() {
                            _mode = values.first;
                            _drafts = null;
                          }),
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
                              : (selected) => setState(() {
                                    if (selected) {
                                      _trainingDays.add(day);
                                    } else {
                                      _trainingDays.remove(day);
                                    }
                                    _drafts = null;
                                  }),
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
                              : (selected) => setState(() {
                                    if (selected) {
                                      _daysOff.add(day);
                                    } else {
                                      _daysOff.remove(day);
                                    }
                                    _drafts = null;
                                  }),
                        ),
                    ],
                  ),
                const SizedBox(height: 4),
                const Text(
                  'Each session keeps its existing workout snapshot. Shifting never reassigns workouts or changes credits and commissions.',
                  style: AppTypography.footnote,
                ),
                const SizedBox(height: 12),
                ApplePillButton(
                  label: 'Preview shift',
                  width: double.infinity,
                  onPressed: _saving ? null : _generatePreview,
                ),
                if (_drafts != null) ...[
                  const SizedBox(height: 16),
                  Text('PREVIEW · ${_drafts!.length} SESSIONS',
                      style: AppTypography.caption),
                  const SizedBox(height: 8),
                  for (var index = 0; index < _drafts!.length; index++)
                    _buildDraftRow(index),
                  if (_hasUnresolvedDrafts)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Change the date or time for past or conflicting sessions before saving.',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  const SizedBox(height: 12),
                  ApplePillButton(
                    label: _saving ? 'Saving…' : 'Shift all sessions',
                    width: double.infinity,
                    onPressed: _saving || _hasUnresolvedDrafts ? null : _save,
                  ),
                ],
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
    final session = _remainingSessions
        .where((item) => item.id == draft.sessionId)
        .firstOrNull;
    final conflict = _hasConflict(index);
    final workoutLabel = session == null
        ? 'Session no longer available'
        : session.workoutProgramTitle ??
            ((session.workoutExercises?.isNotEmpty ?? false)
                ? 'Workout snapshot'
                : 'No workout attached');
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(MaterialLocalizations.of(context)
                      .formatMediumDate(draft.startAt)),
                  Text(MaterialLocalizations.of(context).formatTimeOfDay(
                    TimeOfDay.fromDateTime(draft.startAt),
                  )),
                  Text(workoutLabel),
                  if (session?.status == SessionStatus.inProgress)
                    const Text('In progress'),
                  if (_isPast(draft) || conflict)
                    Text(
                      _isPast(draft)
                          ? 'Past time'
                          : 'Conflicts with another session',
                      style: const TextStyle(color: Colors.red, fontSize: 12),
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
          ],
        ),
      ),
    );
  }

  String _weekdayLabel(int weekday) =>
      const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekday - 1];
}

class _ShiftDraft {
  const _ShiftDraft({required this.sessionId, required this.startAt});

  final String sessionId;
  final DateTime startAt;

  _ShiftDraft copyWith({DateTime? startAt}) =>
      _ShiftDraft(sessionId: sessionId, startAt: startAt ?? this.startAt);
}
