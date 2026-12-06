import 'package:flutter/material.dart';

import '../data/subscription_plan.dart';
import '../models/gym_account.dart';
import '../models/subscription_payment.dart';
import '../theme/app_theme.dart';
import '../utils/peso_formatter.dart';
import '../widgets/apple_button.dart';
import '../widgets/inset_grouped_list.dart';

class SubscriptionPaymentStatusScreen extends StatelessWidget {
  final GymRecord gym;
  final SubscriptionPaymentRecord payment;
  final VoidCallback onReturn;
  final VoidCallback onRetry;
  final VoidCallback onContinueToDashboard;

  const SubscriptionPaymentStatusScreen({
    super.key,
    required this.gym,
    required this.payment,
    required this.onReturn,
    required this.onRetry,
    required this.onContinueToDashboard,
  });

  String get _statusLabel => switch (payment.paymentStatus) {
        SubscriptionPaymentStatus.successful => 'Payment successful',
        SubscriptionPaymentStatus.pending => 'Payment pending',
        SubscriptionPaymentStatus.failed => 'Payment failed',
        SubscriptionPaymentStatus.cancelled => 'Payment cancelled',
      };

  String get _statusMessage => switch (payment.paymentStatus) {
        SubscriptionPaymentStatus.successful =>
          'Your demo subscription is active. No real money was transferred.',
        SubscriptionPaymentStatus.pending =>
          'This demo payment is awaiting confirmation. It has not activated a subscription.',
        SubscriptionPaymentStatus.failed =>
          'The simulated payment did not complete. No subscription was activated.',
        SubscriptionPaymentStatus.cancelled =>
          'The simulated payment was cancelled. No subscription was activated.',
      };

  String get _methodLabel => switch (payment.paymentMethod) {
        SubscriptionPaymentMethod.gcash => 'GCash',
        SubscriptionPaymentMethod.maya => 'Maya',
        SubscriptionPaymentMethod.bankTransfer => 'Bank Transfer',
      };

  String _date(BuildContext context, DateTime date) =>
      MaterialLocalizations.of(context).formatMediumDate(date.toLocal());

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView(
      key: const Key('subscription-payment-status'),
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 28),
      children: [
        Icon(
          payment.paymentStatus == SubscriptionPaymentStatus.successful
              ? Icons.check_circle_outline_rounded
              : Icons.info_outline_rounded,
          size: 44,
          color: isDark ? Colors.white : Colors.black,
        ),
        const SizedBox(height: 12),
        Text(
          _statusLabel,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          _statusMessage,
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.secondaryText(isDark)),
        ),
        const SizedBox(height: 20),
        InsetGroupedCard(
          child: Column(
            children: [
              _StatusDetail(label: 'Gym', value: gym.gymName),
              const SizedBox(height: 10),
              const _StatusDetail(
                label: 'Plan',
                value: AtlasMonthlyPlan.name,
              ),
              const SizedBox(height: 10),
              _StatusDetail(
                label: 'Amount',
                value: '${PesoFormatter.format(payment.amount)} (demo)',
              ),
              const SizedBox(height: 10),
              _StatusDetail(label: 'Method', value: _methodLabel),
              const SizedBox(height: 10),
              _StatusDetail(label: 'Status', value: _statusLabel),
              const SizedBox(height: 10),
              _StatusDetail(
                label: 'Transaction reference',
                value: payment.referenceNumber,
              ),
              if (payment.bankReference != null) ...[
                const SizedBox(height: 10),
                _StatusDetail(
                  label: 'Bank transfer reference',
                  value: payment.bankReference!,
                ),
              ],
              const SizedBox(height: 10),
              _StatusDetail(
                label: 'Submitted',
                value: _date(context, payment.createdAt),
              ),
              if (payment.paymentStatus ==
                      SubscriptionPaymentStatus.successful &&
                  gym.subscriptionStartDate != null) ...[
                const SizedBox(height: 10),
                _StatusDetail(
                  label: 'Subscription starts',
                  value: _date(context, gym.subscriptionStartDate!),
                ),
              ],
              if (payment.paymentStatus ==
                      SubscriptionPaymentStatus.successful &&
                  gym.nextBillingDate != null) ...[
                const SizedBox(height: 10),
                _StatusDetail(
                  label: 'Next billing date',
                  value: _date(context, gym.nextBillingDate!),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (payment.paymentStatus == SubscriptionPaymentStatus.failed ||
            payment.paymentStatus == SubscriptionPaymentStatus.cancelled)
          AppleButton(
            key: const Key('payment-status-retry'),
            label: 'Try Again',
            isFullWidth: true,
            onPressed: onRetry,
          ),
        if (payment.paymentStatus == SubscriptionPaymentStatus.successful) ...[
          AppleButton(
            key: const Key('payment-status-continue'),
            label: 'Continue to Admin Dashboard',
            isFullWidth: true,
            onPressed: onContinueToDashboard,
          ),
          const SizedBox(height: 10),
        ],
        if (payment.paymentStatus != SubscriptionPaymentStatus.successful)
          const SizedBox(height: 10),
        AppleButton(
          key: const Key('payment-status-return'),
          label: payment.paymentStatus == SubscriptionPaymentStatus.successful
              ? 'View Subscription'
              : 'Return to Billing',
          isFullWidth: true,
          isOutlined:
              payment.paymentStatus == SubscriptionPaymentStatus.successful,
          onPressed: onReturn,
        ),
      ],
    );
  }
}

class _StatusDetail extends StatelessWidget {
  final String label;
  final String value;

  const _StatusDetail({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: AppTheme.secondaryText(
                  Theme.of(context).brightness == Brightness.dark,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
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
