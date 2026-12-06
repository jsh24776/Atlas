import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state/atlas_state.dart';
import '../theme/app_theme.dart';
import '../widgets/apple_bottom_nav_bar.dart';
import '../utils/firebase_error_mapper.dart';
import '../utils/validators.dart';
import 'admin_overview_screen.dart';
import 'admin_coaches_screen.dart';
import 'admin_clients_screen.dart';
import 'admin_packages_screen.dart';
import 'admin_finance_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_subscription_screen.dart';

class AdminNavigationScreen extends StatefulWidget {
  final AtlasState state;

  const AdminNavigationScreen({super.key, required this.state});

  @override
  State<AdminNavigationScreen> createState() => _AdminNavigationScreenState();
}

class _AdminNavigationScreenState extends State<AdminNavigationScreen> {
  int _currentIndex = 0;

  void _onTabSelected(int index) {
    if (_currentIndex != index) {
      HapticFeedback.selectionClick();
      setState(() => _currentIndex = index);
    }
  }

  void _showThemeError(
    ScaffoldMessengerState messenger,
    Object error,
    StackTrace stack,
  ) {
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(FirebaseErrorMapper.map(error, stackTrace: stack)),
      ),
    );
  }

  Future<void> _showAdminProfileDialog() async {
    final profile = widget.state.currentUserDocument;
    if (profile == null) return;
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: profile.name);
    final phoneController = TextEditingController(text: profile.phone ?? '');
    var isSaving = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Edit admin profile'),
          content: Form(
            key: formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: AtlasValidators.fullName,
                ),
                TextFormField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  inputFormatters: AtlasValidators.phoneInputFormatters,
                  decoration: const InputDecoration(labelText: 'Phone number'),
                  validator: AtlasValidators.phone,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (formKey.currentState?.validate() != true) return;
                      setDialogState(() => isSaving = true);
                      try {
                        await widget.state.updateAdminProfile(
                          name: nameController.text,
                          phone: phoneController.text,
                        );
                      } catch (error, stack) {
                        if (!mounted) return;
                        setDialogState(() => isSaving = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(FirebaseErrorMapper.map(
                              error,
                              stackTrace: stack,
                            )),
                          ),
                        );
                        return;
                      }
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                    },
              child: Text(isSaving ? 'Saving…' : 'Save'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    phoneController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final tabs = [
      AdminOverviewScreen(
        state: widget.state,
        onNavigateToCoaches: () => setState(() => _currentIndex = 1),
        onNavigateToClients: () => setState(() => _currentIndex = 2),
        onNavigateToFinance: () => setState(() => _currentIndex = 4),
      ),
      AdminCoachesScreen(state: widget.state),
      AdminClientsScreen(
        state: widget.state,
        onNavigateToCoaches: () => setState(() => _currentIndex = 1),
        onNavigateToPackages: () => setState(() => _currentIndex = 3),
      ),
      AdminPackagesScreen(state: widget.state),
      AdminFinanceScreen(state: widget.state),
      AdminReportsScreen(state: widget.state),
      AdminSubscriptionScreen(
        state: widget.state,
        onContinueToDashboard: () => setState(() => _currentIndex = 0),
      ),
    ];

    final titles = [
      'Gym Command',
      'Coaching Staff',
      'Client Roster',
      'Session Packages',
      'Finance & Commissions',
      'Analytics & Reports',
      'Subscription & Billing',
    ];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        toolbarHeight: 96,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'ATLAS ADMIN',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Edit Profile',
                  visualDensity: VisualDensity.compact,
                  constraints:
                      const BoxConstraints.tightFor(width: 44, height: 44),
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.account_circle_outlined, size: 20),
                  onPressed: _showAdminProfileDialog,
                ),
                IconButton(
                  tooltip: 'Toggle Theme',
                  visualDensity: VisualDensity.compact,
                  constraints:
                      const BoxConstraints.tightFor(width: 44, height: 44),
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    size: 20,
                  ),
                  onPressed: () async {
                    HapticFeedback.selectionClick();
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await widget.state.toggleTheme(
                        isDark ? ThemeMode.light : ThemeMode.dark,
                      );
                    } on StateError catch (error, stack) {
                      _showThemeError(messenger, error, stack);
                    } on PlatformException catch (error, stack) {
                      _showThemeError(messenger, error, stack);
                    } on MissingPluginException catch (error, stack) {
                      _showThemeError(messenger, error, stack);
                    }
                  },
                ),
                IconButton(
                  tooltip:
                      widget.state.isLoggingOut ? 'Signing Out' : 'Sign Out',
                  visualDensity: VisualDensity.compact,
                  constraints:
                      const BoxConstraints.tightFor(width: 44, height: 44),
                  padding: EdgeInsets.zero,
                  icon: widget.state.isLoggingOut
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.logout_rounded, size: 20),
                  onPressed: widget.state.isLoggingOut
                      ? null
                      : () async {
                          HapticFeedback.mediumImpact();
                          try {
                            await widget.state.logout();
                          } catch (error, stack) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(FirebaseErrorMapper.map(
                                  error,
                                  stackTrace: stack,
                                )),
                              ),
                            );
                          }
                        },
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              titles[_currentIndex],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: tabs,
      ),
      bottomNavigationBar: AdminBottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onTabSelected,
        items: const [
          AppleNavItem(
              icon: Icons.dashboard_outlined,
              activeIcon: Icons.dashboard_rounded,
              label: 'Overview'),
          AppleNavItem(
              icon: Icons.badge_outlined,
              activeIcon: Icons.badge_rounded,
              label: 'Coaches'),
          AppleNavItem(
              icon: Icons.people_outline,
              activeIcon: Icons.people_rounded,
              label: 'Clients'),
          AppleNavItem(
              icon: Icons.inventory_2_outlined,
              activeIcon: Icons.inventory_2_rounded,
              label: 'Packages'),
          AppleNavItem(
              icon: Icons.payments_outlined,
              activeIcon: Icons.payments_rounded,
              label: 'Finance'),
          AppleNavItem(
              icon: Icons.insights_outlined,
              activeIcon: Icons.insights_rounded,
              label: 'Reports'),
          AppleNavItem(
              icon: Icons.credit_card_outlined,
              activeIcon: Icons.credit_card_rounded,
              label: 'Billing'),
        ],
      ),
    );
  }
}

class AdminBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AppleNavItem> items;

  const AdminBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color:
                (isDark ? AppColors.darkBackground : AppColors.lightBackground)
                    .withValues(alpha: 0.9),
            border: Border(
              top: BorderSide(
                color:
                    isDark ? AppColors.darkHairline : AppColors.lightHairline,
                width: 0.5,
              ),
            ),
          ),
          padding: EdgeInsets.only(top: 6, bottom: bottomPadding),
          child: SizedBox(
            height: 52,
            child: Row(
              children: [
                for (var index = 0; index < items.length; index++)
                  Expanded(
                    child: _AdminNavItem(
                      item: items[index],
                      selected: index == currentIndex,
                      onTap: () {
                        if (currentIndex != index) {
                          HapticFeedback.selectionClick();
                          onTap(index);
                        }
                      },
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

class _AdminNavItem extends StatelessWidget {
  final AppleNavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _AdminNavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedColor = isDark ? Colors.white : Colors.black;
    final inactiveColor = AppTheme.secondaryText(isDark);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            selected ? item.activeIcon : item.icon,
            size: 22,
            color: selected ? selectedColor : inactiveColor,
          ),
          const SizedBox(height: 3),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(
              fontSize: 10.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? selectedColor : inactiveColor,
            ),
          ),
        ],
      ),
    );
  }
}
