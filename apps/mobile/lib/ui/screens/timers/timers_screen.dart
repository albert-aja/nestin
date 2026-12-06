import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/countdown_timer.dart';
import '../../../data/services/ambient_sound_service.dart';
import '../../../providers/timer_provider.dart';
import '../../widgets/sanctuary_roo_controls.dart';
import '../../widgets/swipe_action_card.dart';
import 'pomodoro_view.dart';

class TimersScreen extends StatefulWidget {
  final int initialSubTabIndex;
  final int? initialSegment;

  const TimersScreen({
    super.key,
    this.initialSubTabIndex = 0,
    this.initialSegment,
  });

  @override
  State<TimersScreen> createState() => _TimersScreenState();
}

class _TimersScreenState extends State<TimersScreen> {
  late int _segmentIndex; // 0 = Pomodoro, 1 = Timers
  TimerProvider? _timerProvider;

  @override
  void initState() {
    super.initState();
    _segmentIndex =
        (widget.initialSegment ?? widget.initialSubTabIndex).clamp(0, 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _timerProvider = Provider.of<TimerProvider>(context, listen: false);
      _timerProvider?.updateTimersScreenVisibility(
        isMounted: true,
        tabSegment: _segmentIndex,
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timerProvider = Provider.of<TimerProvider>(context, listen: false);
  }

  @override
  void dispose() {
    final tp = _timerProvider;
    if (tp != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        tp.updateTimersScreenVisibility(isMounted: false);
      });
    }
    super.dispose();
  }

  void _selectSegment(int idx, TimerProvider provider) {
    final clamped = idx.clamp(0, 1);
    if (_segmentIndex == clamped) return;
    HapticFeedback.selectionClick();
    setState(() => _segmentIndex = clamped);
    provider.updateTimersScreenVisibility(
      isMounted: true,
      tabSegment: clamped,
    );
  }

