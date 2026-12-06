import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/focus_session_log.dart';
import '../../../data/services/ambient_sound_service.dart';
import '../../../providers/device_control_provider.dart';
import '../../../providers/timer_provider.dart';
import '../../widgets/sanctuary_roo_controls.dart';
import '../discipline/digital_discipline_screen.dart';
import '../nest/bird_house_shared.dart';

/// Full-Screen Open-Canvas Pomodoro Sanctuary (`Focus` | `Progress` | `Settings`).
class PomodoroView extends StatefulWidget {
  const PomodoroView({super.key});

  /// Calm Ambient Sound Bottom Sheet triggered from the top-right AppBar icon.
  static Future<void> showAmbientSoundSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.sheetSurface(context),
      builder: (sheetCtx) {
        return Consumer<TimerProvider>(
          builder: (ctx, provider, _) {
            final l10n = ctx.l10n;
            final coral = AppColors.rooAdaptive(ctx);

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.scrimHandle(ctx),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.tr('roo_pomodoro_ambient_title'),
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(ctx),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: TextButton.styleFrom(
                            foregroundColor: coral,
                            minimumSize: const Size(48, 42),
                          ),
                          child: Text(
                            l10n.tr('done'),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: coral,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (final type in AmbientSoundType.values) ...[
                      InkWell(
                        key: Key('pomodoro_ambient_row_${type.name}'),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          provider.setAmbientSound(type);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              Icon(
                                type.icon,
                                size: 19,
                                color: provider.selectedAmbientSound == type
                                    ? coral
                                    : AppColors.textMuted(ctx),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  type.localizedLabel(l10n),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight:
                                        provider.selectedAmbientSound == type
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                    color: provider.selectedAmbientSound == type
                                        ? coral
                                        : AppColors.textPrimary(ctx),
                                  ),
                                ),
                              ),
                              if (provider.selectedAmbientSound == type)
                                Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: coral,
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (type != AmbientSoundType.values.last)
                        const OpenCanvasHairline(indent: 31),
                    ],
                    if (provider.selectedAmbientSound !=
                        AmbientSoundType.none) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.volume_down_rounded,
                            size: 18,
                            color: AppColors.textSecondary(ctx),
                          ),
                          Expanded(
                            child: Slider(
                              value: provider.ambientVolume,
                              onChanged: provider.setAmbientVolume,
                              activeColor: coral,
                              inactiveColor: AppColors.trackSurface(ctx),
                            ),
                          ),
                          SizedBox(
                            width: 38,
                            child: Text(
                              '${(provider.ambientVolume * 100).round()}%',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary(ctx),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  State<PomodoroView> createState() => _PomodoroViewState();
}

class _PomodoroViewState extends State<PomodoroView> {
  /// 0 = Focus, 1 = Progress, 2 = Settings
  int _innerTab = 0;
  String? _expandedSettingKey;

  void _showTaskLabelSheet(BuildContext context, TimerProvider provider) {
    final l10n = context.l10n;
    final coral = AppColors.rooAdaptive(context);
    final controller = TextEditingController(text: provider.pomodoroTaskLabel);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheetSurface(context),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.tr('roo_pomodoro_task_label_title'),
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(ctx),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        provider.setPomodoroTaskLabel(controller.text);
                        Navigator.pop(ctx);
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: coral,
                        minimumSize: const Size(48, 44),
                      ),
                      child: Text(
                        l10n.tr('save'),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: coral,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: controller,
                  autofocus: true,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: l10n.tr('roo_pomodoro_task_label_hint'),
                  ),
                  onSubmitted: (val) {
                    provider.setPomodoroTaskLabel(val);
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final timerProvider = Provider.of<TimerProvider>(context);
    final dcProvider = tryWatchProvider<DeviceControlProvider>(context);
    final canvasBg = AppColors.openCanvas(context);

    return ColoredBox(
      color: canvasBg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: switch (_innerTab) {
              0 => _buildOpenFocusCanvas(context, l10n, timerProvider, dcProvider),
              1 => _buildProgressCanvas(context, l10n, timerProvider),
              _ => _buildSettingsCanvas(context, l10n, timerProvider),
            },
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: MediaQuery.paddingOf(context).bottom + 14,
            child: Center(
              child: _buildBottomThreePillSwitcher(context, l10n),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOpenFocusCanvas(
    BuildContext context,
    AppLocalizations l10n,
    TimerProvider provider,
    DeviceControlProvider? dc,
  ) {
    final coral = AppColors.rooAdaptive(context);
    final sage = AppColors.sageAdaptive(context);
    final isWork = provider.pomodoroPhase == FocusPhase.work;
    final phaseColor = isWork ? coral : sage;

    final String rooAsset;
    if (!isWork) {
      rooAsset = 'assets/mascots/sprites/roo/quiet_day.png';
    } else if (provider.isPomodoroRunning && !provider.isPomodoroPaused) {
      rooAsset = 'assets/mascots/sprites/roo/momentum.png';
    } else {
      rooAsset = 'assets/mascots/sprites/roo/planning.png';
    }

    final totalDots = provider.pomodoroSessionsPerRound.clamp(2, 8);

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 6, 22, 92),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  (constraints.maxHeight - 98).clamp(0.0, double.infinity),
            ),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Subtle top-left Focus Lock caption/pill
                  if (dc != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _buildFocusLockCaption(context, l10n, dc, coral),
                    ),
                  const Spacer(flex: 2),

                  // Open Roo companion stage (zero outer card border)
                  Center(
                    child: SizedBox(
                      key: const Key('pomodoro_roo_sprite'),
                      width: 112,
                      height: 112,
                      child: Image.asset(
                        rooAsset,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Icon(
                          isWork ? Icons.timer_outlined : Icons.coffee_outlined,
                          size: 48,
                          color: phaseColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Huge crisp tabular countdown (60sp)
                  Center(
                    child: Text(
                      provider.formattedPomodoroRemaining(),
                      key: const Key('pomodoro_countdown_text'),
                      style: TextStyle(
                        fontSize: 60,
                        height: 1.04,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -1.8,
                        color: AppColors.textPrimary(context),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Minimalist cycle progress dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(totalDots, (index) {
                      final cycleNum = index + 1;
                      final filled = cycleNum <= provider.pomodoroCycle;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: filled ? phaseColor : Colors.transparent,
                          border: Border.all(
                            color: filled
                                ? phaseColor
                                : AppColors.textMuted(context)
                                    .withValues(alpha: 0.45),
                            width: 1.3,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 14),

                  // Quiet tappable task label
                  Center(
                    child: InkWell(
                      key: const Key('pomodoro_task_label_btn'),
                      onTap: () => _showTaskLabelSheet(context, provider),
                      borderRadius: BorderRadius.circular(999),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 40),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  isWork
                                      ? provider.pomodoroTaskLabel
                                      : (provider.pomodoroPhase ==
                                              FocusPhase.shortBreak
                                          ? l10n.tr('roo_pomodoro_short_break')
                                          : l10n.tr('roo_pomodoro_long_break')),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ),
                              ),
                              if (isWork) ...[
                                const SizedBox(width: 5),
                                Icon(
                                  Icons.edit_outlined,
                                  size: 13,
                                  color: AppColors.textMuted(context),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  const Spacer(flex: 2),

                  // Minimalist 3-icon horizontal transport (Reset · Play/Pause · Skip)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        key: const Key('pomodoro_reset_btn'),
                        tooltip: l10n.tr('reset'),
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: Icon(
                          Icons.replay_rounded,
                          size: 22,
                          color: AppColors.textSecondary(context),
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          provider.resetPomodoro();
                        },
                      ),
                      const SizedBox(width: 24),
                      Semantics(
                        button: true,
                        label: !provider.isPomodoroRunning ||
                                provider.isPomodoroPaused
                            ? l10n.tr('start')
                            : l10n.tr('pause'),
                        child: InkWell(
                          key: const Key('pomodoro_play_pause_btn'),
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            if (!provider.isPomodoroRunning) {
                              provider.startPomodoro();
                            } else if (provider.isPomodoroPaused) {
                              provider.resumePomodoro();
                            } else {
                              provider.pausePomodoro();
                            }
                          },
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: phaseColor,
                            ),
                            child: Icon(
                              !provider.isPomodoroRunning ||
                                      provider.isPomodoroPaused
                                  ? Icons.play_arrow_rounded
                                  : Icons.pause_rounded,
                              size: 30,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 24),
                      IconButton(
                        key: const Key('pomodoro_skip_btn'),
                        tooltip: l10n.tr('skip'),
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: Icon(
                          Icons.skip_next_rounded,
                          size: 24,
                          color: AppColors.textSecondary(context),
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          provider.skipPomodoroPhase();
                        },
                      ),
                    ],
                  ),
                  const Spacer(flex: 1),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFocusLockCaption(
    BuildContext context,
    AppLocalizations l10n,
    DeviceControlProvider dc,
    Color coral,
  ) {
    final active = dc.activeFocusSession;
    final config = dc.focusLockConfig;
    final count = active?.restrictedPackages.length ??
        config.restrictedPackages.length;
    final isArmed =
        (active != null && active.isRestrictingPhaseNow(DateTime.now())) ||
            config.enabled;
    final label = isArmed
        ? l10n.tr('roo_pomodoro_focus_lock_apps', {'count': count})
        : l10n.tr('roo_pomodoro_focus_lock_off');

    return InkWell(
      key: const Key('pomodoro_focus_lock_pill'),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const DigitalDisciplineScreen(initialTab: 2),
          ),
        );
      },
      borderRadius: BorderRadius.circular(999),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isArmed ? coral : AppColors.textMuted(context),
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.chevron_right_rounded,
                size: 15,
                color: AppColors.textMuted(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressCanvas(
    BuildContext context,
    AppLocalizations l10n,
    TimerProvider provider,
  ) {
    final coral = AppColors.rooAdaptive(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Aggregate daily focus minutes across the last 84 days (12 weeks x 7 days)
    final Map<String, int> minutesByDayKey = {};
    for (final log in provider.focusLogs) {
      if (log.phase != FocusPhase.work) continue;
      final d = log.completedAt;
      final key = '${d.year}-${d.month}-${d.day}';
      minutesByDayKey[key] = (minutesByDayKey[key] ?? 0) + log.durationMinutes;
    }

    int minutesFor(DateTime d) =>
        minutesByDayKey['${d.year}-${d.month}-${d.day}'] ?? 0;

    // 12-week Monday-aligned Activity Map
    final currentWeekMonday =
        today.subtract(Duration(days: today.weekday - DateTime.monday));
    final gridStartMonday =
        currentWeekMonday.subtract(const Duration(days: 11 * 7));

    // Weekly 7-day bar chart (Mon..Sun of current week)
    final weekDays = List<DateTime>.generate(
      7,
      (i) => currentWeekMonday.add(Duration(days: i)),
    );
    final weekMinutes = weekDays.map(minutesFor).toList();
    final maxWeekMin = weekMinutes.fold<int>(
      30,
      (prev, el) => el > prev ? el : prev,
    );
    final weekTotalMinutes = weekMinutes.fold<int>(0, (s, m) => s + m);

    final dayLetters = l10n.isIndonesian
        ? const ['S', 'S', 'R', 'K', 'J', 'S', 'M']
        : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return ListView(
      key: const Key('pomodoro_progress_view'),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 100),
      children: [
        // Summary strip (open canvas, zero boxes)
        Row(
          children: [
            Expanded(
              child: _OpenMetricColumn(
                label: l10n.tr('roo_pomodoro_today_focus'),
                value: '${provider.todayFocusMinutes}m',
              ),
            ),
            Expanded(
              child: _OpenMetricColumn(
                label: l10n.tr('roo_pomodoro_sessions_done'),
                value: '${provider.todayCompletedPomodoros}',
              ),
            ),
            Expanded(
              child: _OpenMetricColumn(
                label: l10n.tr('roo_pomodoro_total_focus'),
                value: '${provider.totalFocusMinutes}m',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const OpenCanvasHairline(),
        const SizedBox(height: 18),

        // 12-Week Activity Map
        Text(
          l10n.tr('roo_pomodoro_activity_map').toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.7,
            color: AppColors.textMuted(context),
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            const cols = 12;
            const gap = 4.0;
            final cellSize =
                ((constraints.maxWidth - (gap * (cols - 1))) / cols)
                    .clamp(14.0, 24.0);
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(cols, (w) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(7, (d) {
                    final cellDate =
                        gridStartMonday.add(Duration(days: w * 7 + d));
                    final mins = minutesFor(cellDate);
                    final isFuture = cellDate.isAfter(today);
                    final Color cellColor;
                    if (isFuture || mins <= 0) {
                      cellColor = AppColors.inactiveIconFill(context);
                    } else if (mins < 25) {
                      cellColor = coral.withValues(alpha: 0.28);
                    } else if (mins < 50) {
                      cellColor = coral.withValues(alpha: 0.52);
                    } else if (mins < 100) {
                      cellColor = coral.withValues(alpha: 0.76);
                    } else {
                      cellColor = coral;
                    }
                    return Container(
                      width: cellSize,
                      height: cellSize,
                      margin: EdgeInsets.only(bottom: d < 6 ? gap : 0),
                      decoration: BoxDecoration(
                        color: cellColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                );
              }),
            );
          },
        ),
        const SizedBox(height: 22),
        const OpenCanvasHairline(),
        const SizedBox(height: 18),

        // Weekly Usage 7-Day Bar Chart
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.tr('roo_pomodoro_weekly_usage').toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.7,
                color: AppColors.textMuted(context),
              ),
            ),
            Text(
              '${weekTotalMinutes}m',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary(context),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 120,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(7, (i) {
              final mins = weekMinutes[i];
              final ratio = (mins / maxWeekMin).clamp(0.0, 1.0);
              final isToday = weekDays[i].year == today.year &&
                  weekDays[i].month == today.month &&
                  weekDays[i].day == today.day;

              return Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      mins > 0 ? '${mins}m' : '',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted(context),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: mins > 0 ? ratio.clamp(0.08, 1.0) : 0.04,
                          child: Container(
                            width: 14,
                            decoration: BoxDecoration(
                              color: mins > 0
                                  ? (isToday
                                      ? coral
                                      : coral.withValues(alpha: 0.55))
                                  : AppColors.inactiveIconFill(context),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      dayLetters[i],
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            isToday ? FontWeight.w600 : FontWeight.w400,
                        color: isToday
                            ? coral
                            : AppColors.textMuted(context),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),

        if (provider.focusLogs.isNotEmpty) ...[
          const SizedBox(height: 22),
          const OpenCanvasHairline(),
          const SizedBox(height: 14),
          ...provider.focusLogs.take(8).map((log) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          log.taskLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${log.durationMinutes}m',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary(context),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const OpenCanvasHairline(),
              ],
            );
          }),
        ],
      ],
    );
  }

  Widget _buildSettingsCanvas(
    BuildContext context,
    AppLocalizations l10n,
    TimerProvider provider,
  ) {
    final coral = AppColors.rooAdaptive(context);

    Widget sliderRow({
      required String id,
      required String title,
      required String valueText,
      required double value,
      required double min,
      required double max,
      required int divisions,
      required ValueChanged<double> onChanged,
    }) {
      final expanded = _expandedSettingKey == id;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            key: Key('pomodoro_setting_$id'),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _expandedSettingKey = expanded ? null : id;
              });
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 50),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                    ),
                    Text(
                      valueText,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: expanded
                            ? coral
                            : AppColors.textSecondary(context),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: AppColors.textMuted(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  activeTrackColor: coral,
                  inactiveTrackColor: AppColors.trackSurface(context),
                  thumbColor: coral,
                ),
                child: Slider(
                  value: value.clamp(min, max),
                  min: min,
                  max: max,
                  divisions: divisions,
                  onChanged: onChanged,
                ),
              ),
            ),
          const OpenCanvasHairline(),
        ],
      );
    }

    return ListView(
      key: const Key('pomodoro_settings_view'),
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 100),
      children: [
        sliderRow(
          id: 'focus',
          title: l10n.tr('roo_pomodoro_tab_focus'),
          valueText: '${provider.pomodoroWorkMinutes}m',
          value: provider.pomodoroWorkMinutes.toDouble(),
          min: 5,
          max: 90,
          divisions: 17,
          onChanged: (v) => provider.setCustomPomodoroDurations(
            workMinutes: v.round(),
          ),
        ),
        sliderRow(
          id: 'short_break',
          title: l10n.tr('roo_pomodoro_short_break'),
          valueText: '${provider.pomodoroShortBreakMinutes}m',
          value: provider.pomodoroShortBreakMinutes.toDouble(),
          min: 1,
          max: 30,
          divisions: 29,
          onChanged: (v) => provider.setCustomPomodoroDurations(
            shortBreakMinutes: v.round(),
          ),
        ),
        sliderRow(
          id: 'long_break',
          title: l10n.tr('roo_pomodoro_long_break'),
          valueText: '${provider.pomodoroLongBreakMinutes}m',
          value: provider.pomodoroLongBreakMinutes.toDouble(),
          min: 5,
          max: 45,
          divisions: 8,
          onChanged: (v) => provider.setCustomPomodoroDurations(
            longBreakMinutes: v.round(),
          ),
        ),
        sliderRow(
          id: 'sessions',
          title: l10n.tr('roo_pomodoro_sessions_label'),
          valueText: '${provider.pomodoroSessionsPerRound}',
          value: provider.pomodoroSessionsPerRound.toDouble(),
          min: 2,
          max: 8,
          divisions: 6,
          onChanged: (v) => provider.setCustomPomodoroDurations(
            sessionsPerRound: v.round(),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.tr('roo_pomodoro_auto_start'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ),
              OpenCanvasRooSwitch(
                switchKey: const Key('pomodoro_auto_start_switch'),
                value: provider.autoStartNextCycle,
                onChanged: provider.setAutoStartNextCycle,
              ),
            ],
          ),
        ),
        const OpenCanvasHairline(),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.tr('roo_pomodoro_silent_notif'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ),
              OpenCanvasRooSwitch(
                switchKey: const Key('pomodoro_silent_notif_switch'),
                value: provider.silentCountdownNotification,
                onChanged: provider.setSilentCountdownNotification,
              ),
            ],
          ),
        ),
        const OpenCanvasHairline(),
      ],
    );
  }

  Widget _buildBottomThreePillSwitcher(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final isDark = AppColors.isDark(context);
    final coral = AppColors.rooAdaptive(context);
    final labels = [
      l10n.tr('roo_pomodoro_tab_focus'),
      l10n.tr('roo_pomodoro_tab_progress'),
      l10n.tr('roo_pomodoro_tab_settings'),
    ];

    return Container(
      key: const Key('pomodoro_bottom_pill_switcher'),
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightRecessed,
        borderRadius: BorderRadius.circular(999),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(labels.length, (i) {
          final selected = _innerTab == i;
          return Expanded(
            child: InkWell(
              key: Key('pomodoro_inner_tab_$i'),
              onTap: () {
                if (_innerTab != i) {
                  HapticFeedback.selectionClick();
                  setState(() => _innerTab = i);
                }
              },
              borderRadius: BorderRadius.circular(999),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? (isDark
                            ? AppColors.darkCardElevated
                            : AppColors.lightCanvas)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected
                          ? coral
                          : AppColors.textSecondary(context),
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

class _OpenMetricColumn extends StatelessWidget {
  final String label;
  final String value;

  const _OpenMetricColumn({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.5,
            color: AppColors.textPrimary(context),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            color: AppColors.textMuted(context),
          ),
        ),
      ],
    );
  }
}
