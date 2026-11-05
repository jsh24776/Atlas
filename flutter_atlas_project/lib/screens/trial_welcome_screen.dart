import 'dart:async';

import 'package:flutter/material.dart';

import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../widgets/onboarding_widgets.dart';

class TrialWelcomeScreen extends StatefulWidget {
  final AtlasState state;
  final String gymId;

  const TrialWelcomeScreen({
    super.key,
    required this.state,
    required this.gymId,
  });

  @override
  State<TrialWelcomeScreen> createState() => _TrialWelcomeScreenState();
}

class _TrialWelcomeScreenState extends State<TrialWelcomeScreen> {
  Timer? _timer;

  static const _includedFeatures = [
    'Complete Admin Dashboard',
    'Complete Coach Dashboard',
    'Coach and client management',
    'Workout programs and scheduling',
    'Session tracking and packages',
    'Payments, revenue, and commissions',
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final localDate = date.toLocal();
    return '${months[localDate.month - 1]} ${localDate.day}, ${localDate.year}';
  }

  String _remainingLabel(Duration remaining) {
    if (remaining == Duration.zero) return 'TRIAL ENDED';
    final days = remaining.inDays;
    if (days > 0) return '$days ${days == 1 ? 'DAY' : 'DAYS'} LEFT';
    final hours = remaining.inHours;
    if (hours > 0) return '$hours ${hours == 1 ? 'HOUR' : 'HOURS'} LEFT';
    final minutes = remaining.inMinutes;
    return '${minutes.clamp(1, 59)} MINUTES LEFT';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gym = widget.state.registeredGyms.firstWhere(
      (item) => item.gymId == widget.gymId,
    );
    final remaining = widget.state.trialRemainingFor(widget.gymId);
    final totalDuration =
        gym.trialEndDate.difference(gym.trialStartDate).inSeconds;
    final elapsed = DateTime.now().difference(gym.trialStartDate).inSeconds;
    final progress =
        totalDuration <= 0 ? 1.0 : (elapsed / totalDuration).clamp(0.0, 1.0);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
              children: [
                const Center(
                  child: AtlasLogo(size: 58),
                ),
                const SizedBox(height: 12),
                Text(
                  'ATLAS',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4,
                      ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Welcome to Atlas,',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  gym.gymName,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkCard
                        : AppColors.lightGroupedBackground,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark
                          ? AppColors.darkHairline
                          : AppColors.lightHairline,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'YOUR 7-DAY FREE TRIAL',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _remainingLabel(remaining),
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor:
                              isDark ? Colors.white12 : Colors.black12,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _dateRow(context, 'Trial started',
                          _formatDate(gym.trialStartDate)),
                      const SizedBox(height: 10),
                      _dateRow(context, 'Trial expires',
                          _formatDate(gym.trialEndDate)),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Everything included',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                for (final feature in _includedFeatures)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 18,
                          color: isDark
                              ? AppColors.darkSecondaryText
                              : AppColors.lightSecondaryText,
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(feature)),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),
                AppleButton(
                  key: const Key('start-using-atlas'),
                  label: 'Start Using Atlas',
                  isFullWidth: true,
                  onPressed: widget.state.dismissTrialWelcome,
                ),
                const SizedBox(height: 10),
                Text(
                  'No payment is required to start your trial.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.secondaryText(isDark),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dateRow(BuildContext context, String label, String date) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        Text(
          date,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}
