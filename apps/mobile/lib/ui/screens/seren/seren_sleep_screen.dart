import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/sleep_log.dart';
import '../../../data/services/ambient_sound_service.dart';
import '../../../domain/sleep/sleep_cycle_calculator.dart';
import '../../../providers/alarm_provider.dart';
import '../../../providers/caffeine_provider.dart';
import '../../../providers/health_wellness_provider.dart';
import '../../../providers/sleep_wellness_provider.dart';
import '../../widgets/caffeine_summary_card.dart';
import '../alarms/alarms_list_screen.dart';
import 'seren_body_care_shared.dart';
import 'seren_relaxation_screen.dart';

/// Unified open-canvas Sleep screen (`Tonight` | `Log & History`).
///
/// Merges [SleepCycleSheet] REM wind-down calculator + [HealthWellnessSheet]
/// Sleep tab onto one calm Warm Earthy Sanctuary canvas with zero dock clutter.
class SerenSleepScreen extends StatefulWidget {
  final int initialTabIndex;

  const SerenSleepScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<SerenSleepScreen> createState() => _SerenSleepScreenState();
}

class _SerenSleepScreenState extends State<SerenSleepScreen> {
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTabIndex.clamp(0, 1);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canvasBg = AppColors.serenWarmCanvas(context);
    final sleep = tryWatchSeren<SleepWellnessProvider>(context);
    final alarmProvider = tryWatchSeren<AlarmProvider>(context);
    final health = tryWatchSeren<HealthWellnessProvider>(context);
    final caffeine = tryWatchSeren<CaffeineProvider>(context);

    final nextAlarmTime =
        alarmProvider?.nextUpcomingAlarm?.nextOccurrence(DateTime.now());