  void _showRollingNewTimerSheet(BuildContext context, TimerProvider provider) {
    int hours = 0;
    int minutes = 5;
    int seconds = 0;
    final labelCtrl = TextEditingController();
    final hrCtrl = FixedExtentScrollController(initialItem: hours);
    final minCtrl = FixedExtentScrollController(initialItem: minutes);
    final secCtrl = FixedExtentScrollController(initialItem: seconds);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final l10n = sheetCtx.l10n;
            final coral = AppColors.rooAdaptive(sheetCtx);
            final textPrimary = AppColors.textPrimary(sheetCtx);
            final textMuted = AppColors.textMuted(sheetCtx);

            void jumpToPreset(int totalSecs, String presetLabel) {
              HapticFeedback.selectionClick();
              final h = totalSecs ~/ 3600;
              final m = (totalSecs % 3600) ~/ 60;
              final s = totalSecs % 60;
              setSheetState(() {
                hours = h;
                minutes = m;
                seconds = s;
                labelCtrl.text = presetLabel;
              });
              hrCtrl.jumpToItem(h);
              minCtrl.jumpToItem(m);
              secCtrl.jumpToItem(s);
            }

            Widget buildWheelCol({
              required FixedExtentScrollController controller,
              required int count,
              required int currentVal,
              required String unit,
              required ValueChanged<int> onSelected,
            }) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    unit,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                      color: textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 68,
                    height: 136,
                    child: ListWheelScrollView.useDelegate(
                      controller: controller,
                      itemExtent: 42,
                      perspective: 0.003,
                      diameterRatio: 1.5,
                      physics: const FixedExtentScrollPhysics(),
                      onSelectedItemChanged: (idx) {
                        HapticFeedback.selectionClick();
                        onSelected(idx);
                      },
                      childDelegate: ListWheelChildBuilderDelegate(
                        childCount: count,
                        builder: (_, idx) {
                          final active = idx == currentVal;
                          return Center(
                            child: Text(
                              idx.toString().padLeft(2, '0'),
                              style: TextStyle(
                                fontSize: active ? 32 : 19,
                                fontWeight: active
                                    ? FontWeight.w500
                                    : FontWeight.w400,
                                color: active
                                    ? textPrimary
                                    : textMuted.withValues(alpha: 0.48),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              );
            }

            return Container(
              key: const Key('new_timer_rolling_sheet'),
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.viewInsetsOf(sheetCtx).bottom + 22,
              ),
              decoration: BoxDecoration(
                color: AppColors.sheetSurface(sheetCtx),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: AppColors.scrimHandle(sheetCtx),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.tr('roo_new_timer_title'),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                          ),
                          TextButton(
                            key: const Key('new_timer_start_btn'),
                            onPressed: () async {
                              final total =
                                  (hours * 3600) + (minutes * 60) + seconds;
                              if (total <= 0) return;
                              final lbl = labelCtrl.text.trim().isEmpty
                                  ? l10n.tr('roo_timer_default_label')
                                  : labelCtrl.text.trim();
                              final added = await provider.addTimer(lbl, total);
                              await provider.startTimer(
                                added.id,
                                openFullScreen: true,
                              );
                              if (sheetCtx.mounted) {
                                Navigator.of(sheetCtx).pop();
                              }
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: coral,
                              minimumSize: const Size(48, 44),
                            ),
                            child: Text(
                              l10n.tr('start'),
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: coral,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Bare Rolling Scroll-Wheel Picker (HR : MIN : SEC)
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          IgnorePointer(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 18),
                              child: SizedBox(
                                height: 42,
                                child: const Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    OpenCanvasHairline(
                                      indent: 24,
                                      endIndent: 24,
                                    ),
                                    OpenCanvasHairline(
                                      indent: 24,
                                      endIndent: 24,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              buildWheelCol(
                                controller: hrCtrl,
                                count: 24,
                                currentVal: hours,
                                unit: l10n.tr('roo_unit_hr'),
                                onSelected: (v) =>
                                    setSheetState(() => hours = v),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 18,
                                  left: 4,
                                  right: 4,
                                ),
                                child: Text(
                                  ':',
                                  style: TextStyle(
                                    fontSize: 26,
                                    color: textMuted,
                                  ),
                                ),
                              ),
                              buildWheelCol(
                                controller: minCtrl,
                                count: 60,
                                currentVal: minutes,
                                unit: l10n.tr('roo_unit_min'),
                                onSelected: (v) =>
                                    setSheetState(() => minutes = v),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 18,
                                  left: 4,
                                  right: 4,
                                ),
                                child: Text(
                                  ':',
                                  style: TextStyle(
                                    fontSize: 26,
                                    color: textMuted,
                                  ),
                                ),
                              ),
                              buildWheelCol(
                                controller: secCtrl,
                                count: 60,
                                currentVal: seconds,
                                unit: l10n.tr('roo_unit_sec'),
                                onSelected: (v) =>
                                    setSheetState(() => seconds = v),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Optional preset chips tucked cleanly inside sheet
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          for (final preset in [
                            (60, l10n.tr('roo_preset_1m_tea')),
                            (180, l10n.tr('roo_preset_3m_eggs')),
                            (300, l10n.tr('roo_preset_5m_rest')),
                            (600, l10n.tr('roo_preset_10m_break')),
                            (900, '15m'),
                          ])
                            ActionChip(
                              label: Text(
                                preset.$2,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: textPrimary,
                                ),
                              ),
                              backgroundColor:
                                  AppColors.inactiveIconFill(sheetCtx),
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                              onPressed: () =>
                                  jumpToPreset(preset.$1, preset.$2),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: labelCtrl,
                        style: const TextStyle(fontSize: 13.5),
                        decoration: InputDecoration(
                          labelText: l10n.tr('roo_row_label'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final timerProvider = Provider.of<TimerProvider>(context);
    final canvasBg = AppColors.openCanvas(context);
    final coral = AppColors.rooAdaptive(context);
    final isEmbeddedInHub = DefaultTabController.maybeOf(context) != null;

    // Sync active segment from external rebuilds if changed via floating pill
    if (timerProvider.isTimersScreenMounted &&
        timerProvider.activeTimersTabSegment != _segmentIndex) {
      _segmentIndex = timerProvider.activeTimersTabSegment;
    }

    final focusedCustom =
        _segmentIndex == 1 ? timerProvider.focusedCustomTimer : null;

    if (focusedCustom != null) {
      return _buildFullScreenCustomTimerView(
        context,
        l10n: l10n,
        timer: focusedCustom,
        provider: timerProvider,
        canvasBg: canvasBg,
        coral: coral,
      );
    }

    final soundActive =
        timerProvider.selectedAmbientSound != AmbientSoundType.none;

    return Scaffold(
      key: const Key('timers_screen'),
      backgroundColor: canvasBg,
      appBar: AppBar(
        backgroundColor: canvasBg,
        automaticallyImplyLeading: !isEmbeddedInHub,
        centerTitle: true,
        title: _buildCompactTopSwitcher(context, l10n, timerProvider, coral),
        actions: [
          if (_segmentIndex == 0)
            IconButton(
              key: const Key('pomodoro_top_sound_btn'),
              tooltip: l10n.tr('roo_pomodoro_ambient_title'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(
                Icons.graphic_eq_rounded,
                size: 21,
                color: soundActive ? coral : AppColors.textPrimary(context),
              ),
              onPressed: () => PomodoroView.showAmbientSoundSheet(context),
            )
          else
            OpenCanvasTopAddButton(
              buttonKey: const Key('timers_top_add_btn'),
              tooltip: l10n.tr('roo_new_timer_title'),
              onPressed: () => _showRollingNewTimerSheet(context, timerProvider),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: _segmentIndex == 0
          ? const PomodoroView()
          : _buildOpenCustomTimersCanvas(context, l10n, timerProvider, coral),
    );
  }

  Widget _buildCompactTopSwitcher(
    BuildContext context,
    AppLocalizations l10n,
    TimerProvider provider,
    Color coral,
  ) {
    final isDark = AppColors.isDark(context);
    final items = [
      l10n.tr('roo_switcher_pomodoro'),
      l10n.tr('roo_switcher_timers'),
    ];

    return Container(
      key: const Key('timers_top_switcher'),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightRecessed,
        borderRadius: BorderRadius.circular(999),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(items.length, (i) {
          final selected = _segmentIndex == i;
          return InkWell(
            key: Key('timers_segment_$i'),
            onTap: () => _selectSegment(i, provider),
            borderRadius: BorderRadius.circular(999),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 34),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? (isDark
                          ? AppColors.darkCardElevated
                          : AppColors.lightCanvas)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  items[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected
                        ? AppColors.textPrimary(context)
                        : AppColors.textMuted(context),
                  ),
                ),
              ),
            ),
          );
        }),
        ),
      ),
    );
  }

  Widget _buildOpenCustomTimersCanvas(
    BuildContext context,
    AppLocalizations l10n,
    TimerProvider provider,
    Color coral,
  ) {
    final timers = provider.timers;
    final quickPresets = <(String, int)>[
      (l10n.tr('roo_preset_1m_tea'), 60),
      (l10n.tr('roo_preset_3m_eggs'), 180),
      (l10n.tr('roo_preset_5m_rest'), 300),
      (l10n.tr('roo_preset_10m_break'), 600),
    ];

    return ListView(
      padding: const EdgeInsets.only(top: 6, bottom: 36),
      children: [
        // 1-Tap Quick Start Strip (immediately starts & opens Full-Screen Active Timer View)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
          child: Text(
            l10n.tr('roo_quick_start_section').toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.7,
              color: AppColors.textMuted(context),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
          child: Row(
            children: [
              for (var i = 0; i < quickPresets.length; i++) ...[
                InkWell(
                  key: Key('quick_start_preset_$i'),
                  borderRadius: BorderRadius.circular(999),
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    provider.quickStartPresetTimer(
                      quickPresets[i].$1,
                      quickPresets[i].$2,
                    );
                  },
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.inactiveIconFill(context),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      quickPresets[i].$1,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary(context),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                if (i < quickPresets.length - 1) const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const OpenCanvasHairline(),

        // Cardless Saved Timer List (strictly ONE Play/Pause button per row)
        if (timers.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 56),
            child: Column(
              children: [
                Icon(
                  Icons.timer_off_outlined,
                  size: 40,
                  color: AppColors.textMuted(context),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.tr('roo_no_saved_timers'),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ],
            ),
          )
        else
          for (final timer in timers)
            _buildOpenTimerRow(context, l10n, timer, provider, coral),
      ],
    );
  }

  Widget _buildOpenTimerRow(
    BuildContext context,
    AppLocalizations l10n,
    CountdownTimer timer,
    TimerProvider provider,
    Color coral,
  ) {
    final isActivelyTicking = timer.isRunning && !timer.isPaused;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SwipeActionCard.deleteOnly(
          key: ValueKey('timer_swipe_${timer.id}'),
          dismissKey: ValueKey('timer_dismiss_${timer.id}'),
          swipeLeftStyle: SwipeActionStyle(
            label: l10n.tr('delete'),
            icon: Icons.delete_outline_rounded,
            color: coral,
          ),
          onSwipeLeft: () async {
            final snapshot = timer;
            final idx = provider.indexOfTimer(timer.id);
            await provider.deleteTimer(timer.id);
            if (!context.mounted) return;
            showUndoSnackBar(
              context: context,
              message: l10n.tr('roo_p5_toast_deleted', {'title': snapshot.label}),
              color: coral,
              icon: Icons.delete_outline_rounded,
              onUndo: () => provider.restoreTimer(snapshot, index: idx),
            );
          },
          child: InkWell(
            key: Key('timer_row_${timer.id}'),
            onTap: () {
              HapticFeedback.selectionClick();
              provider.focusCustomTimer(timer.id);
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          timer.formattedRemaining(),
                          style: TextStyle(
                            fontSize: 28,
                            height: 1.06,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.7,
                            color: timer.isRunning
                                ? AppColors.textPrimary(context)
                                : AppColors.textSecondary(context),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${timer.label} · ${timer.formattedTotal()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: isActivelyTicking
                                ? coral
                                : AppColors.textMuted(context),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (timer.isRunning) ...[
                          const SizedBox(height: 8),
                          OpenCanvasSlimProgressBar(
                            progress: timer.progress,
                            activeColor: coral,
                            height: 2.5,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Strictly ONE Play/Pause control per row
                  Semantics(
                    button: true,
                    label: isActivelyTicking
                        ? l10n.tr('pause')
                        : l10n.tr('start'),
                    child: InkWell(
                      key: Key('timer_play_pause_${timer.id}'),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        if (!timer.isRunning) {
                          provider.startTimer(timer.id, openFullScreen: true);
                        } else if (timer.isPaused) {
                          provider.resumeTimer(timer.id);
                        } else {
                          provider.pauseTimer(timer.id);
                        }
                      },
                      borderRadius: BorderRadius.circular(999),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isActivelyTicking
                                  ? coral
                                  : coral.withValues(alpha: 0.13),
                            ),
                            child: Icon(
                              isActivelyTicking
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 21,
                              color: isActivelyTicking ? Colors.white : coral,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const OpenCanvasHairline(indent: 20),
      ],
    );
  }

  Widget _buildFullScreenCustomTimerView(
    BuildContext context, {
    required AppLocalizations l10n,
    required CountdownTimer timer,
    required TimerProvider provider,
    required Color canvasBg,
    required Color coral,
  }) {
    final isActivelyTicking = timer.isRunning && !timer.isPaused;
    final fractionRemaining = timer.totalSeconds > 0
        ? (timer.remainingSeconds / timer.totalSeconds).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      key: const Key('full_screen_custom_timer_view'),
      backgroundColor: canvasBg,
      appBar: AppBar(
        backgroundColor: canvasBg,
        leading: IconButton(
          key: const Key('custom_timer_minimize_btn'),
          tooltip: l10n.tr('minimize'),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 26),
          onPressed: () {
            HapticFeedback.selectionClick();
            provider.focusCustomTimer(null);
          },
        ),
        centerTitle: true,
        title: Text(
          timer.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            children: [
              const Spacer(flex: 2),
              SizedBox(
                width: 244,
                height: 244,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: fractionRemaining,
                      strokeWidth: 3.5,
                      backgroundColor: AppColors.trackSurface(context),
                      valueColor: AlwaysStoppedAnimation<Color>(coral),
                      strokeCap: StrokeCap.round,
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                timer.formattedRemaining(),
                                key: const Key(
                                  'active_custom_timer_countdown',
                                ),
                                style: TextStyle(
                                  fontSize: 56,
                                  height: 1.04,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: -1.6,
                                  color: AppColors.textPrimary(context),
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            timer.formattedTotal(),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textMuted(context),
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(flex: 3),

              // Controls: Reset · Pause/Resume · +1m
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    key: const Key('custom_timer_reset_btn'),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      provider.resetTimer(timer.id);
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary(context),
                      minimumSize: const Size(64, 48),
                    ),
                    child: Text(
                      l10n.tr('reset'),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 22),
                  Semantics(
                    button: true,
                    label: isActivelyTicking
                        ? l10n.tr('pause')
                        : l10n.tr('resume'),
                    child: InkWell(
                      key: const Key('custom_timer_main_play_pause_btn'),
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        if (!timer.isRunning) {
                          provider.startTimer(timer.id);
                        } else if (timer.isPaused) {
                          provider.resumeTimer(timer.id);
                        } else {
                          provider.pauseTimer(timer.id);
                        }
                      },
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: coral,
                        ),
                        child: Icon(
                          isActivelyTicking
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 30,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 22),
                  TextButton(
                    key: const Key('custom_timer_add_1m_btn'),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      provider.addOneMinuteToTimer(timer.id);
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: coral,
                      minimumSize: const Size(64, 48),
                    ),
                    child: Text(
                      l10n.tr('roo_timer_add_1m'),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: coral,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
