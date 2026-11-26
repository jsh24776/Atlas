import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import 'congratulations_screen.dart';

class LiveWorkoutScreen extends StatefulWidget {
  final CoachingSession session;
  final Client client;
  final AtlasState state;

  const LiveWorkoutScreen({
    super.key,
    required this.session,
    required this.client,
    required this.state,
  });

  @override
  State<LiveWorkoutScreen> createState() => _LiveWorkoutScreenState();
}

class _LiveWorkoutScreenState extends State<LiveWorkoutScreen> {
  int _currentExerciseIndex = 0;
  late final List<Exercise> _exercises;
  late double _currentWeightKg;
  int _currentReps = 10;

  int _elapsedSeconds = 0;
  Timer? _sessionTimer;

  bool _isRestActive = false;
  int _restSecondsRemaining = 120;
  int _restTotalSeconds = 120;
  Timer? _restTimer;

  @override
  void initState() {
    super.initState();
    widget.session.status = SessionStatus.inProgress;
    _exercises = widget.session.workoutExercises
            ?.map((exercise) => exercise.copyWith(completedSets: 0))
            .toList() ??
        widget.client.assignedExercises;
    _currentWeightKg =
        _exercises.isNotEmpty ? _exercises.first.targetWeightKg : 80.0;

    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds++);
    });
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    _restTimer?.cancel();
    super.dispose();
  }

  void _startRestCountdown(int durationSec) {
    _restTimer?.cancel();
    setState(() {
      _isRestActive = true;
      _restSecondsRemaining = durationSec;
      _restTotalSeconds = durationSec;
    });

    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_restSecondsRemaining <= 1) {
        timer.cancel();
        HapticFeedback.heavyImpact();
        if (mounted) {
          setState(() {
            _isRestActive = false;
          });
        }
      } else {
        if (mounted) {
          setState(() => _restSecondsRemaining--);
        }
      }
    });
  }

  Future<void> _completeSet() async {
    final exercises = _exercises;
    if (exercises.isEmpty) return;

    final currentEx = exercises[_currentExerciseIndex];
    currentEx.completedSets++;
    HapticFeedback.mediumImpact();

    final isExFinished = currentEx.completedSets >= currentEx.targetSets;
    final isLastEx = _currentExerciseIndex == exercises.length - 1;

    if (isExFinished && isLastEx) {
      await _finishWorkout();
      return;
    }

    if (isExFinished) {
      _currentExerciseIndex++;
      _currentWeightKg = exercises[_currentExerciseIndex].targetWeightKg;
    }

    _startRestCountdown(currentEx.restSeconds);
  }

  Future<void> _finishWorkout() async {
    _sessionTimer?.cancel();
    _restTimer?.cancel();
    try {
      await widget.state.completeSessionAndDeduct(widget.session.id);
    } catch (error) {
      debugPrint('Could not save the completed session: $error');
    }
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => CongratulationsScreen(
          session: widget.session,
          client: widget.client,
          state: widget.state,
          durationMinutes: (_elapsedSeconds / 60).ceil(),
        ),
      ),
    );
  }

  String _formatTimer(int totalSec) {
    final mins = (totalSec ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSec % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final exercises = _exercises;

    if (_isRestActive) {
      final double progress = _restSecondsRemaining / _restTotalSeconds;

      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('REST INTERVAL',
                        style: AppTypography.caption
                            .copyWith(color: Colors.white70)),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => setState(() => _isRestActive = false),
                    ),
                  ],
                ),
                Column(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 220.0,
                          height: 220.0,
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 8.0,
                            backgroundColor: const Color(0xFF2C2C2E),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                Colors.white),
                          ),
                        ),
                        Text(
                          _formatTimer(_restSecondsRemaining),
                          style: AppTypography.tabularDataLarge
                              .copyWith(color: Colors.white, fontSize: 52.0),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24.0),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ApplePillButton(
                          label: '-30s',
                          variant: AppleButtonVariant.secondary,
                          onPressed: () => setState(() =>
                              _restSecondsRemaining =
                                  (_restSecondsRemaining - 30).clamp(5, 300)),
                        ),
                        const SizedBox(width: 12.0),
                        ApplePillButton(
                          label: '+30s',
                          variant: AppleButtonVariant.secondary,
                          onPressed: () =>
                              setState(() => _restSecondsRemaining += 30),
                        ),
                      ],
                    ),
                  ],
                ),
                ApplePillButton(
                  label: 'Skip Rest & Return',
                  width: double.infinity,
                  onPressed: () => setState(() => _isRestActive = false),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final currentEx = exercises.isNotEmpty
        ? exercises[_currentExerciseIndex]
        : Exercise(id: '', name: 'Free Exercise', muscleGroup: 'Full Body');

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('${widget.client.name} · ${_formatTimer(_elapsedSeconds)}',
            style: AppTypography.headline),
        actions: [
          TextButton(
            onPressed: _finishWorkout,
            child: const Text('End', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenMargin),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                children: [
                  LinearProgressIndicator(
                    value: (_currentExerciseIndex + 1) / exercises.length,
                    minHeight: 4.0,
                    backgroundColor: isDark
                        ? const Color(0xFF2C2C2E)
                        : const Color(0xFFE5E5EA),
                    valueColor: AlwaysStoppedAnimation<Color>(
                        isDark ? Colors.white : Colors.black),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                      'Exercise ${_currentExerciseIndex + 1} of ${exercises.length} · ${currentEx.muscleGroup}',
                      style: AppTypography.footnote),
                ],
              ),
              Column(
                children: [
                  Text(
                    currentEx.name,
                    textAlign: TextAlign.center,
                    style: AppTypography.title.copyWith(fontSize: 28.0),
                  ),
                  const SizedBox(height: 16.0),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(currentEx.targetSets, (i) {
                      final isDone = i < currentEx.completedSets;
                      final isCurrent = i == currentEx.completedSets;

                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 6.0),
                        width: 36.0,
                        height: 36.0,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDone
                              ? AppColors.successGreen
                              : (isCurrent
                                  ? (isDark ? Colors.white : Colors.black)
                                  : const Color(0xFF2C2C2E)),
                        ),
                        child: Center(
                          child: isDone
                              ? const Icon(Icons.check,
                                  size: 18.0, color: Colors.black)
                              : Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isCurrent
                                        ? (isDark ? Colors.black : Colors.white)
                                        : Colors.white70,
                                  ),
                                ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24.0),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 8.0),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkGroupedBackground
                              : AppColors.lightGroupedBackground,
                          borderRadius: BorderRadius.circular(16.0),
                        ),
                        child: Column(
                          children: [
                            const Text('WEIGHT', style: AppTypography.caption),
                            Text('${_currentWeightKg.toStringAsFixed(1)} kg',
                                style: AppTypography.tabularDataMedium),
                            Row(
                              children: [
                                IconButton(
                                    icon: const Icon(Icons.remove),
                                    onPressed: () => setState(
                                        () => _currentWeightKg -= 2.5)),
                                IconButton(
                                    icon: const Icon(Icons.add),
                                    onPressed: () => setState(
                                        () => _currentWeightKg += 2.5)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16.0),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 8.0),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkGroupedBackground
                              : AppColors.lightGroupedBackground,
                          borderRadius: BorderRadius.circular(16.0),
                        ),
                        child: Column(
                          children: [
                            const Text('REPS', style: AppTypography.caption),
                            Text('$_currentReps',
                                style: AppTypography.tabularDataMedium),
                            Row(
                              children: [
                                IconButton(
                                    icon: const Icon(Icons.remove),
                                    onPressed: () =>
                                        setState(() => _currentReps--)),
                                IconButton(
                                    icon: const Icon(Icons.add),
                                    onPressed: () =>
                                        setState(() => _currentReps++)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              ApplePillButton(
                label: 'Complete Set',
                width: double.infinity,
                height: 52.0,
                onPressed: _completeSet,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
