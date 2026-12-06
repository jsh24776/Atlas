import 'dart:async';

import 'package:flutter/material.dart';

import '../data/subscription_plan.dart';
import '../models/gym_account.dart';
import '../models/subscription_payment.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../utils/peso_formatter.dart';
import '../widgets/apple_button.dart';
import '../widgets/inset_grouped_list.dart';
import 'subscription_payment_portal_screen.dart';
import 'subscription_payment_status_screen.dart';

enum _BillingStep { overview, plan, payment, status }

class AdminSubscriptionScreen extends StatefulWidget {
  final AtlasState state;
  final VoidCallback? onContinueToDashboard;

  const AdminSubscriptionScreen({
    super.key,
    required this.state,
    this.onContinueToDashboard,
  });

  @override
  State<AdminSubscriptionScreen> createState() =>
      _AdminSubscriptionScreenState();
}

class _AdminSubscriptionScreenState extends State<AdminSubscriptionScreen> {
  Timer? _timer;
  _BillingStep _step = _BillingStep.overview;
  SubscriptionPaymentRecord? _lastPayment;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      unawaited(widget.state.refreshSubscriptionStatuses());
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  GymRecord? _currentGym() {
    final gymId = widget.state.currentGymId;
    if (gymId == null) return null;
    for (final gym in widget.state.registeredGyms) {
      if (gym.gymId == gymId) return gym;
    }
    return null;
  }

  String _statusLabel(SubscriptionStatus status) => switch (status) {
        SubscriptionStatus.freeTrial => 'Free Trial',
        SubscriptionStatus.active => 'Active',
        SubscriptionStatus.paymentPending => 'Payment Pending',
        SubscriptionStatus.expired => 'Expired',
        SubscriptionStatus.cancelled => 'Cancelled',
      };

  String _paymentStatus(SubscriptionStatus status) => switch (status) {
        SubscriptionStatus.freeTrial => 'Not Required Yet',
        SubscriptionStatus.active => 'Active',
        SubscriptionStatus.paymentPending => 'Pending',
        SubscriptionStatus.expired ||
        SubscriptionStatus.cancelled =>
          'No active payment',
      };

  String _paymentRecordStatus(SubscriptionPaymentStatus status) =>
      switch (status) {
        SubscriptionPaymentStatus.successful => 'Successful',
        SubscriptionPaymentStatus.pending => 'Pending',
        SubscriptionPaymentStatus.failed => 'Failed',
        SubscriptionPaymentStatus.cancelled => 'Cancelled',
      };

  String _remainingLabel(Duration remaining) {
    if (remaining == Duration.zero) return 'TRIAL ENDED';
    final days = remaining.inDays;
    if (days > 0) return '$days ${days == 1 ? 'DAY' : 'DAYS'} LEFT';
    final hours = remaining.inHours;
    if (hours > 0) return '$hours ${hours == 1 ? 'HOUR' : 'HOURS'} LEFT';
    return '${remaining.inMinutes.clamp(1, 59)} MINUTES LEFT';
  }

  String _formatDate(BuildContext context, DateTime date) =>
      MaterialLocalizations.of(context).formatMediumDate(date.toLocal());

