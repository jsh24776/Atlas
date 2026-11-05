import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class AppleSegmentedControl<T> extends StatelessWidget {
  final List<T>? values;
  final List<String> labels;
  final T? selectedValue;
  final ValueChanged<T>? onValueChanged;

  // Index-based optional convenience
  final int? selectedIndex;
  final ValueChanged<int>? onChanged;

  const AppleSegmentedControl({
    super.key,
    this.values,
    required this.labels,
    this.selectedValue,
    this.onValueChanged,
    this.selectedIndex,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackBg = isDark
        ? AppColors.darkGroupedBackground
        : AppColors.lightGroupedBackground;
    final thumbBg = isDark ? const Color(0xFF2C2C2E) : Colors.white;

    final currentIdx = selectedIndex ??
        (values != null && selectedValue != null
            ? values!.indexOf(selectedValue as T)
            : 0);

    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(9.0),
        border: Border.all(
          color: isDark ? AppColors.darkHairline : AppColors.lightHairline,
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  if (currentIdx != i) {
                    HapticFeedback.selectionClick();
                    if (onChanged != null) {
                      onChanged!(i);
                    }
                    if (onValueChanged != null &&
                        values != null &&
                        i < values!.length) {
                      onValueChanged!(values![i]);
                    }
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                  decoration: BoxDecoration(
                    color: currentIdx == i ? thumbBg : Colors.transparent,
                    borderRadius: BorderRadius.circular(7.0),
                    boxShadow: currentIdx == i && !isDark
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 4.0,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.footnote.copyWith(
                        fontWeight:
                            currentIdx == i ? FontWeight.w600 : FontWeight.w400,
                        color: currentIdx == i
                            ? (isDark ? Colors.white : Colors.black)
                            : AppColors.lightSecondaryText,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
