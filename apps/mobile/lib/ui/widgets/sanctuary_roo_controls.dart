import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Borderless 20dp surface card enforcing Nestin's 1-Hero Color Rule on root
/// hubs and bottom sheets (never used as card soup on inner utility screens).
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
                color: Colors.black.withValues(alpha: 0.035),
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
                  color: Colors.black.withValues(alpha: 0.035),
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

/// Petite `19dp` (`18–20dp`) circular spring check ring inside an invisible
/// `48×48dp` accessible tap target.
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
    this.circleSize = 19,
    this.tapTargetSize = 48,
    this.semanticLabel,
    this.ringKey,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedActive = activeColor ?? AppColors.sageAdaptive(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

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
            child: AnimatedScale(
              scale: isChecked ? 1.0 : 0.96,
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutBack,
              child: AnimatedContainer(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 160),
                curve: Curves.easeOutCubic,
                width: circleSize,
                height: circleSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isChecked ? resolvedActive : Colors.transparent,
                  border: Border.all(
                    color: isChecked
                        ? resolvedActive
                        : AppColors.textMuted(context).withValues(alpha: 0.55),
                    width: 1.4,
                  ),
                ),
                child: isChecked
                    ? Icon(
                        Icons.check_rounded,
                        size: circleSize * 0.66,
                        color: Colors.white,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ultra-thin `0.5dp` hairline divider (`#E6E6EA` Light / `#232328` Dark) for
/// Open-Canvas screens.
class OpenCanvasHairline extends StatelessWidget {
  final double indent;
  final double endIndent;

  const OpenCanvasHairline({
    super.key,
    this.indent = 0,
    this.endIndent = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: indent, right: endIndent),
      child: ColoredBox(
        color: AppColors.hairline(context),
        child: const SizedBox(height: 0.5, width: double.infinity),
      ),
    );
  }
}

/// Single delicate coral `+` icon button (`48×48dp` tap area, zero chunky pill
/// wrapper) for the top-right AppBar of Open-Canvas screens.
class OpenCanvasTopAddButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String tooltip;
  final Color? color;
  final Key? buttonKey;

  const OpenCanvasTopAddButton({
    super.key,
    required this.onPressed,
    required this.tooltip,
    this.color,
    this.buttonKey,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? AppColors.rooAdaptive(context);
    return Semantics(
      button: true,
      label: tooltip,
      child: IconButton(
        key: buttonKey,
        tooltip: tooltip,
        onPressed: () {
          HapticFeedback.selectionClick();
          onPressed();
        },
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: Icon(Icons.add_rounded, size: 24, color: resolvedColor),
      ),
    );
  }
}

/// Crisp white-thumb switch on Roo Clean Coral track (`48×48dp` tap target).
class OpenCanvasRooSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final Key? switchKey;
  final String? semanticLabel;

  const OpenCanvasRooSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.switchKey,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final coral = AppColors.rooAdaptive(context);
    final inactiveTrack = AppColors.isDark(context)
        ? AppColors.darkSwitchTrack
        : AppColors.lightSwitchTrack;

    return Semantics(
      toggled: value,
      label: semanticLabel,
      child: SizedBox(
        height: 48,
        child: Center(
          child: Switch(
            key: switchKey,
            value: value,
            onChanged: (next) {
              HapticFeedback.selectionClick();
              onChanged(next);
            },
            thumbColor: WidgetStateProperty.all(Colors.white),
            trackColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) return coral;
              return inactiveTrack;
            }),
            trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
            materialTapTargetSize: MaterialTapTargetSize.padded,
          ),
        ),
      ),
    );
  }
}

/// Ultra-thin (`2.5–4dp`) smoothly animated horizontal progress bar respecting
/// `MediaQuery.maybeDisableAnimationsOf(context)`.
class OpenCanvasSlimProgressBar extends StatelessWidget {
  final double progress;
  final Color activeColor;
  final double height;
  final Key? barKey;

  const OpenCanvasSlimProgressBar({
    super.key,
    required this.progress,
    required this.activeColor,
    this.height = 3.0,
    this.barKey,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final trackColor = AppColors.isDark(context)
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    if (disableAnimations) {
      return ClipRRect(
        key: barKey,
        borderRadius: BorderRadius.circular(height),
        child: LinearProgressIndicator(
          value: clamped,
          minHeight: height,
          backgroundColor: trackColor,
          valueColor: AlwaysStoppedAnimation<Color>(activeColor),
        ),
      );
    }

    return TweenAnimationBuilder<double>(
      key: barKey,
      tween: Tween<double>(end: clamped),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      builder: (context, val, _) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: LinearProgressIndicator(
            value: val,
            minHeight: height,
            backgroundColor: trackColor,
            valueColor: AlwaysStoppedAnimation<Color>(activeColor),
          ),
        );
      },
    );
  }
}

/// Flat borderless text tab bar with a smooth animated `2dp` coral underline
/// sitting directly over a `0.5dp` hairline divider.
class OpenCanvasUnderlineTabBar extends StatelessWidget
    implements PreferredSizeWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Color? accentColor;
  final EdgeInsetsGeometry horizontalPadding;

  const OpenCanvasUnderlineTabBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    this.accentColor,
    this.horizontalPadding = const EdgeInsets.symmetric(horizontal: 20),
  });

  @override
  Size get preferredSize => const Size.fromHeight(44.5);

  @override
  Widget build(BuildContext context) {
    final coral = accentColor ?? AppColors.rooAdaptive(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: horizontalPadding,
          child: SizedBox(
            height: 44,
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
                        if (index != selectedIndex) {
                          HapticFeedback.selectionClick();
                          onSelected(index);
                        }
                      },
                      child: Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                labels[index],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: isSelected
                                      ? AppColors.textPrimary(context)
                                      : AppColors.textMuted(context),
                                ),
                              ),
                            ),
                          ),
                          AnimatedContainer(
                            duration: disableAnimations
                                ? Duration.zero
                                : const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            height: 2.0,
                            width: isSelected ? 40.0 : 0.0,
                            decoration: BoxDecoration(
                              color: isSelected ? coral : Colors.transparent,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        const OpenCanvasHairline(),
      ],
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
