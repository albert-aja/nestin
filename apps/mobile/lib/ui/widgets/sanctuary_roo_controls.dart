import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Borderless 20dp surface card enforcing Nestin's "Warm Earthy Sanctuary"
/// 1-Hero Color Rule:
/// - Secondary / list cards (`heroAccent == null`): `#FFFFFF` (Light, 4% whisper
///   shadow) / `#222120` (Dark), zero borders.
/// - Single Hero card (`heroAccent != null`): pale domain wash in Light Mode or
///   `12%` muted accent blended over `#222120` in Dark Mode.
class SanctuaryCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? heroAccent;
  final double radius;
  final VoidCallback? onTap;
  final Key? cardKey;

  const SanctuaryCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.heroAccent,
    this.radius = 20,
    this.onTap,
    this.cardKey,
  });

  static BoxDecoration decoration(
    BuildContext context, {
    Color? heroAccent,
    double radius = 20,
  }) {
    final isDark = AppColors.isDark(context);
    final fill = heroAccent != null
        ? AppColors.heroWashForAccent(context, heroAccent)
        : (isDark ? AppColors.darkCard : AppColors.lightCard);

    return BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: isDark
          ? null
          : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final accent = heroAccent;
    final fill = accent != null
        ? AppColors.heroWashForAccent(context, accent)
        : (isDark ? AppColors.darkCard : AppColors.lightCard);

    final innerChild = Padding(padding: padding, child: child);

    return Container(
      key: cardKey,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: fill,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(radius),
                child: innerChild,
              )
            : innerChild,
      ),
    );
  }
}

/// Accessible 48×48dp soft circular check ring replacing harsh square checkboxes.
class SanctuaryCircularCheckRing extends StatelessWidget {
  final bool isChecked;
  final VoidCallback onTap;
  final Color? activeColor;
  final double circleSize;
  final double tapTargetSize;
  final String? semanticLabel;
  final Key? ringKey;

  const SanctuaryCircularCheckRing({
    super.key,
    required this.isChecked,
    required this.onTap,
    this.activeColor,
    this.circleSize = 22,
    this.tapTargetSize = 48,
    this.semanticLabel,
    this.ringKey,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedActive = activeColor ?? AppColors.rooAdaptive(context);
    return Semantics(
      button: true,
      checked: isChecked,
      label: semanticLabel,
      child: InkWell(
        key: ringKey,
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(tapTargetSize / 2),
        child: SizedBox(
          width: tapTargetSize,
          height: tapTargetSize,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              width: circleSize,
              height: circleSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isChecked ? resolvedActive : Colors.transparent,
                border: Border.all(
                  color: isChecked
                      ? resolvedActive
                      : AppColors.textSecondary(context)
                          .withValues(alpha: 0.48),
                  width: 1.6,
                ),
              ),
              child: isChecked
                  ? Icon(
                      Icons.check_rounded,
                      size: circleSize * 0.64,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Borderless 999dp soft-tinted status pill (`textPrimary` + `6dp` colored dot).
class SanctuaryDotPill extends StatelessWidget {
  final Color dotColor;
  final String label;
  final IconData? leadingIcon;
  final bool tabular;
  final EdgeInsetsGeometry padding;

  const SanctuaryDotPill({
    super.key,
    required this.dotColor,
    required this.label,
    this.leadingIcon,
    this.tabular = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: dotColor.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leadingIcon != null)
            Icon(leadingIcon, size: 12, color: dotColor)
          else
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor,
              ),
            ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary(context),
                fontFeatures:
                    tabular ? const [FontFeature.tabularFigures()] : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Borderless segmented pill bar sitting on a soft recessed track (`48dp` targets).
class SanctuarySegmentedFilterBar extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const SanctuarySegmentedFilterBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.recessedSurface(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: List.generate(labels.length, (index) {
          final isSelected = index == selectedIndex;
          return Expanded(
            child: Semantics(
              button: true,
              selected: isSelected,
              label: labels[index],
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelected(index);
                },
                borderRadius: BorderRadius.circular(999),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? (isDark
                              ? AppColors.darkCardElevated
                              : AppColors.lightCard)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: isSelected && !isDark
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      labels[index],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: isSelected
                            ? AppColors.textPrimary(context)
                            : AppColors.textSecondary(context),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
