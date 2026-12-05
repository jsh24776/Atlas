import 'dart:math';
import 'package:flutter/material.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import 'live_workout_screen.dart';

class CongratulationsScreen extends StatelessWidget {
  final CoachingSession session;
  final Client client;
  final AtlasState state;
  final int durationMinutes;

  const CongratulationsScreen({
    super.key,
    required this.session,
    required this.client,
    required this.state,
    required this.durationMinutes,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final nextSession = state.sessions.firstWhere(
      (s) =>
          s.status == SessionStatus.pending &&
          s.workoutType != WorkoutType.rest,
      orElse: () => CoachingSession(
          id: '',
          clientId: '',
          clientName: '',
          workoutType: WorkoutType.rest,
          date: DateTime.now(),
          startTime: '',
          durationMinutes: 0),
    );

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _MonochromeConfettiPainter(isDark: isDark),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.screenMargin),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(height: 20.0),
                  Column(
                    children: [
                      const Icon(Icons.check_circle_rounded,
                          color: AppColors.successGreen, size: 72.0),
                      const SizedBox(height: 16.0),
                      Text('Great work, ${client.name}!',
                          style: AppTypography.title.copyWith(fontSize: 26.0)),
                      const SizedBox(height: 4.0),
                      Text(session.workoutType.name.toUpperCase(),
                          style: AppTypography.subhead
                              .copyWith(color: AppColors.lightSecondaryText)),
                      const SizedBox(height: 28.0),
                      Container(
                        padding: const EdgeInsets.all(20.0),
                        decoration: ShapeDecoration(
                          color:
                              isDark ? AppColors.darkCard : AppColors.lightCard,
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
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Column(
                              children: [
                                const Text('DURATION', style: AppTypography.caption),
                                Text('$durationMinutes min',
                                    style: AppTypography.tabularDataMedium),
                              ],
                            ),
                            Column(
                              children: [
                                const Text('SETS', style: AppTypography.caption),
                                Text('${client.assignedExercises.length * 3}',
                                    style: AppTypography.tabularDataMedium),
                              ],
                            ),
                            const Column(
                              children: [
                                Text('VOLUME', style: AppTypography.caption),
                                Text('14.2k kg',
                                    style: AppTypography.tabularDataMedium),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      if (nextSession.id.isNotEmpty) ...[
                        ApplePillButton(
                          label: 'Next Client (${nextSession.clientName})',
                          width: double.infinity,
                          height: 50.0,
                          onPressed: () {
                            final nextClient = state.clients
                                .where((c) => c.id == nextSession.clientId)
                                .firstOrNull;
                            if (nextClient == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('The next client is no longer available.'),
                                ),
                              );
                              return;
                            }
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => LiveWorkoutScreen(
                                  session: nextSession,
                                  client: nextClient,
                                  state: state,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 10.0),
                      ],
                      ApplePillButton(
                        label: 'Back to Today',
                        variant: AppleButtonVariant.secondary,
                        width: double.infinity,
                        height: 50.0,
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonochromeConfettiPainter extends CustomPainter {
  final bool isDark;
  _MonochromeConfettiPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(42);
    for (int i = 0; i < 40; i++) {
      final paint = Paint()
        ..color = (isDark ? Colors.white : Colors.black)
            .withValues(alpha: random.nextDouble() * 0.4 + 0.2);

      final rect = Rect.fromLTWH(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height * 0.7,
        random.nextDouble() * 8 + 4,
        random.nextDouble() * 8 + 4,
      );
      canvas.drawRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
