import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';

/// Visual configuration for a directional icon-only swipe action background.
///
/// [label] is preserved exclusively for screen-reader accessibility semantics;
/// no text label is rendered visually so nothing ever clips mid-drag.
class SwipeActionStyle {
  final String label;
  final IconData icon;
  final Color color;

  const SwipeActionStyle({
    this.label = '',
    required this.icon,
    required this.color,
  });
}

/// Standardized icon-only horizontal swipe wrapper across Nestin list screens.
///
/// Renders only a centered, gently scaling icon on soft Semantic Sage
/// (complete/advance) or soft Clean Coral (delete), preventing mid-drag text
/// clipping on open-canvas rows.
class SwipeActionCard extends StatefulWidget {
  final Key dismissKey;
  final Widget child;
  final SwipeActionStyle? swipeRightStyle;
  final SwipeActionStyle swipeLeftStyle;
  final FutureOr<void> Function()? onSwipeRight;
  final FutureOr<void> Function() onSwipeLeft;
  final Future<bool> Function()? confirmSwipeLeft;
  final double borderRadius;

  const SwipeActionCard({
    super.key,
    required this.dismissKey,
    required this.child,
    required SwipeActionStyle this.swipeRightStyle,
    required this.swipeLeftStyle,
    required FutureOr<void> Function() this.onSwipeRight,
    required this.onSwipeLeft,
    this.confirmSwipeLeft,
    this.borderRadius = 0,
  });

  /// Convenience constructor for delete-only open-canvas rows (`endToStart`).
  const SwipeActionCard.deleteOnly({
    super.key,
    required this.dismissKey,
    required this.child,
    required this.swipeLeftStyle,
    required this.onSwipeLeft,
    this.confirmSwipeLeft,
    this.borderRadius = 0,
  })  : swipeRightStyle = null,
        onSwipeRight = null;

  @override
  State<SwipeActionCard> createState() => _SwipeActionCardState();
}

class _SwipeActionCardState extends State<SwipeActionCard> {
  double _progress = 0.0;

  @override
  Widget build(BuildContext context) {
    final hasRight =
        widget.swipeRightStyle != null && widget.onSwipeRight != null;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Dismissible(
      key: widget.dismissKey,
      direction: hasRight
          ? DismissDirection.horizontal
          : DismissDirection.endToStart,
      dismissThresholds: const {
        DismissDirection.startToEnd: 0.30,
        DismissDirection.endToStart: 0.32,
      },
      onUpdate: (details) {
        if (disableAnimations) return;
        final next = details.progress.clamp(0.0, 1.0);
        if ((next - _progress).abs() >= 0.02) {
          setState(() => _progress = next);
        }
      },
      background: hasRight
          ? _SwipeBackground(
              style: widget.swipeRightStyle!,
              isLeading: true,
              borderRadius: widget.borderRadius,
              progress: _progress,
              disableAnimations: disableAnimations,
            )
          : const SizedBox.shrink(),
      secondaryBackground: _SwipeBackground(
        style: widget.swipeLeftStyle,
        isLeading: false,
        borderRadius: widget.borderRadius,
        progress: _progress,
        disableAnimations: disableAnimations,
      ),
      confirmDismiss: (direction) async {
        HapticFeedback.mediumImpact();
        if (direction == DismissDirection.startToEnd &&
            widget.onSwipeRight != null) {
          await widget.onSwipeRight!();
          return false;
        }
        if (direction == DismissDirection.endToStart &&
            widget.confirmSwipeLeft != null) {
          return await widget.confirmSwipeLeft!();
        }
        return direction == DismissDirection.endToStart;
      },
      onDismissed: (direction) {
        if (direction == DismissDirection.endToStart) {
          widget.onSwipeLeft();
        }
      },
      child: widget.child,
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  final SwipeActionStyle style;
  final bool isLeading;
  final double borderRadius;
  final double progress;
  final bool disableAnimations;

  const _SwipeBackground({
    required this.style,
    required this.isLeading,
    required this.borderRadius,
    required this.progress,
    required this.disableAnimations,
  });

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final foreground = style.color;
    final scale = disableAnimations
        ? 1.0
        : (0.82 + (progress.clamp(0.0, 0.45) / 0.45) * 0.24).clamp(0.82, 1.06);

    return Semantics(
      label: style.label.isNotEmpty ? style.label : null,
      child: Container(
        decoration: BoxDecoration(
          color: style.color.withValues(alpha: isLight ? 0.13 : 0.18),
          borderRadius: borderRadius > 0
              ? BorderRadius.circular(borderRadius)
              : BorderRadius.zero,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        alignment: isLeading ? Alignment.centerLeft : Alignment.centerRight,
        child: Transform.scale(
          scale: scale,
          child: Icon(style.icon, color: foreground, size: 21),
        ),
      ),
    );
  }
}

/// Displays a floating 4-second snackbar with an Undo action.
void showUndoSnackBar({
  required BuildContext context,
  required String message,
  required FutureOr<void> Function() onUndo,
  Color color = AppColors.semanticSageLight,
  IconData icon = Icons.check_circle_outline_rounded,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final undoLabel = context.l10n.tr('undo');

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        persist: false,
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.adaptive(
          context,
          dark: AppColors.darkCardElevated,
          light: AppColors.lightTextPrimary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        content: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.darkTextPrimary,
                ),
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: undoLabel,
          textColor: color,
          onPressed: () {
            HapticFeedback.selectionClick();
            onUndo();
          },
        ),
      ),
    );
}