    return Scaffold(
      key: const Key('seren_sleep_screen'),
      backgroundColor: canvasBg,
      body: SafeArea(
        child: Column(
          children: [
            SerenScreenAppBar(
              title: l10n.tr('sb_sleep_title'),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SerenTwoSegmentSwitcher(
                labels: [
                  l10n.tr('sb_sleep_tab_tonight'),
                  l10n.tr('sb_sleep_tab_history'),
                ],
                selectedIndex: _tabIndex,
                segmentKeys: const [
                  Key('seren_sleep_tab_tonight'),
                  Key('seren_sleep_tab_history'),
                ],
                onChanged: (idx) {
                  HapticFeedback.selectionClick();
                  setState(() => _tabIndex = idx);
                },
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _tabIndex == 0
                    ? _SleepTonightTab(
                        key: const ValueKey('sleep_tonight'),
                        sleep: sleep,
                        nextAlarmTime: nextAlarmTime,
                        hasCaffeineProvider: caffeine != null,
                      )
                    : _SleepHistoryTab(
                        key: const ValueKey('sleep_history'),
                        health: health,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SleepTonightTab extends StatelessWidget {
  final SleepWellnessProvider? sleep;
  final DateTime? nextAlarmTime;
  final bool hasCaffeineProvider;

  const _SleepTonightTab({
    super.key,
    required this.sleep,
    required this.nextAlarmTime,
    required this.hasCaffeineProvider,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    final secondaryInk = AppColors.serenWarmTextSecondary(context);
    final accent = serenAccentAdaptive(context);
    final sage = serenSageAdaptive(context);

    final effectiveWake = sleep?.getEffectiveWakeUpTime(
          nextAlarmTime: nextAlarmTime,
        ) ??
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day + 1, 7, 0);
    final targetBedtime = sleep?.getTargetBedtime(
          nextAlarmTime: nextAlarmTime,
        ) ??
        effectiveWake.subtract(const Duration(minutes: (5 * 90) + 14));
    final bedOptions = SleepCycleCalculator.calculateBedtimes(effectiveWake);
    final targetCycles = sleep?.targetSleepCycles ?? 5;
    final syncedWithAlarm =
        (sleep?.syncWithNextAlarm ?? true) && nextAlarmTime != null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        // 1-Hero Bedtime Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: serenHeroCardDecoration(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.nightlight_round,
                      color: accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: sleep == null
                          ? null
                          : () => _pickCustomWakeTime(context, sleep!),
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.tr('sb_sleep_hero_wake_label'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: secondaryInk,
                              ),
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  formatClockHm(
                                    effectiveWake.hour,
                                    effectiveWake.minute,
                                  ),
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                    color: primaryInk,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (syncedWithAlarm ? sage : accent)
                                        .withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    syncedWithAlarm
                                        ? l10n.tr('sb_sleep_synced_alarm')
                                        : l10n.tr('sb_sleep_custom_wake'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: syncedWithAlarm ? sage : accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AlarmsListScreen(),
                        ),
                      );
                    },
                    child: Text(
                      l10n.tr('sb_sleep_edit_alarm'),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                l10n.tr('sb_sleep_bedtime_options'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: secondaryInk,
                ),
              ),
              const SizedBox(height: 10),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.35,
                children: bedOptions.map((option) {
                  final selected = option.cycles == targetCycles;
                  final timeText = formatClockHm(
                    option.targetTime.hour,
                    option.targetTime.minute,
                  );
                  return InkWell(
                    key: Key('seren_sleep_cycle_${option.cycles}'),
                    onTap: sleep == null
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            sleep!.updateConfig(
                              sleep!.config.copyWith(
                                targetSleepCycles: option.cycles,
                              ),
                              nextAlarmTime: nextAlarmTime,
                            );
                          },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? accent
                            : AppColors.serenWarmCard(context)
                                .withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                timeText,
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: selected ? Colors.white : primaryInk,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              if (option.isRecommended)
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 14,
                                  color: selected ? Colors.white : sage,
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${option.cycles}×90m · ${(option.cycles * 1.5).toStringAsFixed(1)}h',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: selected
                                  ? Colors.white.withValues(alpha: 0.9)
                                  : secondaryInk,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.tr('sb_sleep_target_bedtime_value', {
                  'time': formatClockHm(targetBedtime.hour, targetBedtime.minute),
                }),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: accent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),

        // Live Caffeine Impact Banner (inline if mounted)
        if (hasCaffeineProvider) ...[
          const SizedBox(height: 12),
          CaffeineBedtimeBanner(targetBedtime: targetBedtime),
        ],

        const SizedBox(height: 22),
        SerenSectionLabel(text: l10n.tr('sb_sleep_winddown_section')),
        const SizedBox(height: 10),

        // 1-Tap 30m Rain & 30m Forest or live morphing strip
        if (sleep != null && sleep!.isWindDownAudioPlaying) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: serenWarmCardDecoration(context, radius: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.graphic_eq_rounded, color: accent, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('seren_playing_timer_strip', {
                          'time': sleep!.formattedRemainingTime,
                        }),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: primaryInk,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => sleep!.stopWindDownAudio(),
                      child: Text(
                        l10n.tr('seren_mini_player_stop'),
                        style: TextStyle(
                          color: AppColors.serenTerracottaAdaptive(context),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 5,
                    value: sleep!.audioProgress,
                    backgroundColor: accent.withValues(alpha: 0.14),
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          Row(
            children: [
              Expanded(
                child: _QuickAudioPill(
                  pillKey: const Key('seren_sleep_rain_30m'),
                  icon: Icons.water_drop_outlined,
                  label: l10n.tr('sb_sleep_audio_rain_30m'),
                  accent: accent,
                  onTap: sleep == null
                      ? null
                      : () {
                          HapticFeedback.lightImpact();
                          sleep!.startWindDownAudio(
                            soundType: AmbientSoundType.rain,
                            durationMinutes: 30,
                          );
                        },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickAudioPill(
                  pillKey: const Key('seren_sleep_forest_30m'),
                  icon: Icons.park_outlined,
                  label: l10n.tr('sb_sleep_audio_forest_30m'),
                  accent: sage,
                  onTap: sleep == null
                      ? null
                      : () {
                          HapticFeedback.lightImpact();
                          sleep!.startWindDownAudio(
                            soundType: AmbientSoundType.forest,
                            durationMinutes: 30,
                          );
                        },
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SerenRelaxationScreen(),
                ),
              );
            },
            icon: Icon(Icons.headphones_rounded, size: 17, color: accent),
            label: Text(
              l10n.tr('sb_sleep_open_sound_library'),
              style: TextStyle(color: accent, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        serenHairline(context),
        const SizedBox(height: 14),

        // Pre-Bedtime Wind-Down Alert switch + lead time
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr('sb_sleep_winddown_alert_title'),
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: primaryInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.tr('sb_sleep_winddown_alert_sub', {
                      'minutes': '${sleep?.windDownLeadMinutes ?? 30}',
                    }),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: secondaryInk,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            serenBodySwitch(
              context: context,
              switchKey: const Key('seren_sleep_winddown_switch'),
              value: sleep?.isEnabled ?? true,
              onChanged: (enabled) {
                sleep?.toggleEnabled(enabled, nextAlarmTime: nextAlarmTime);
              },
            ),
          ],
        ),
        if (sleep != null && sleep!.isEnabled) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                l10n.tr('sb_sleep_lead_time_label'),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: secondaryInk,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [15, 30, 45, 60].map((mins) {
                    final selected = sleep!.windDownLeadMinutes == mins;
                    return ChoiceChip(
                      label: Text('${mins}m'),
                      selected: selected,
                      selectedColor: accent.withValues(alpha: 0.18),
                      side: BorderSide.none,
                      showCheckmark: false,
                      labelStyle: TextStyle(
                        color: selected ? accent : primaryInk,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        sleep!.updateConfig(
                          sleep!.config.copyWith(windDownLeadMinutes: mins),
                          nextAlarmTime: nextAlarmTime,
                        );
                      },
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () async {
                await sleep!.testSendAlertNow(nextAlarmTime: nextAlarmTime);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.tr('sb_sleep_alert_sent'))),
                );
              },
              icon: Icon(
                Icons.notifications_none_rounded,
                size: 18,
                color: accent,
              ),
              label: Text(
                l10n.tr('sb_sleep_test_alert'),
                style: TextStyle(color: accent, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _pickCustomWakeTime(
    BuildContext context,
    SleepWellnessProvider sleep,
  ) async {
    final picked = await showSerenTimePickerSheet(
      context,
      initialTime: TimeOfDay(
        hour: sleep.config.targetWakeHour,
        minute: sleep.config.targetWakeMinute,
      ),
      title: context.l10n.tr('sb_sleep_wake_short', {
        'time': formatClockHm(
          sleep.config.targetWakeHour,
          sleep.config.targetWakeMinute,
        ),
      }),
    );
    if (picked == null) return;
    await sleep.updateConfig(
      sleep.config.copyWith(
        syncWithNextAlarm: false,
        targetWakeHour: picked.hour,
        targetWakeMinute: picked.minute,
      ),
      nextAlarmTime: nextAlarmTime,
    );
  }
}

class _SleepHistoryTab extends StatelessWidget {
  final HealthWellnessProvider? health;

  const _SleepHistoryTab({super.key, required this.health});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    final secondaryInk = AppColors.serenWarmTextSecondary(context);
    final accent = serenAccentAdaptive(context);
    final sage = serenSageAdaptive(context);

    final latest = health?.latestSleepLog;
    final weeklyDates = health?.getWeeklyDates() ?? const <DateTime>[];
    final weeklyLogs = health?.getWeeklySleepLogs() ?? const <SleepLog?>[];
    final avgMin = health?.weeklyAverageSleepMinutes ?? 0;
    final debtMin = health?.weeklySleepDebtMinutes ?? 0;
    final allLogs = health?.sleepLogs ?? const <SleepLog>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        // Last Night Summary Card + Log Button
        Container(
          padding: const EdgeInsets.all(18),
          decoration: serenHeroCardDecoration(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.tr('sb_sleep_last_night'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: secondaryInk,
                      ),
                    ),
                  ),
                  InkWell(
                    key: const Key('seren_sleep_log_btn'),
                    onTap: health == null
                        ? null
                        : () => _showLogSleepSheet(context, health!),
                    borderRadius: BorderRadius.circular(999),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 40),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Center(
                          child: Text(
                            l10n.tr('sb_sleep_log_btn'),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (latest == null) ...[
                Text(
                  l10n.tr('sb_sleep_no_logs'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: primaryInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.tr('sb_sleep_no_logs_hint'),
                  style: TextStyle(fontSize: 13, color: secondaryInk),
                ),
              ] else ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      latest.formattedDuration,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: primaryInk,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${DateFormat('HH:mm').format(latest.bedtime)} → ${DateFormat('HH:mm').format(latest.wakeTime)}',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: secondaryInk,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.tr('sb_sleep_stages_est'),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: secondaryInk,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 8,
                    child: Row(
                      children: [
                        Flexible(
                          flex: math.max(1, (latest.deepPercent * 100).round()),
                          child: Container(color: accent),
                        ),
                        Flexible(
                          flex: math.max(1, (latest.remPercent * 100).round()),
                          child: Container(color: sage),
                        ),
                        Flexible(
                          flex: math.max(1, (latest.lightPercent * 100).round()),
                          child: Container(
                            color: secondaryInk.withValues(alpha: 0.35),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 14,
                  runSpacing: 4,
                  children: [
                    _StageLegendDot(
                      color: accent,
                      label:
                          '${l10n.tr('sb_sleep_stage_deep')} ${latest.deepMinutes}m',
                    ),
                    _StageLegendDot(
                      color: sage,
                      label:
                          '${l10n.tr('sb_sleep_stage_rem')} ${latest.remMinutes}m',
                    ),
                    _StageLegendDot(
                      color: secondaryInk.withValues(alpha: 0.5),
                      label:
                          '${l10n.tr('sb_sleep_stage_light')} ${latest.lightMinutes}m',
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 7-Day Sleep Rhythm Chart
        SerenSectionLabel(text: l10n.tr('sb_sleep_weekly_rhythm')),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: serenWarmCardDecoration(context),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _SleepMetricPair(
                      label: l10n.tr('sb_sleep_weekly_avg'),
                      value: _formatMinutes(avgMin),
                    ),
                  ),
                  Expanded(
                    child: _SleepMetricPair(
                      label: l10n.tr('sb_sleep_weekly_debt'),
                      value: _formatMinutes(debtMin),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 92,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (index) {
                    final date = index < weeklyDates.length
                        ? weeklyDates[index]
                        : DateTime.now().subtract(Duration(days: 6 - index));
                    final log =
                        index < weeklyLogs.length ? weeklyLogs[index] : null;
                    final minutes = log?.durationMinutes ?? 0;
                    final fraction = (minutes / 540.0).clamp(0.08, 1.0);
                    final target = health?.goals.sleepTargetMinutes ?? 450;
                    final met = minutes >= target && minutes > 0;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor: minutes == 0 ? 0.08 : fraction,
                                  child: Container(
                                    width: 14,
                                    decoration: BoxDecoration(
                                      color: minutes == 0
                                          ? secondaryInk.withValues(alpha: 0.18)
                                          : (met ? sage : accent),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              DateFormat('E').format(date).substring(0, 1),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: secondaryInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),

        if (allLogs.isNotEmpty) ...[
          const SizedBox(height: 20),
          SerenSectionLabel(text: l10n.tr('sb_sleep_recent_logs')),
          const SizedBox(height: 8),
          for (int i = 0; i < math.min(allLogs.length, 10); i++) ...[
            if (i > 0) serenHairline(context),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          DateFormat.yMMMd().format(allLogs[i].wakeTime),
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: primaryInk,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${DateFormat('HH:mm').format(allLogs[i].bedtime)} → ${DateFormat('HH:mm').format(allLogs[i].wakeTime)} · ${allLogs[i].qualityRating.label}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: secondaryInk,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    allLogs[i].formattedDuration,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: primaryInk,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: secondaryInk,
                    ),
                    onPressed: () => health?.deleteSleepLog(allLogs[i].id),
                  ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }

  static String _formatMinutes(int minutes) {
    if (minutes <= 0) return '0h';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  Future<void> _showLogSleepSheet(
    BuildContext context,
    HealthWellnessProvider health,
  ) async {
    TimeOfDay bedTime = const TimeOfDay(hour: 23, minute: 0);
    TimeOfDay wakeTime = const TimeOfDay(hour: 7, minute: 0);
    SleepQualityRating rating = SleepQualityRating.good;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final l10n = ctx.l10n;
            final primaryInk = AppColors.serenWarmTextPrimary(ctx);
            final accent = serenAccentAdaptive(ctx);
            return Container(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.viewInsetsOf(ctx).bottom + 24,
              ),
              decoration: serenWarmSheetDecoration(ctx),
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.serenWarmTextSecondary(ctx)
                              .withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.tr('seren_summary_log_sleep'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: primaryInk,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: primaryInk,
                              side: BorderSide(
                                color: accent.withValues(alpha: 0.35),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              minimumSize: const Size(0, 46),
                            ),
                            onPressed: () async {
                              final picked = await showSerenTimePickerSheet(
                                ctx,
                                initialTime: bedTime,
                                title: l10n.tr('sb_sleep_bed_short', {
                                  'time': formatClockHm(
                                    bedTime.hour,
                                    bedTime.minute,
                                  ),
                                }),
                              );
                              if (picked != null) {
                                setSheetState(() => bedTime = picked);
                              }
                            },
                            child: Text(
                              l10n.tr('sb_sleep_bed_short', {
                                'time': formatClockHm(
                                  bedTime.hour,
                                  bedTime.minute,
                                ),
                              }),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: primaryInk,
                              side: BorderSide(
                                color: accent.withValues(alpha: 0.35),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              minimumSize: const Size(0, 46),
                            ),
                            onPressed: () async {
                              final picked = await showSerenTimePickerSheet(
                                ctx,
                                initialTime: wakeTime,
                                title: l10n.tr('sb_sleep_wake_short', {
                                  'time': formatClockHm(
                                    wakeTime.hour,
                                    wakeTime.minute,
                                  ),
                                }),
                              );
                              if (picked != null) {
                                setSheetState(() => wakeTime = picked);
                              }
                            },
                            child: Text(
                              l10n.tr('sb_sleep_wake_short', {
                                'time': formatClockHm(
                                  wakeTime.hour,
                                  wakeTime.minute,
                                ),
                              }),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: SleepQualityRating.values.map((r) {
                        final selected = rating == r;
                        return ChoiceChip(
                          label: Text(
                            '${r.emoji} ${r.label}',
                            style: TextStyle(
                              color: selected ? accent : primaryInk,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                          selected: selected,
                          backgroundColor: AppColors.recessedSurface(ctx),
                          selectedColor: accent.withValues(alpha: 0.18),
                          side: BorderSide.none,
                          showCheckmark: false,
                          onSelected: (_) => setSheetState(() => rating = r),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final now = DateTime.now();
                          var bed = DateTime(
                            now.year,
                            now.month,
                            now.day,
                            bedTime.hour,
                            bedTime.minute,
                          );
                          var wake = DateTime(
                            now.year,
                            now.month,
                            now.day,
                            wakeTime.hour,
                            wakeTime.minute,
                          );
                          if (!wake.isAfter(bed)) {
                            bed = bed.subtract(const Duration(days: 1));
                          }
                          await health.logSleepSession(
                            bedtime: bed,
                            wakeTime: wake,
                            qualityRating: rating,
                          );
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(l10n.tr('seren_summary_log_sleep')),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _QuickAudioPill extends StatelessWidget {
  final Key? pillKey;
  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback? onTap;

  const _QuickAudioPill({
    this.pillKey,
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: pillKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: serenWarmCardDecoration(context, radius: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: accent, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.serenWarmTextPrimary(context),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StageLegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _StageLegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.serenWarmTextSecondary(context),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _SleepMetricPair extends StatelessWidget {
  final String label;
  final String value;

  const _SleepMetricPair({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: AppColors.serenWarmTextSecondary(context),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.serenWarmTextPrimary(context),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
