import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class InsetGroupedList extends StatelessWidget {
  final List<Widget> children;
  final String? headerText;
  final String? footerText;
  final EdgeInsetsGeometry margin;

  const InsetGroupedList({
    super.key,
    required this.children,
    this.headerText,
    this.footerText,
    this.margin = const EdgeInsets.symmetric(
      horizontal: AppSpacing.screenMargin,
      vertical: AppSpacing.sm,
    ),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCard : AppColors.lightCard;
    final hairlineColor =
        isDark ? AppColors.darkHairline : AppColors.lightHairline;

    return Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (headerText != null)
            Padding(
              padding: const EdgeInsets.only(left: 14.0, bottom: 6.0),
              child: Text(
                headerText!.toUpperCase(),
                style: AppTypography.caption.copyWith(
                  color: isDark
                      ? AppColors.darkSecondaryText
                      : AppColors.lightSecondaryText,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          Material(
            color: cardBg,
            shape: ContinuousRectangleBorder(
              borderRadius: const BorderRadius.all(Radius.circular(44.0)),
              side: BorderSide(color: hairlineColor, width: 0.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (int i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i < children.length - 1)
                    Padding(
                      padding: const EdgeInsets.only(left: 56.0),
                      child: Divider(color: hairlineColor, height: 0.5),
                    ),
                ],
              ],
            ),
          ),
          if (footerText != null)
            Padding(
              padding: const EdgeInsets.only(left: 14.0, top: 6.0),
              child: Text(
                footerText!,
                style: AppTypography.footnote.copyWith(
                  color: isDark
                      ? AppColors.darkSecondaryText
                      : AppColors.lightSecondaryText,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class InsetGroupedCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const InsetGroupedCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.darkCard : AppColors.lightCard,
      shape: ContinuousRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(44)),
        side: BorderSide(
          color: isDark ? AppColors.darkHairline : AppColors.lightHairline,
          width: 0.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

class InsetGroupedListTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showDivider;

  const InsetGroupedListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.showDivider = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: leading,
          title: Text(title),
          subtitle: subtitle == null
              ? null
              : Text(subtitle!, style: TextStyle(color: secondaryColor)),
          trailing: trailing,
          onTap: onTap,
        ),
        if (showDivider)
          Padding(
            padding: const EdgeInsets.only(left: 56),
            child: Divider(
              height: 0.5,
              color: isDark ? AppColors.darkHairline : AppColors.lightHairline,
            ),
          ),
      ],
    );
  }
}
