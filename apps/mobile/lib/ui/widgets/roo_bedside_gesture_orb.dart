import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Tactile centered coral Gesture Orb (`74dp`) shared by [ActiveAlarmScreen]
/// and [ActiveTimerAlertScreen].
///
/// - **Drag Up:** Smooth upward travel + fill highlight + haptic snap ->
///   triggers [onSlideUp] (Dismiss / Challenge Gate / Stop).
/// - **Drag Left or Right** (when [onSlideHorizontal] != null): Smooth
///   horizontal travel + side cues (`← Snooze Xm` / `Snooze Xm →` or `+1m`) +
///   haptic snap -> triggers [onSlideHorizontal]; springs smoothly back if
///   released early.
/// - **Reduced-Motion Fallback:** When `MediaQuery.maybeDisableAnimationsOf`
///   is `true`, renders accessible `>= 48dp` tap triggers instead of drag-only
///   controls.
class RooBedsideGestureOrb extends StatefulWidget {
  final String upCaption;
  final String? horizontalCueLabel;
  final VoidCallback onSlideUp;
  final VoidCallback? onSlideHorizontal;
  final IconData orbIcon;
  final Key? orbKey;
  final Key? fallbackPrimaryKey;
  final Key? fallbackSecondaryKey;

  const RooBedsideGestureOrb({
    super.key,
    required this.upCaption,
    required this.onSlideUp,
    this.horizontalCueLabel,
    this.onSlideHorizontal,
    this.orbIcon = Icons.keyboard_arrow_up_rounded,
    this.orbKey,
    this.fallbackPrimaryKey,
    this.fallbackSecondaryKey,
  });

  @override
  State<RooBedsideGestureOrb> createState() => _RooBedsideGestureOrbState();
}

class _RooBedsideGestureOrbState extends State<RooBedsideGestureOrb> {
  static const double _orbSize = 74.0;
  static const double _upThreshold = 68.0;
  static const double _horizontalThreshold = 74.0;

  Offset _dragOffset = Offset.zero;
  bool _isDragging = false;
  bool _triggeredThisDrag = false;

  void _resetDrag() {
    if (!mounted) return;
    setState(() {
      _isDragging = false;
      _triggeredThisDrag = false;
      _dragOffset = Offset.zero;
    });
  }

  void _handlePanStart(DragStartDetails _) {
    setState(() {
      _isDragging = true;
      _triggeredThisDrag = false;
    });
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    if (_triggeredThisDrag) return;
    final nextDx = widget.onSlideHorizontal != null
        ? (_dragOffset.dx + details.delta.dx).clamp(-104.0, 104.0)
        : 0.0;
    final nextDy = (_dragOffset.dy + details.delta.dy).clamp(-96.0, 12.0);

    setState(() {
      _dragOffset = Offset(nextDx, nextDy);
    });

    if (-nextDy >= _upThreshold && nextDy.abs() >= nextDx.abs()) {
      _triggeredThisDrag = true;
      HapticFeedback.heavyImpact();
      final cb = widget.onSlideUp;
      _resetDrag();
      cb();
      return;
    }

    if (widget.onSlideHorizontal != null &&
        nextDx.abs() >= _horizontalThreshold &&
        nextDx.abs() > nextDy.abs()) {
      _triggeredThisDrag = true;
      HapticFeedback.mediumImpact();
      final cb = widget.onSlideHorizontal!;
      _resetDrag();
      cb();
    }
  }

  void _handlePanEnd(DragEndDetails _) {
    if (!_triggeredThisDrag) {
      HapticFeedback.selectionClick();
    }
    _resetDrag();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (disableAnimations) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 44),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: widget.fallbackPrimaryKey,
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  widget.onSlideUp();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.rooLight,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  widget.upCaption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (widget.onSlideHorizontal != null &&
                widget.horizontalCueLabel != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  key: widget.fallbackSecondaryKey,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    widget.onSlideHorizontal!();
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.darkTextSecondary,
                    minimumSize: const Size.fromHeight(48),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    widget.horizontalCueLabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    final upProgress = (-_dragOffset.dy / _upThreshold).clamp(0.0, 1.0);
    final horizProgress =
        (_dragOffset.dx.abs() / _horizontalThreshold).clamp(0.0, 1.0);
    final canSnooze =
        widget.onSlideHorizontal != null && widget.horizontalCueLabel != null;

    // Strict >= 40dp horizontal inset keeps gestures clear of Android edge-back zones.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 44),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.keyboard_arrow_up_rounded,
            size: 20,
            color: Color.lerp(
              AppColors.darkTextMuted,
              AppColors.rooLight,
              upProgress,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.upCaption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Color.lerp(
                AppColors.darkTextSecondary,
                AppColors.darkTextPrimary,
                upProgress,
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 92,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                if (canSnooze)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Opacity(
                          opacity: (_dragOffset.dx < 0
                                  ? 0.55 + 0.45 * horizProgress
                                  : 0.48)
                              .clamp(0.0, 1.0),
                          child: Text(
                            '← ${widget.horizontalCueLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w400,
                              color: AppColors.darkTextSecondary,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: _orbSize + 24),
                      Flexible(
                        child: Opacity(
                          opacity: (_dragOffset.dx > 0
                                  ? 0.55 + 0.45 * horizProgress
                                  : 0.48)
                              .clamp(0.0, 1.0),
                          child: Text(
                            '${widget.horizontalCueLabel} →',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w400,
                              color: AppColors.darkTextSecondary,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                Semantics(
                  button: true,
                  label: widget.upCaption,
                  child: GestureDetector(
                    key: widget.orbKey,
                    behavior: HitTestBehavior.opaque,
                    onPanStart: _handlePanStart,
                    onPanUpdate: _handlePanUpdate,
                    onPanEnd: _handlePanEnd,
                    onPanCancel: _resetDrag,
                    child: AnimatedContainer(
                      duration: _isDragging
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      curve: Curves.easeOutBack,
                      transform: Matrix4.translationValues(
                        _dragOffset.dx,
                        _dragOffset.dy,
                        0,
                      ),
                      width: _orbSize,
                      height: _orbSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color.lerp(
                          AppColors.rooLight,
                          Colors.white,
                          upProgress * 0.16,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.rooLight.withValues(
                              alpha: 0.24 + (upProgress * 0.20),
                            ),
                            blurRadius: 22 + (upProgress * 10),
                            spreadRadius: upProgress * 2,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          widget.orbIcon,
                          size: 30,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
