import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/countdown_timer.dart';
import '../../providers/alarm_provider.dart';
import '../../providers/before_you_go_provider.dart';
import '../../providers/timer_provider.dart';
import '../screens/alarms/active_alarm_screen.dart';
import '../screens/nest/bird_house_shared.dart';
import '../screens/scout/departure_check_in_screen.dart';
import '../screens/timers/timers_screen.dart';
import 'roo_bedside_gesture_orb.dart';

/// Global root overlay mounted inside `MaterialApp.builder` so:
/// 1. Ringing alarms (`AlarmProvider.ringingAlarm`) and completed custom timers
///    (`TimerProvider.ringingTimer`) immediately cover **all** routes (including
///    pushed inner screens, Test Ring, background wake, and cold boot) with
///    zero duplicate route pushes and strict hardware/edge-back blocking.
/// 2. Running Pomodoro or Custom Timers surface a compact, draggable, safe-inset
///    timer chip (`~84×34dp`) that snaps horizontally away from screen edges and
///    auto-hides on excluded screens or when paused/stopped/dismissed.
class NestinRootOverlay extends StatefulWidget {
  final Widget child;
  final GlobalKey<NavigatorState>? rootNavigatorKey;
  final bool suppressTimerChip;

  const NestinRootOverlay({
    super.key,
    required this.child,
    this.rootNavigatorKey,
    this.suppressTimerChip = false,
  });

  @override
  State<NestinRootOverlay> createState() => _NestinRootOverlayState();
}

class _NestinRootOverlayState extends State<NestinRootOverlay>
    with WidgetsBindingObserver {
  bool _isRinging = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Future<bool> didPopRoute() async {
    // Intercept hardware / edge-back system route pops whenever an alarm or
    // custom timer alert is actively ringing so underlying routes never pop
    // and the wake-up lock can never be bypassed.
    if (_isRinging) {
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final alarmProvider = tryWatchProvider<AlarmProvider>(context);
    final timerProvider = tryWatchProvider<TimerProvider>(context);
    final bygProvider = tryWatchProvider<BeforeYouGoProvider>(context);

    final ringingAlarm = alarmProvider?.ringingAlarm;
    final ringingTimer =
        ringingAlarm == null ? timerProvider?.ringingTimer : null;
    final activeCheckIn = (ringingAlarm == null && ringingTimer == null)
        ? bygProvider?.activeCheckInEvent
        : null;
    final isRinging = ringingAlarm != null || ringingTimer != null;
    _isRinging = isRinging;
    final showMiniPill =
        !widget.suppressTimerChip &&
        !isRinging &&
        activeCheckIn == null &&
        (timerProvider?.shouldShowFloatingMiniPill ?? false);

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (showMiniPill && timerProvider != null)
          _DraggableFloatingTimerChip(
            timerProvider: timerProvider,
            rootNavigatorKey: widget.rootNavigatorKey,
          ),
        if (activeCheckIn != null)
          Positioned.fill(
            key: const Key('nestin_root_departure_checkin_overlay'),
            child: DepartureCheckInScreen(
              event: activeCheckIn,
              isRootOverlay: true,
            ),
          ),
        if (isRinging)
          Positioned.fill(
            key: const Key('nestin_root_ringing_overlay'),
            child: HeroControllerScope.none(
              child: Navigator(
                pages: [
                  if (ringingAlarm != null)
                    MaterialPage<void>(
                      key: ValueKey('root_alarm_${ringingAlarm.id}'),
                      child: ActiveAlarmScreen(
                        alarm: ringingAlarm,
                        autoOpenChallenge:
                            alarmProvider?.pendingForceChallengeModal ?? false,
                      ),
                    )
                  else if (ringingTimer != null)
                    MaterialPage<void>(
                      key: ValueKey('root_timer_${ringingTimer.id}'),
                      child: ActiveTimerAlertScreen(timer: ringingTimer),
                    ),
                ],
                onDidRemovePage: (_) {},
              ),
            ),
          ),
      ],
    );
  }
}

/// Calm bedside dark full-screen alert (`#101012`) when a Custom Timer reaches
/// `00:00`, sharing the centered [RooBedsideGestureOrb] (**Drag Up: Stop** /
/// **Drag Left-Right: +1 min**) and blocking back-gesture bypasses.
class ActiveTimerAlertScreen extends StatelessWidget {
  final CountdownTimer timer;

