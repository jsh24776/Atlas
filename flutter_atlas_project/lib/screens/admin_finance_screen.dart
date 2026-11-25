import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/inset_grouped_list.dart';
import '../widgets/apple_segmented_control.dart';

class AdminFinanceScreen extends StatefulWidget {
  final AtlasState state;

  const AdminFinanceScreen({super.key, required this.state});

  @override
  State<AdminFinanceScreen> createState() => _AdminFinanceScreenState();
}

class _AdminFinanceScreenState extends State<AdminFinanceScreen> {
  int _tabIndex = 0; // 0: Commissions, 1: Payments Ledger

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Financial Summary Cards
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.hairline(isDark)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildBalanceColumn(
                        'Collected Revenue',
                        '₱${widget.state.totalRecordedRevenue.toStringAsFixed(0)}',
                        isDark ? Colors.white : Colors.black,
                        isDark),
                    _buildBalanceColumn(
                        'Total Commissions',
                        '₱${widget.state.totalCoachCommissions.toStringAsFixed(0)}',
                        isDark ? Colors.white : Colors.black,
                        isDark),
                    _buildBalanceColumn(
                        'Net Gym Share',
                        '₱${widget.state.gymRevenueShare.toStringAsFixed(0)}',
                        isDark ? Colors.white : Colors.black,
                        isDark),
                  ],
                ),
                if (widget.state.pendingPayments > 0) ...[
                  const SizedBox(height: 12),
                  Divider(height: 1, color: AppTheme.hairline(isDark)),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              size: 16, color: AppTheme.secondaryText(isDark)),
                          const SizedBox(width: 6),
                          Text(
                            'Outstanding Pending Invoices:',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.secondaryText(isDark)),
                          ),
                        ],
                      ),
                      Text(
                        '₱${widget.state.pendingPayments.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.secondaryText(isDark),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Sub-Tab Switcher
          AppleSegmentedControl(
            labels: [
              'Coach Commissions (${widget.state.commissions.length})',
              'Payment Ledger (${widget.state.payments.length})',
            ],
            selectedIndex: _tabIndex,
            onChanged: (idx) => setState(() => _tabIndex = idx),
          ),

          const SizedBox(height: 16),

          if (_tabIndex == 0) ...[
            // Commission Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'COMMISSION APPROVAL QUEUE',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                ),
                if (widget.state.pendingCommissions > 0)
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      widget.state.approveAllPendingCommissions();
                      setState(() {});
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content:
                                Text('All pending coach payouts approved')),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white : Colors.black,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Approve All',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            if (widget.state.commissions.isEmpty)
              InsetGroupedCard(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'No commission records found.',
                    style: TextStyle(color: AppTheme.secondaryText(isDark)),
                  ),
                ),
              )
            else
              ...widget.state.commissions.map((comm) {
                final isPending = comm.status == CommissionStatus.pending;
                final isApproved = comm.status == CommissionStatus.approved;
                final isPaid = comm.status == CommissionStatus.paid;

                final statusColor = isPaid
                    ? (isDark ? Colors.white : Colors.black)
                    : AppTheme.secondaryText(isDark);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InsetGroupedCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  comm.coachName,
                                  style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Client: ${comm.clientName}',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.secondaryText(isDark)),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '₱${comm.commissionAmount.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                                Text(
                                  'Session: ₱${comm.sessionRevenue.toStringAsFixed(0)}',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.secondaryText(isDark)),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Divider(height: 1, color: AppTheme.hairline(isDark)),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.darkGroupedBackground
                                    : AppColors.lightGroupedBackground,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                comm.status.name.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: statusColor,
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                if (isPending)
                                  OutlinedButton(
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      widget.state.updateCommissionStatus(
                                          comm.id, CommissionStatus.approved);
                                      setState(() {});
                                    },
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: const Text('Approve',
                                        style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700)),
                                  ),
                                if (isApproved)
                                  ElevatedButton(
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      widget.state.updateCommissionStatus(
                                          comm.id, CommissionStatus.paid);
                                      setState(() {});
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          isDark ? Colors.white : Colors.black,
                                      foregroundColor:
                                          isDark ? Colors.black : Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: const Text('Mark Paid',
                                        style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800)),
                                  ),
                                if (isPaid)
                                  Text(
                                    'Paid Out',
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.secondaryText(isDark)),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ] else ...[
            // Payment Ledger Section
            Text(
              'PAYMENT TRANSACTION LEDGER',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
            ),
            const SizedBox(height: 10),

            ...widget.state.payments.map((p) {
              final isPaid = p.status == PaymentStatus.paid;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InsetGroupedCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkGroupedBackground
                              : AppColors.lightGroupedBackground,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Icon(
                            isPaid
                                ? Icons.credit_score_rounded
                                : Icons.pending_actions_rounded,
                            color: isPaid
                                ? (isDark ? Colors.white : Colors.black)
                                : AppTheme.secondaryText(isDark),
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.clientName,
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${p.packageTitle} · ${p.paymentMethod}',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.secondaryText(isDark)),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '₱${p.amount.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            p.status.name.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: isPaid
                                  ? (isDark ? Colors.white : Colors.black)
                                  : AppTheme.secondaryText(isDark),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildBalanceColumn(
      String label, String value, Color valueColor, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: AppTheme.secondaryText(isDark)),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: valueColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
