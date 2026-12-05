import 'package:flutter/material.dart';

import '../data/subscription_plan.dart';
import '../models/atlas_models.dart';
import '../models/gym_account.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_button.dart';
import '../widgets/inset_grouped_list.dart';

class SubscriptionExpiredScreen extends StatelessWidget {
  final GymRecord gym;
  final UserRole role;
  final VoidCallback onRenew;
  final VoidCallback onViewPaymentHistory;
  final Future<void> Function() onLogout;
  final bool isLoggingOut;

  const SubscriptionExpiredScreen({
    super.key,
    required this.gym,
    required this.role,
    required this.onRenew,
    required this.onViewPaymentHistory,
    required this.onLogout,
    this.isLoggingOut = false,
  });

  DateTime get _expirationDate => gym.subscriptionStartDate != null
      ? gym.expirationDate ?? gym.nextBillingDate ?? gym.trialEndDate
      : gym.trialEndDate;

  String _formatDate(BuildContext context, DateTime date) =>
      MaterialLocalizations.of(context).formatMediumDate(date.toLocal());

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final paidSubscription = gym.subscriptionStartDate != null;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 32),
                Text(
                  'ATLAS',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        letterSpacing: 4,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Subscription Expired',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  gym.gymName,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.secondaryText(isDark)),
                ),
                const SizedBox(height: 24),
                InsetGroupedCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ExpiredDetail(
                        label: 'Expired on',
                        value: _formatDate(context, _expirationDate),
                      ),
                      const SizedBox(height: 12),
                      _ExpiredDetail(
                        label: 'Previous plan',
                        value: paidSubscription
                            ? AtlasMonthlyPlan.name
                            : '7-day free trial',
                      ),
                      const SizedBox(height: 16),
                      Text(
                        paidSubscription
                            ? 'The paid subscription reached its expiration date. Your gym data and history have been preserved.'
                            : 'The seven-day trial has ended. Your gym data and history have been preserved.',
                        style: TextStyle(
                          color: AppTheme.secondaryText(isDark),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (role == UserRole.admin) ...[
                  AppleButton(
                    key: const Key('expired-renew-subscription'),
                    label: 'Renew Subscription',
                    isFullWidth: true,
                    onPressed: onRenew,
                  ),
                  const SizedBox(height: 10),
                  AppleButton(
                    key: const Key('expired-view-payment-history'),
                    label: 'View Payment History',
                    isFullWidth: true,
                    isOutlined: true,
                    onPressed: onViewPaymentHistory,
                  ),
                ] else
                  InsetGroupedCard(
                    child: Text(
                      'Ask your gym administrator to renew the subscription. Coaches cannot access billing or renewal.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.secondaryText(isDark),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                TextButton.icon(
                  key: const Key('expired-sign-out'),
                  onPressed: isLoggingOut ? null : () async => onLogout(),
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(isLoggingOut ? 'Signing Out…' : 'Sign Out'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.secondaryText(isDark),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpiredDetail extends StatelessWidget {
  final String label;
  final String value;

  const _ExpiredDetail({required this.label, required this.value});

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