  @override
  Widget build(BuildContext context) {
    final gym = _currentGym();
    if (gym == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No gym is associated with this administrator account.'),
        ),
      );
    }

    return switch (_step) {
      _BillingStep.overview => _buildOverview(context, gym),
      _BillingStep.plan => _buildPlan(context, gym),
      _BillingStep.payment => SubscriptionPaymentPortalScreen(
          gym: gym,
          onSubmit: widget.state.recordSubscriptionPayment,
          onBack: () => setState(() => _step = _BillingStep.plan),
          onSubmitted: (payment) => setState(() {
            _lastPayment = payment;
            _step = _BillingStep.status;
          }),
        ),
      _BillingStep.status when _lastPayment != null =>
        SubscriptionPaymentStatusScreen(
          gym: gym,
          payment: _lastPayment!,
          onReturn: () => setState(() => _step = _BillingStep.overview),
          onRetry: () => setState(() => _step = _BillingStep.payment),
          onContinueToDashboard: widget.onContinueToDashboard ??
              () => setState(() => _step = _BillingStep.overview),
        ),
      _BillingStep.status => _buildOverview(context, gym),
    };
  }

  Widget _buildOverview(BuildContext context, GymRecord gym) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = widget.state.subscriptionStatusFor(gym.gymId);
    final isTrial = status == SubscriptionStatus.freeTrial ||
        status == SubscriptionStatus.paymentPending;
    final payments = widget.state.subscriptionPayments
        .where((payment) => payment.gymId == gym.gymId)
        .toList()
        .reversed
        .toList();
    final visiblePayments = payments.take(10).toList();
    final remaining = widget.state.trialRemainingFor(gym.gymId);
    final trialDuration =
        gym.trialEndDate.difference(gym.trialStartDate).inMilliseconds;
    final elapsed =
        DateTime.now().difference(gym.trialStartDate).inMilliseconds;
    final progress =
        trialDuration <= 0 ? 1.0 : (elapsed / trialDuration).clamp(0.0, 1.0);
    final currentPlan = status == SubscriptionStatus.active
        ? AtlasMonthlyPlan.name
        : isTrial
            ? 'Free Trial'
            : 'No active plan';

    return ListView(
      key: const Key('subscription-overview-list'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        Text(
          'Subscription & Billing',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          gym.gymName,
          style: TextStyle(color: AppTheme.secondaryText(isDark)),
        ),
        const SizedBox(height: 16),
        InsetGroupedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _statusLabel(status),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  _StatusChip(label: _statusLabel(status)),
                ],
              ),
              const SizedBox(height: 16),
              _DetailRow(label: 'Current plan', value: currentPlan),
              const SizedBox(height: 10),
              _DetailRow(
                label: 'Monthly price',
                value: AtlasMonthlyPlan.priceLabel,
              ),
              const SizedBox(height: 10),
              _DetailRow(
                label: 'Payment status',
                value: status == SubscriptionStatus.active
                    ? 'Active'
                    : payments.isEmpty
                        ? _paymentStatus(status)
                        : _paymentRecordStatus(payments.first.paymentStatus),
              ),
              if (status == SubscriptionStatus.active &&
                  gym.subscriptionStartDate != null) ...[
                const SizedBox(height: 10),
                _DetailRow(
                  label: 'Subscription started',
                  value: _formatDate(context, gym.subscriptionStartDate!),
                ),
              ],
              if (status == SubscriptionStatus.active &&
                  gym.nextBillingDate != null) ...[
                const SizedBox(height: 10),
                _DetailRow(
                  label: 'Next billing date',
                  value: _formatDate(context, gym.nextBillingDate!),
                ),
              ],
              if (isTrial) ...[
                const SizedBox(height: 16),
                Text(
                  _remainingLabel(remaining),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    color: isDark ? Colors.white : Colors.black,
                    backgroundColor: isDark ? Colors.white12 : Colors.black12,
                  ),
                ),
                const SizedBox(height: 12),
                _DetailRow(
                  label: 'Trial started',
                  value: _formatDate(context, gym.trialStartDate),
                ),
                const SizedBox(height: 8),
                _DetailRow(
                  label: 'Trial expires',
                  value: _formatDate(context, gym.trialEndDate),
                ),
              ],
              if (payments.isNotEmpty) ...[
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Payment history',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                const SizedBox(height: 8),
                for (var index = 0;
                    index < visiblePayments.length;
                    index++) ...[
                  _PaymentHistoryRow(
                    payment: visiblePayments[index],
                    date:
                        _formatDate(context, visiblePayments[index].createdAt),
                  ),
                  if (index < visiblePayments.length - 1)
                    const Divider(height: 16),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        InsetGroupedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Next available plan',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 6),
              const Text(AtlasMonthlyPlan.name),
              const SizedBox(height: 2),
              Text(
                AtlasMonthlyPlan.priceLabel,
                style: TextStyle(color: AppTheme.secondaryText(isDark)),
              ),
              const SizedBox(height: 14),
              AppleButton(
                key: const Key('subscription-overview-subscribe'),
                label: status == SubscriptionStatus.freeTrial ||
                        status == SubscriptionStatus.paymentPending
                    ? 'Subscribe Now'
                    : 'Renew Subscription',
                isFullWidth: true,
                onPressed: () => setState(() => _step = _BillingStep.plan),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlan(BuildContext context, GymRecord gym) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = widget.state.subscriptionStatusFor(gym.gymId);
    final paidSubscription = gym.subscriptionStartDate != null;
    final periodEnd = paidSubscription
        ? gym.expirationDate ?? gym.nextBillingDate ?? gym.trialEndDate
        : gym.trialEndDate;
    return ListView(
      key: const Key('subscription-plan-list'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        TextButton.icon(
          key: const Key('subscription-plan-back'),
          onPressed: () => setState(() => _step = _BillingStep.overview),
          icon: const Icon(Icons.arrow_back_rounded),
          label: const Text('Subscription overview'),
          style: TextButton.styleFrom(
            alignment: Alignment.centerLeft,
            foregroundColor: isDark ? Colors.white : Colors.black,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          AtlasMonthlyPlan.name,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          'One plan for your entire gym',
          style: TextStyle(color: AppTheme.secondaryText(isDark)),
        ),
        const SizedBox(height: 16),
        InsetGroupedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AtlasMonthlyPlan.priceLabel,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Billed monthly. One gym subscription covers its authorized users.',
                style: TextStyle(color: AppTheme.secondaryText(isDark)),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 12),
              for (final feature in AtlasMonthlyPlan.features)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 18,
                        color: AppTheme.secondaryText(isDark),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(feature)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        InsetGroupedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                status == SubscriptionStatus.active
                    ? 'Current subscription'
                    : paidSubscription
                        ? 'Previous subscription'
                        : 'Current trial',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              _DetailRow(
                label: 'Gym',
                value: gym.gymName,
              ),
              const SizedBox(height: 8),
              _DetailRow(
                label: status == SubscriptionStatus.active
                    ? 'Next billing date'
                    : paidSubscription
                        ? 'Expired on'
                        : 'Trial expires',
                value: _formatDate(context, periodEnd),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        AppleButton(
          key: const Key('subscription-plan-subscribe'),
          label: switch (status) {
            SubscriptionStatus.freeTrial ||
            SubscriptionStatus.paymentPending =>
              'Subscribe Now',
            SubscriptionStatus.active ||
            SubscriptionStatus.expired ||
            SubscriptionStatus.cancelled =>
              'Renew Subscription',
          },
          isFullWidth: true,
          onPressed: () => setState(() => _step = _BillingStep.payment),
        ),
        const SizedBox(height: 10),
        Text(
          'No setup fees or additional charges.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.secondaryText(isDark),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _PaymentHistoryRow extends StatelessWidget {
  final SubscriptionPaymentRecord payment;
  final String date;

  const _PaymentHistoryRow({required this.payment, required this.date});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final method = switch (payment.paymentMethod) {
      SubscriptionPaymentMethod.gcash => 'GCash',
      SubscriptionPaymentMethod.maya => 'Maya',
      SubscriptionPaymentMethod.bankTransfer => 'Bank Transfer',
    };
    final status = switch (payment.paymentStatus) {
      SubscriptionPaymentStatus.successful => 'Successful',
      SubscriptionPaymentStatus.pending => 'Pending',
      SubscriptionPaymentStatus.failed => 'Failed',
      SubscriptionPaymentStatus.cancelled => 'Cancelled',
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$method · $status',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                '$date · ${payment.referenceNumber}',
                style: TextStyle(
                  color: AppTheme.secondaryText(isDark),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(PesoFormatter.format(payment.amount)),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;

  const _StatusChip({required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.hairline(isDark)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: AppTheme.secondaryText(isDark)),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
