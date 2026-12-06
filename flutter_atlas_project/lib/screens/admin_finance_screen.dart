import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/atlas_models.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/inset_grouped_list.dart';
import '../widgets/apple_segmented_control.dart';
import '../utils/firebase_error_mapper.dart';
import '../utils/peso_formatter.dart';

class AdminFinanceScreen extends StatefulWidget {
  final AtlasState state;

  const AdminFinanceScreen({super.key, required this.state});

  @override
  State<AdminFinanceScreen> createState() => _AdminFinanceScreenState();
}

class _AdminFinanceScreenState extends State<AdminFinanceScreen> {
  int _tabIndex = 0; // 0: Commissions, 1: Payments Ledger
  bool _isApprovingAll = false;
  final Set<String> _updatingCommissionIds = {};

  Future<void> _approveAllPendingCommissions() async {
    if (_isApprovingAll) return;
    final pendingCount = widget.state.commissions
        .where((commission) => commission.status == CommissionStatus.pending)
        .length;
    if (pendingCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('There are no pending commissions.')),
      );
      return;
    }

    setState(() => _isApprovingAll = true);
    try {
      await widget.state.approveAllPendingCommissions();
    } catch (error, stack) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(FirebaseErrorMapper.map(error, stackTrace: stack)),
        ),
      );
      return;
    } finally {
      if (mounted) setState(() => _isApprovingAll = false);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Approved $pendingCount pending commissions.')),
    );
  }

  Future<void> _updateCommissionStatus(
    CommissionRecord commission,
    CommissionStatus status,
  ) async {
    if (!_updatingCommissionIds.add(commission.id)) return;
    HapticFeedback.selectionClick();
    setState(() {});
    try {
      await widget.state.updateCommissionStatus(commission.id, status);
    } catch (error, stack) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(FirebaseErrorMapper.map(error, stackTrace: stack)),
        ),
      );
      return;
    } finally {
      _updatingCommissionIds.remove(commission.id);
      if (mounted) setState(() {});
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          status == CommissionStatus.approved
              ? 'Commission approved.'
              : 'Commission marked as paid.',
        ),
      ),
    );
  }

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
                LayoutBuilder(
                  builder: (context, constraints) {
                    const spacing = 12.0;
                    final columnCount = constraints.maxWidth < 500 ? 2 : 3;
                    final columnWidth =
                        (constraints.maxWidth - spacing * (columnCount - 1)) /
                            columnCount;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        SizedBox(
                          width: columnWidth,
                          child: _buildBalanceColumn(
                            'Collected Revenue',
                            PesoFormatter.format(
                                widget.state.totalRecordedRevenue),
                            isDark ? Colors.white : Colors.black,
                            isDark,
                          ),
                        ),
                        SizedBox(
                          width: columnWidth,
                          child: _buildBalanceColumn(
                            'Total Commissions',
                            PesoFormatter.format(
                                widget.state.totalCoachCommissions),
                            isDark ? Colors.white : Colors.black,
                            isDark,
                          ),
                        ),
                        SizedBox(
                          width: columnWidth,
                          child: _buildBalanceColumn(
                            'Net Gym Share',
                            PesoFormatter.format(widget.state.gymRevenueShare),
                            isDark ? Colors.white : Colors.black,
                            isDark,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                if (widget.state.pendingPayments > 0) ...[
                  const SizedBox(height: 12),
                  Divider(height: 1, color: AppTheme.hairline(isDark)),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Icon(Icons.warning_amber_rounded,
                                size: 16,
                                color: AppTheme.secondaryText(isDark)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Outstanding Pending Invoices:',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.secondaryText(isDark),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            PesoFormatter.format(widget.state.pendingPayments),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.secondaryText(isDark),
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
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
                Expanded(
                  child: Text(
                    'COMMISSION APPROVAL QUEUE',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                  ),
                ),
                if (widget.state.pendingCommissions > 0)
                  GestureDetector(
                    onTap: _isApprovingAll
                        ? null
                        : () async {
                            HapticFeedback.mediumImpact();
                            await _approveAllPendingCommissions();
                          },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white : Colors.black,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _isApprovingAll ? 'Approving…' : 'Approve All',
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
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    comm.coachName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Client: ${comm.clientName}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.secondaryText(isDark),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      PesoFormatter.format(
                                          comm.commissionAmount),
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        fontFeatures: [
                                          FontFeature.tabularFigures()
                                        ],
                                      ),
                                    ),
                                  ),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      'Session: ${PesoFormatter.format(comm.sessionRevenue)}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.secondaryText(isDark),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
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
                                    onPressed:
                                        _updatingCommissionIds.contains(comm.id)
                                            ? null
                                            : () => _updateCommissionStatus(
                                                  comm,
                                                  CommissionStatus.approved,
                                                ),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Text(
                                      _updatingCommissionIds.contains(comm.id)
                                          ? 'Saving…'
                                          : 'Approve',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                if (isApproved)
                                  ElevatedButton(
                                    onPressed:
                                        _updatingCommissionIds.contains(comm.id)
                                            ? null
                                            : () => _updateCommissionStatus(
                                                  comm,
                                                  CommissionStatus.paid,
                                                ),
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
                                    child: Text(
                                      _updatingCommissionIds.contains(comm.id)
                                          ? 'Saving…'
                                          : 'Mark Paid',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800),
                                    ),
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
                            PesoFormatter.format(p.amount),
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
                      if (p.status == PaymentStatus.pending) ...[
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: _updatingCommissionIds.contains(p.id)
                              ? null
                              : () => _markPendingPaymentAsPaid(p),
                          child: Text(
                            _updatingCommissionIds.contains(p.id)
                                ? 'Saving…'
                                : 'Mark as paid',
                          ),
                        ),
                      ],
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

  Future<void> _markPendingPaymentAsPaid(PaymentRecord payment) async {
    if (!_updatingCommissionIds.add(payment.id)) return;
    HapticFeedback.selectionClick();
    setState(() {});
    try {
      final applied = await widget.state.markPaymentAsPaid(payment.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            applied
                ? 'Invoice marked as paid; package sessions credited.'
                : 'This invoice has already been paid.',
          ),
        ),
      );
    } catch (error, stack) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(FirebaseErrorMapper.map(error, stackTrace: stack)),
        ),
      );
    } finally {
      _updatingCommissionIds.remove(payment.id);
      if (mounted) setState(() {});
    }
  }

  Widget _buildBalanceColumn(
      String label, String value, Color valueColor, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, color: AppTheme.secondaryText(isDark)),
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: valueColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
