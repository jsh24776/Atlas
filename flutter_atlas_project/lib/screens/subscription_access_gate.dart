import 'package:flutter/material.dart';

import '../models/atlas_models.dart';
import '../models/gym_account.dart';
import '../state/atlas_state.dart';
import 'admin_navigation_screen.dart';
import 'admin_subscription_screen.dart';
import 'main_navigation_screen.dart';
import 'subscription_expired_screen.dart';

class SubscriptionAccessGate extends StatefulWidget {
  final AtlasState state;
  final String gymId;
  final UserRole role;

  const SubscriptionAccessGate({
    super.key,
    required this.state,
    required this.gymId,
    required this.role,
  });

  @override
  State<SubscriptionAccessGate> createState() => _SubscriptionAccessGateState();
}

class _SubscriptionAccessGateState extends State<SubscriptionAccessGate> {
  bool _showBilling = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        GymRecord? gym;
        for (final item in widget.state.registeredGyms) {
          if (item.gymId == widget.gymId) {
            gym = item;
            break;
          }
        }
        final currentGym = gym;
        if (currentGym == null) {
          return const Scaffold(
            body: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Gym subscription data could not be found. Saved gym data has not been removed.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        if (widget.role == UserRole.admin && _showBilling) {
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                tooltip: 'Back to subscription notice',
                onPressed: () => setState(() => _showBilling = false),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              title: const Text('Subscription & Billing'),
            ),
            body: AdminSubscriptionScreen(
              state: widget.state,
              onContinueToDashboard: () => setState(() => _showBilling = false),
            ),
          );
        }

        if (widget.state.gymHasFullAccess(widget.gymId)) {
          return widget.role == UserRole.admin
              ? AdminNavigationScreen(state: widget.state)
              : MainNavigationScreen(state: widget.state);
        }

        return SubscriptionExpiredScreen(
          gym: currentGym,
          role: widget.role,
          onRenew: () => setState(() => _showBilling = true),
          onViewPaymentHistory: () => setState(() => _showBilling = true),
          onLogout: widget.state.logout,
        );
      },
    );
  }
}
