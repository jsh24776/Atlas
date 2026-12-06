import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../data/gym_performance_csv.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../utils/peso_formatter.dart';
import '../widgets/apple_button.dart';
import '../widgets/inset_grouped_list.dart';

class AdminReportsScreen extends StatefulWidget {
  final AtlasState state;

  const AdminReportsScreen({super.key, required this.state});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  bool _isExporting = false;

  Future<void> _exportReport() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    File? file;
    try {
      file = await GymPerformanceCsvExporter().export(widget.state);
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          fileNameOverrides: [file.uri.pathSegments.last],
          subject: 'ATLAS Gym Performance Summary',
        ),
      );
      if (!mounted) return;
      final message = switch (result.status) {
        ShareResultStatus.unavailable =>
          'CSV saved to ${file.path}. System sharing is unavailable.',
        ShareResultStatus.dismissed =>
          'CSV saved to ${file.path}. The share sheet was closed.',
        ShareResultStatus.success => 'CSV saved to ${file.path}.',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } on FileSystemException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export CSV: ${error.message}')),
      );
    } on PlatformException catch (error) {
      if (!mounted) return;
      final message = file == null
          ? 'Could not open the CSV share sheet: ${error.message ?? error.code}'
          : 'CSV saved to ${file.path}, but the share sheet failed: ${error.message ?? error.code}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } on MissingPluginException catch (error) {
      if (!mounted) return;
      final message = file == null
          ? 'Could not open the CSV share sheet: ${error.message}'
          : 'CSV saved to ${file.path}, but sharing is unavailable: ${error.message}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share the CSV: ${error.message}')),
      );
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export CSV: ${error.message}')),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final marginPercentage = state.totalRecordedRevenue > 0
        ? (state.gymRevenueShare / state.totalRecordedRevenue) * 100.0
        : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section Title
          Text(
            'GYM ANALYTICS & PERFORMANCE',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
          ),
          const SizedBox(height: 12),

          // High Level Margin Card
          InsetGroupedCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'GYM NET PROFIT MARGIN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: AppTheme.secondaryText(isDark),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkGroupedBackground
                            : AppColors.lightGroupedBackground,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${marginPercentage.toStringAsFixed(1)}% MARGIN',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: marginPercentage / 100.0,
                    minHeight: 10,
                    backgroundColor: isDark
                        ? const Color(0xFF2C2C2E)
                        : const Color(0xFFE5E5EA),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isDark ? Colors.white : Colors.black,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Gross Collected: ${PesoFormatter.format(state.totalRecordedRevenue)}',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.secondaryText(isDark)),
                    ),
                    Text(
                      'Coaches Paid: ${PesoFormatter.format(state.paidCommissions)}',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.secondaryText(isDark)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Text(
            'COACH COMMISSIONS BY STATUS',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
          ),
          const SizedBox(height: 10),
          InsetGroupedCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _commissionStatusSummary(
                  'Pending',
                  state.pendingCommissions,
                  isDark,
                ),
                _commissionStatusSummary(
                  'Approved',
                  state.approvedCommissions,
                  isDark,
                ),
                _commissionStatusSummary(
                  'Paid',
                  state.paidCommissions,
                  isDark,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Coach Utilization Table
          Text(
            'COACH UTILIZATION & OUTPUT',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
          ),
          const SizedBox(height: 10),

          InsetGroupedCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: state.coaches.map((coach) {
                final clientCount = state.clients
                    .where((c) => c.isActive && c.coachId == coach.id)
                    .length;
                final sessionCount =
                    state.sessions.where((s) => s.coachId == coach.id).length;
                final coachEarnings = state.commissions
                    .where((c) => c.coachId == coach.id)
                    .fold(0.0, (sum, c) => sum + c.commissionAmount);

                return InsetGroupedListTile(
                  title: coach.name,
                  subtitle:
                      '$clientCount active clients · $sessionCount sessions conducted',
                  trailing: Text(
                    PesoFormatter.format(coachEarnings),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  showDivider: coach != state.coaches.last,
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 20),

          // Client Session Consumption Rate
          Text(
            'PACKAGE RETENTION & RENEWALS',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
          ),
          const SizedBox(height: 10),

          InsetGroupedCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Active Memberships',
                        style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.secondaryText(isDark))),
                    Text('${state.activeClientsCount} Clients',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total Unredeemed Sessions',
                        style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.secondaryText(isDark))),
                    Text('${state.totalRemainingClientSessions} Sessions',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Low Session Alerts (<=2)',
                        style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.secondaryText(isDark))),
                    Text(
                      '${state.lowSessionClientsCount} Members',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.secondaryText(isDark),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Export / Share Button
          AppleButton(
            label: _isExporting
                ? 'Preparing CSV…'
                : 'Export Gym Performance Summary',
            isOutlined: true,
            isFullWidth: true,
            onPressed: _isExporting
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    _exportReport();
                  },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _commissionStatusSummary(String label, double amount, bool isDark) =>
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: AppTheme.secondaryText(isDark),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              PesoFormatter.format(amount),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
}
