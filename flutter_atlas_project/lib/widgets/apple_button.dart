import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

enum AppleButtonVariant {
  primary,
  secondary,
  subtle,
  success,
}

class ApplePillButton extends StatefulWidget {
  final String label;
  final Widget? icon;
  final VoidCallback? onPressed;
  final AppleButtonVariant variant;
  final double height;
  final double? width;
  final bool enableHaptics;

  const ApplePillButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.variant = AppleButtonVariant.primary,
    this.height = 48.0,
    this.width,
    this.enableHaptics = true,
  });

  const ApplePillButton.startSession({
    super.key,
    required this.onPressed,
    this.label = 'Start',
    this.icon,
    this.height = 36.0,
    this.width,
    this.enableHaptics = true,
  }) : variant = AppleButtonVariant.primary;

  @override
  State<ApplePillButton> createState() => _ApplePillButtonState();
}

class AppleButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isFullWidth;
  final bool isOutlined;

  const AppleButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isFullWidth = false,
    this.isOutlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return ApplePillButton(
      label: label,
      onPressed: onPressed,
      width: isFullWidth ? double.infinity : null,
      variant: isOutlined
          ? AppleButtonVariant.secondary
          : AppleButtonVariant.primary,
    );
  }
}

class _ApplePillButtonState extends State<ApplePillButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      reverseDuration: const Duration(milliseconds: 180),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails _) {
    if (widget.onPressed == null) return;
    _controller.forward();
    if (widget.enableHaptics) {
      HapticFeedback.lightImpact();
    }
  }

  void _handleTapUp(TapUpDetails _) {
    if (widget.onPressed == null) return;
    _controller.reverse();
    widget.onPressed?.call();
  }

  void _handleTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color bg;
    Color fg;
    BorderSide? borderSide;

    switch (widget.variant) {
      case AppleButtonVariant.primary:
        bg = isDark ? AppColors.whitePill : AppColors.blackPill;
        fg = isDark ? AppColors.blackPill : AppColors.whitePill;
        break;
      case AppleButtonVariant.secondary:
        bg = isDark
            ? AppColors.darkGroupedBackground
            : AppColors.lightGroupedBackground;
        fg = isDark ? AppColors.darkPrimaryText : AppColors.lightPrimaryText;
        borderSide = BorderSide(
          color: isDark ? AppColors.darkHairline : AppColors.lightHairline,
          width: 0.5,
        );
        break;
      case AppleButtonVariant.subtle:
        bg = Colors.transparent;
        fg =
            isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;
        break;
      case AppleButtonVariant.success:
        bg = AppColors.successGreen;
        fg = Colors.black;
        break;
    }

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) => Transform.scale(
          scale: _scaleAnimation.value,
          child: child,
        ),
        child: Container(
          height: widget.height,
          width: widget.width,
          padding: const EdgeInsets.symmetric(horizontal: 18.0),
          decoration: ShapeDecoration(
            color: bg,
            shape: ContinuousRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              side: borderSide ?? BorderSide.none,
            ),
            shadows: isDark
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8.0,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize:
                widget.width == null ? MainAxisSize.min : MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                widget.icon!,
                const SizedBox(width: 6.0),
              ],
              if (widget.width != null)
                Flexible(
                  child: Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.footnote.copyWith(
                      fontWeight: FontWeight.w700,
                      color: fg,
                      letterSpacing: -0.2,
                    ),
                  ),
                )
              else
                Text(
                  widget.label,
                  style: AppTypography.footnote.copyWith(
                    fontWeight: FontWeight.w700,
                    color: fg,
                    letterSpacing: -0.2,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