  const ActiveTimerAlertScreen({
    super.key,
    required this.timer,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final timerProvider = tryReadProvider<TimerProvider>(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {},
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          key: const Key('active_timer_alert_screen'),
          backgroundColor: AppColors.bedsideBg,
          body: SafeArea(
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Subtle non-strobing ambient coral radial glow
                Align(
                  alignment: const Alignment(0, -0.25),
                  child: IgnorePointer(
                    child: Container(
                      width: 280,
                      height: 280,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.rooLight.withValues(alpha: 0.14),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                  child: Column(
                    children: [
                      const Spacer(flex: 2),
                      SizedBox(
                        width: 68,
                        height: 68,
                        child: Image.asset(
                          'assets/mascots/sprites/roo/alarm.png',
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.timer_outlined,
                            color: AppColors.rooLight,
                            size: 36,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        '00:00',
                        style: TextStyle(
                          fontSize: 60,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -1.8,
                          height: 1.0,
                          color: AppColors.darkTextPrimary,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        timer.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppColors.darkTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        timer.formattedTotal(),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.darkTextSecondary,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const Spacer(flex: 3),
                      RooBedsideGestureOrb(
                        orbKey: const Key('active_timer_gesture_orb'),
                        fallbackPrimaryKey:
                            const Key('active_timer_stop_fallback_btn'),
                        fallbackSecondaryKey:
                            const Key('active_timer_add1m_fallback_btn'),
                        orbIcon: Icons.stop_rounded,
                        upCaption: l10n.tr('roo_orb_slide_up_stop'),
                        horizontalCueLabel: l10n.tr('roo_timer_add_1m'),
                        onSlideUp: () =>
                            timerProvider?.stopRingingTimer(timer.id),
                        onSlideHorizontal: () =>
                            timerProvider?.addOneMinuteToTimer(timer.id),
                      ),
                      const SizedBox(height: 12),
                    ],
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

class _DraggableFloatingTimerChip extends StatefulWidget {
  final TimerProvider timerProvider;
  final GlobalKey<NavigatorState>? rootNavigatorKey;

  const _DraggableFloatingTimerChip({
    required this.timerProvider,
    required this.rootNavigatorKey,
  });

  @override
  State<_DraggableFloatingTimerChip> createState() =>
      _DraggableFloatingTimerChipState();
}

class _DraggableFloatingTimerChipState
    extends State<_DraggableFloatingTimerChip>
    with SingleTickerProviderStateMixin {
  static const double _defaultChipWidth = 84.0;
  static const double _chipHeight = 34.0;
  static const double _minEdgeInset = 12.0;

  final GlobalKey _chipMeasureKey = GlobalKey();
  late final AnimationController _pulseCtrl;

  bool _snapToRight = true;
  double? _restingTop;
  bool _isDragging = false;
  bool _isHoveringHide = false;
  double _dragLeft = 0.0;
  double _dragTop = 0.0;
  double? _measuredWidth;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.maybeDisableAnimationsOf(context) != true) {
        _pulseCtrl.repeat(reverse: true);
      }
      _syncMeasuredWidth();
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _syncMeasuredWidth() {
    final box =
        _chipMeasureKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final w = box.size.width;
      if ((w - (_measuredWidth ?? _defaultChipWidth)).abs() > 0.5) {
        setState(() => _measuredWidth = w);
      }
    }
  }

  void _openActiveTimerScreen(bool isPomodoro, CountdownTimer? customTimer) {
    HapticFeedback.selectionClick();
    final nav = widget.rootNavigatorKey?.currentState;
    if (nav == null) return;
    if (isPomodoro) {
      if (widget.timerProvider.isTimersScreenMounted) {
        widget.timerProvider.updateTimersScreenVisibility(
          isMounted: true,
          tabSegment: 0,
        );
      } else {
        nav.push(
          MaterialPageRoute<void>(
            builder: (_) => const TimersScreen(initialSegment: 0),
          ),
        );
      }
    } else if (customTimer != null) {
      widget.timerProvider.focusCustomTimer(customTimer.id);
      if (widget.timerProvider.isTimersScreenMounted) {
        widget.timerProvider.updateTimersScreenVisibility(
          isMounted: true,
          tabSegment: 1,
        );
      } else {
        nav.push(
          MaterialPageRoute<void>(
            builder: (_) => const TimersScreen(initialSegment: 1),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) == true;
    final padding = MediaQuery.paddingOf(context);
    final gestureInsets = MediaQuery.systemGestureInsetsOf(context);
    final l10n = context.l10n;

    final isPomodoro =
        widget.timerProvider.isPomodoroRunning &&
        !widget.timerProvider.isPomodoroPaused;
    final tickingTimers = widget.timerProvider.activeTickingTimers;
    final customTimer = !isPomodoro && tickingTimers.isNotEmpty
        ? tickingTimers.first
        : null;
    if (!isPomodoro && customTimer == null) {
      return const SizedBox.shrink();
    }

    final timeStr = isPomodoro
        ? widget.timerProvider.formattedPomodoroRemaining()
        : customTimer!.formattedRemaining();

    // Adaptive Warm Sanctuary styling
    final pillColor = isDark ? const Color(0xFF2A2927) : Colors.white;
    final inkColor = isDark
        ? const Color(0xFFF2EFEA)
        : const Color(0xFF232220);
    final dotColor = isDark
        ? const Color(0xFFE07D69)
        : const Color(0xFFC96855);

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenW = constraints.maxWidth;
        final screenH = constraints.maxHeight;
        final chipW = _measuredWidth ?? _defaultChipWidth;

        final leftSafe = math.max(
          _minEdgeInset,
          math.max(gestureInsets.left, padding.left) + 4.0,
        );
        final rightSafe = math.max(
          _minEdgeInset,
          math.max(gestureInsets.right, padding.right) + 4.0,
        );

        final minTop = padding.top + 56.0;
        final maxTop = math.max(
          minTop,
          screenH - padding.bottom - 94.0 - _chipHeight,
        );
        final defaultTop = (padding.top + 72.0).clamp(minTop, maxTop);
        final resolvedTop = (_restingTop ?? defaultTop).clamp(minTop, maxTop);
        final snappedLeft = _snapToRight
            ? math.max(leftSafe, screenW - rightSafe - chipW)
            : math.min(leftSafe, math.max(0.0, screenW - chipW - rightSafe));

        final activeLeft = _isDragging ? _dragLeft : snappedLeft;
        final activeTop = _isDragging ? _dragTop : resolvedTop;

        final hideBottom = padding.bottom + 94.0;
        final hideCenterX = screenW / 2;
        final hideCenterY = screenH - hideBottom - 20.0;

        return Stack(
          fit: StackFit.expand,
          children: [
            if (_isDragging)
              Positioned(
                bottom: hideBottom,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: AnimatedContainer(
                      key: const Key('nestin_timer_chip_hide_target'),
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 140),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: (_isHoveringHide
                                ? AppColors.rooAdaptive(context)
                                : (isDark
                                    ? const Color(0xFF2A2927)
                                    : const Color(0xFF232220)))
                            .withValues(alpha: _isHoveringHide ? 0.92 : 0.72),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.visibility_off_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.tr('hide'),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            AnimatedPositioned(
              duration: (disableAnimations || _isDragging)
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              left: activeLeft,
              top: activeTop,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _openActiveTimerScreen(isPomodoro, customTimer),
                onLongPress: () {
                  HapticFeedback.mediumImpact();
                  widget.timerProvider.dismissFloatingTimerChipForRun();
                },
                onPanStart: (_) {
                  _syncMeasuredWidth();
                  setState(() {
                    _isDragging = true;
                    _isHoveringHide = false;
                    _dragLeft = snappedLeft;
                    _dragTop = resolvedTop;
                  });
                },
                onPanUpdate: (details) {
                  final maxDragLeft = math.max(4.0, screenW - chipW - 4.0);
                  final maxDragTop = math.max(
                    minTop,
                    screenH - padding.bottom - _chipHeight - 12.0,
                  );
                  final nextLeft = (_dragLeft + details.delta.dx).clamp(
                    4.0,
                    maxDragLeft,
                  );
                  final nextTop = (_dragTop + details.delta.dy).clamp(
                    minTop,
                    maxDragTop,
                  );
                  final chipCx = nextLeft + chipW / 2;
                  final chipCy = nextTop + _chipHeight / 2;
                  final hoveringHide =
                      (chipCx - hideCenterX).abs() <= 72.0 &&
                      (chipCy - hideCenterY).abs() <= 44.0;
                  setState(() {
                    _dragLeft = nextLeft;
                    _dragTop = nextTop;
                    _isHoveringHide = hoveringHide;
                  });
                },
                onPanEnd: (_) {
                  if (_isHoveringHide) {
                    HapticFeedback.mediumImpact();
                    setState(() {
                      _isDragging = false;
                      _isHoveringHide = false;
                    });
                    widget.timerProvider.dismissFloatingTimerChipForRun();
                    return;
                  }
                  final chipCx = _dragLeft + chipW / 2;
                  HapticFeedback.selectionClick();
                  setState(() {
                    _snapToRight = chipCx >= (screenW / 2);
                    _restingTop = _dragTop.clamp(minTop, maxTop);
                    _isDragging = false;
                    _isHoveringHide = false;
                  });
                },
                onPanCancel: () {
                  setState(() {
                    _isDragging = false;
                    _isHoveringHide = false;
                  });
                },
                child: KeyedSubtree(
                  key: _chipMeasureKey,
                  child: AnimatedContainer(
                    key: const Key('nestin_floating_mini_timer_pill'),
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 120),
                    constraints: const BoxConstraints(
                      minWidth: 76,
                      minHeight: _chipHeight,
                      maxHeight: _chipHeight,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    decoration: BoxDecoration(
                      color: pillColor,
                    borderRadius: BorderRadius.circular(999),
                    border: isDark
                        ? Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                            width: 1,
                          )
                        : null,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.22 : 0.08,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FadeTransition(
                        opacity: disableAnimations
                            ? const AlwaysStoppedAnimation<double>(1.0)
                            : Tween<double>(
                                begin: 0.55,
                                end: 1.0,
                              ).animate(_pulseCtrl),
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: dotColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        timeStr,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: inkColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
