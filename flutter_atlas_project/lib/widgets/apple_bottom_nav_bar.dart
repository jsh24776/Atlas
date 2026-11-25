import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class AppleFrostedBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppleFrostedBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const List<({String label, IconData icon, IconData activeIcon})>
      _tabs = [
    (label: 'Today', icon: Icons.schedule_outlined, activeIcon: Icons.schedule),
    (
      label: 'Schedule',
      icon: Icons.calendar_today_outlined,
      activeIcon: Icons.calendar_today
    ),
    (label: 'Clients', icon: Icons.people_outline, activeIcon: Icons.people),
    (
      label: 'Workouts',
      icon: Icons.fitness_center_outlined,
      activeIcon: Icons.fitness_center
    ),
    (label: 'Profile', icon: Icons.person_outline, activeIcon: Icons.person),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    final blurColor = isDark
        ? AppColors.darkBackground.withValues(alpha: 0.80)
        : AppColors.lightBackground.withValues(alpha: 0.85);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20.0, sigmaY: 20.0),
        child: Container(
          decoration: BoxDecoration(
            color: blurColor,
            border: Border(
              top: BorderSide(
                color:
                    isDark ? AppColors.darkHairline : AppColors.lightHairline,
                width: 0.5,
              ),
            ),
          ),
          padding: EdgeInsets.only(bottom: bottomPadding, top: 6.0),
          child: SizedBox(
            height: 52.0,
            child: Row(
              children: [
                for (int i = 0; i < _tabs.length; i++)
                  Expanded(
                    child: _BottomBarItem(
                      label: _tabs[i].label,
                      icon: currentIndex == i
                          ? _tabs[i].activeIcon
                          : _tabs[i].icon,
                      isSelected: currentIndex == i,
                      onTap: () {
                        if (currentIndex != i) {
                          HapticFeedback.selectionClick();
                          onTap(i);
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

class AppleNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const AppleNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class AppleBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AppleNavItem> items;

  const AppleBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return NavigationBar(
      selectedIndex: currentIndex,
      onDestinationSelected: onTap,
      destinations: [
        for (final item in items)
          NavigationDestination(
            icon: Icon(item.icon),
            selectedIcon: Icon(item.activeIcon),
            label: item.label,
          ),
      ],
      backgroundColor: isDark ? AppColors.darkCard : AppColors.lightCard,
      indicatorColor:
          isDark ? AppColors.darkHairline : AppColors.lightGroupedBackground,
    );
  }
}

class _BottomBarItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _BottomBarItem({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final activeColor = isDark ? Colors.white : Colors.black;
    const inactiveColor = Color(0xFF8E8E93);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 22.0,
            color: isSelected ? activeColor : inactiveColor,
          ),
          const SizedBox(height: 3.0),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              fontSize: 10.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? activeColor : inactiveColor,
            ),
          ),
        ],
      ),
    );
  }
}
