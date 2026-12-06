import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/daily_health_activity.dart';
import '../../../data/models/vital_log.dart';
import '../../../providers/health_wellness_provider.dart';
import '../../../providers/hydration_provider.dart';
import '../../../providers/wearable_provider.dart';
import '../../widgets/wearable_sync_sheet.dart';
import 'seren_body_care_shared.dart';
import 'seren_breathing_screen.dart';
import 'seren_hydration_screen.dart';
import 'seren_sleep_screen.dart';

/// Calm Open-Canvas Health & Wearables screen (`Activity` | `Vitals`).
///
/// Promotes [HealthWellnessSheet] onto the Warm Earthy Sanctuary canvas,
/// replacing the `0–100` grade score with a quiet 3-metric glanceable strip
/// (`Steps` · `Sleep` · `Hydration`) and routing `Sleep` & `Breathe` cleanly
/// to [SerenSleepScreen] and [SerenBreathingScreen].
class SerenHealthScreen extends StatefulWidget {
  final int initialTabIndex;

  const SerenHealthScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<SerenHealthScreen> createState() => _SerenHealthScreenState();
}

class _SerenHealthScreenState extends State<SerenHealthScreen> {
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
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    final secondaryInk = AppColors.serenWarmTextSecondary(context);
    final accent = serenAccentAdaptive(context);
    final sage = serenSageAdaptive(context);

    final health = tryWatchSeren<HealthWellnessProvider>(context);
    final hydration = tryWatchSeren<HydrationProvider>(context);
    final wearable = tryWatchSeren<WearableProvider>(context);

    final isWearableConnected = wearable?.isConnected ?? false;

    return Scaffold(
      key: const Key('seren_health_screen'),
      backgroundColor: canvasBg,
      body: SafeArea(
        child: Column(
          children: [
            SerenScreenAppBar(
              title: l10n.tr('sb_health_title'),
              trailing: InkWell(
                key: const Key('seren_health_wearables_pill'),
                onTap: () => WearableSyncSheet.show(context),
                borderRadius: BorderRadius.circular(999),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: serenWarmCardDecoration(context, radius: 999),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: isWearableConnected
                                ? sage
                                : secondaryInk.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isWearableConnected
                              ? l10n.tr('sb_health_wearables_connected')
                              : l10n.tr('sb_health_wearables_pill'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: primaryInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SerenTwoSegmentSwitcher(
                labels: [
                  l10n.tr('sb_health_tab_activity'),
                  l10n.tr('sb_health_tab_vitals'),
                ],
                selectedIndex: _tabIndex,
                segmentKeys: const [
                  Key('seren_health_tab_activity'),
                  Key('seren_health_tab_vitals'),
                ],
                onChanged: (idx) {
                  HapticFeedback.selectionClick();
                  setState(() => _tabIndex = idx);
                },
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                children: [
                  // 1-Hero Quiet 3-Metric Summary Strip + Mindful Minutes
                  _QuietSummaryHero(
                    health: health,
                    hydration: hydration,
                    accent: accent,
                    sage: sage,
                  ),
                  const SizedBox(height: 18),
                  if (_tabIndex == 0)
                    _HealthActivitySection(health: health)
                  else
                    _HealthVitalsSection(health: health),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuietSummaryHero extends StatelessWidget {
  final HealthWellnessProvider? health;
  final HydrationProvider? hydration;
  final Color accent;
  final Color sage;

  const _QuietSummaryHero({
    required this.health,
    required this.hydration,
    required this.accent,
    required this.sage,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    final secondaryInk = AppColors.serenWarmTextSecondary(context);

    final steps = health?.todayActivity.steps ?? 0;
    final sleepText = health?.latestSleepLog?.formattedDuration ?? '--';
    final glasses = hydration?.glassesConsumed ?? 0;
    final goalGlasses = hydration?.dailyGoalGlasses ?? 8;
    final mindfulMins = health?.todayActivity.mindfulMinutes ?? 0;

    return Container(
      key: const Key('seren_health_summary_hero'),
      padding: const EdgeInsets.all(16),
      decoration: serenHeroCardDecoration(context),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _SummaryMetricCell(
                  label: l10n.tr('sb_health_metric_steps'),
                  value: '$steps',
                  color: primaryInk,
                ),
              ),
              Expanded(
                child: InkWell(
                  key: const Key('seren_health_sleep_metric_tap'),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SerenSleepScreen(
                          initialTabIndex: 1,
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: _SummaryMetricCell(
                    label: l10n.tr('sb_health_metric_sleep'),
                    value: sleepText,
                    color: accent,
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  key: const Key('seren_health_hydration_metric_tap'),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SerenHydrationScreen(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: _SummaryMetricCell(
                    label: l10n.tr('sb_health_metric_hydration'),
                    value: '$glasses/$goalGlasses',
                    color: sage,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          serenHairline(context),
          const SizedBox(height: 4),
          InkWell(
            key: const Key('seren_health_mindful_row'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SerenBreathingScreen(),
                ),
              );
            },
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  children: [
                    Icon(Icons.air_rounded, color: accent, size: 19),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.tr('sb_health_mindful_title'),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: primaryInk,
                            ),
                          ),
                          Text(
                            l10n.tr('sb_health_mindful_sub', {
                              'minutes': '$mindfulMins',
                            }),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryInk,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: secondaryInk,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetricCell extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryMetricCell({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.serenWarmTextSecondary(context),
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HealthActivitySection extends StatelessWidget {
  final HealthWellnessProvider? health;

  const _HealthActivitySection({required this.health});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    final secondaryInk = AppColors.serenWarmTextSecondary(context);
    final accent = serenAccentAdaptive(context);
    final sage = serenSageAdaptive(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final activity = health?.todayActivity;
    final goals = health?.goals ?? const HealthGoalsConfig();
    final steps = activity?.steps ?? 0;
    final stepGoal = goals.dailyStepGoal;
    final stepProgress = activity?.stepProgress ?? 0.0;
    final activeMins = activity?.activeMinutes ?? 0;
    final distKm = activity?.distanceKmWithStride(goals.strideLengthMeters) ?? 0.0;

    final weeklyDates = health?.getWeeklyDates() ?? const <DateTime>[];
    final weeklyActivities =
        health?.getWeeklyActivities() ?? const <DailyHealthActivity>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Step Progress & Quick Log Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: serenWarmCardDecoration(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.tr('sb_health_steps_progress', {
                        'steps': '$steps',
                        'goal': '$stepGoal',
                      }),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: primaryInk,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Text(
                    '${distKm.toStringAsFixed(1)} km · ${l10n.tr('sb_health_active_mins', {'minutes': '$activeMins'})}',
                    style: TextStyle(
                      fontSize: 12,
                      color: secondaryInk,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: stepProgress, end: stepProgress),
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 420),
                builder: (context, val, _) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      minHeight: 8,
                      value: val.clamp(0.0, 1.0),
                      backgroundColor: accent.withValues(alpha: 0.14),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        stepProgress >= 1.0 ? sage : accent,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _QuickStepChip(
                    chipKey: const Key('seren_health_add_500_btn'),
                    label: l10n.tr('sb_health_add_500'),
                    accent: accent,
                    onTap: health == null
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            health!.addSteps(500, activeMinutesDelta: 5);
                          },
                  ),
                  _QuickStepChip(
                    chipKey: const Key('seren_health_add_1k_btn'),
                    label: l10n.tr('sb_health_add_1k'),
                    accent: sage,
                    onTap: health == null
                        ? null
                        : () {
                            HapticFeedback.lightImpact();
                            health!.addSteps(1000, activeMinutesDelta: 10);
                          },
                  ),
                  _QuickStepChip(
                    chipKey: const Key('seren_health_custom_steps_btn'),
                    label: l10n.tr('sb_health_custom_steps'),
                    accent: secondaryInk,
                    onTap: health == null
                        ? null
                        : () => _showCustomStepsSheet(context, health!),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 7-Day Steps Rhythm
        SerenSectionLabel(text: l10n.tr('sb_health_weekly_steps')),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: serenWarmCardDecoration(context),
          child: SizedBox(
            height: 96,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (idx) {
                final date = idx < weeklyDates.length
                    ? weeklyDates[idx]
                    : DateTime.now().subtract(Duration(days: 6 - idx));
                final dayAct = idx < weeklyActivities.length
                    ? weeklyActivities[idx]
                    : null;
                final daySteps = dayAct?.steps ?? 0;
                final frac = stepGoal > 0
                    ? (daySteps / stepGoal).clamp(0.08, 1.0)
                    : 0.08;
                final met = dayAct?.isStepGoalMet ?? false;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: daySteps == 0 ? 0.08 : frac,
                            child: Container(
                              width: 14,
                              decoration: BoxDecoration(
                                color: daySteps == 0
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
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Open Canvas + Hairline Controls
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr('sb_health_move_nudge_title'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: primaryInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.tr('sb_health_move_nudge_sub'),
                    style: TextStyle(fontSize: 12.5, color: secondaryInk),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            serenBodySwitch(
              context: context,
              switchKey: const Key('seren_health_move_nudge_switch'),
              value: goals.moveReminderEnabled,
              onChanged: (val) {
                health?.updateGoals(goals.copyWith(moveReminderEnabled: val));
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        serenHairline(context),
        InkWell(
          key: const Key('seren_health_goals_row'),
          onTap: health == null ? null : () => _showGoalsSheet(context, health!),
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.tune_rounded, color: accent, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.tr('sb_health_daily_goals_row'),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: primaryInk,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: secondaryInk,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showCustomStepsSheet(
    BuildContext context,
    HealthWellnessProvider health,
  ) async {
    final ctrl = TextEditingController(
      text: health.todayActivity.steps.toString(),
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final l10n = sheetCtx.l10n;
        final accent = serenAccentAdaptive(sheetCtx);
        return Container(
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            MediaQuery.viewInsetsOf(sheetCtx).bottom + 24,
          ),
          decoration: serenWarmSheetDecoration(sheetCtx),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tr('sb_health_metric_steps'),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.serenWarmTextPrimary(sheetCtx),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.tr('sb_health_metric_steps'),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final parsed = int.tryParse(ctrl.text.trim()) ?? 0;
                      await health.setStepsForDate(parsed.clamp(0, 100000));
                      if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(l10n.tr('save')),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showGoalsSheet(
    BuildContext context,
    HealthWellnessProvider health,
  ) async {
    final stepsCtrl =
        TextEditingController(text: '${health.goals.dailyStepGoal}');
    final sleepHrsCtrl = TextEditingController(
      text: (health.goals.sleepTargetMinutes / 60.0).toStringAsFixed(1),
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final l10n = sheetCtx.l10n;
        final accent = serenAccentAdaptive(sheetCtx);
        return Container(
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            MediaQuery.viewInsetsOf(sheetCtx).bottom + 24,
          ),
          decoration: serenWarmSheetDecoration(sheetCtx),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tr('sb_health_daily_goals_row'),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.serenWarmTextPrimary(sheetCtx),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: stepsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.tr('sb_health_metric_steps'),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: sleepHrsCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: l10n.tr('sb_sleep_target_cycles'),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final steps = int.tryParse(stepsCtrl.text.trim()) ??
                          health.goals.dailyStepGoal;
                      final sleepH =
                          double.tryParse(sleepHrsCtrl.text.trim()) ?? 7.5;
                      await health.updateGoals(
                        health.goals.copyWith(
                          dailyStepGoal: steps.clamp(1000, 50000),
                          sleepTargetMinutes:
                              (sleepH.clamp(4.0, 12.0) * 60).round(),
                        ),
                      );
                      if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(l10n.tr('save')),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HealthVitalsSection extends StatelessWidget {
  final HealthWellnessProvider? health;

  const _HealthVitalsSection({required this.health});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    final secondaryInk = AppColors.serenWarmTextSecondary(context);
    final accent = serenAccentAdaptive(context);
    final energy = health?.todayActivity.energyScore;
    final vitals = health?.vitalLogs ?? const <VitalLog>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Energy Check-In (1-5 flat circles)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: serenWarmCardDecoration(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.tr('sb_health_energy_title'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: primaryInk,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.tr('sb_health_energy_sub'),
                style: TextStyle(fontSize: 12.5, color: secondaryInk),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(5, (idx) {
                  final val = idx + 1;
                  final selected = energy == val;
                  return InkWell(
                    key: Key('seren_health_energy_$val'),
                    onTap: health == null
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            health!.setEnergyScore(val);
                          },
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: selected
                            ? accent
                            : accent.withValues(alpha: 0.10),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$val',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : primaryInk,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Recent Vitals + Log Vitals Button
        SerenSectionLabel(
          text: l10n.tr('sb_health_vitals_section'),
          trailing: InkWell(
            key: const Key('seren_health_log_vitals_btn'),
            onTap: health == null
                ? null
                : () => _showLogVitalSheet(context, health!),
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                l10n.tr('sb_health_log_vitals_btn'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (vitals.isEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tr('sb_health_no_vitals'),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: primaryInk,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  l10n.tr('sb_health_no_vitals_hint'),
                  style: TextStyle(fontSize: 13, color: secondaryInk),
                ),
              ],
            ),
          ),
        ] else ...[
          for (int i = 0; i < math.min(vitals.length, 20); i++) ...[
            if (i > 0) serenHairline(context),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Text(
                    vitals[i].type.emoji,
                    style: const TextStyle(fontSize: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vitals[i].type.label,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: primaryInk,
                          ),
                        ),
                        Text(
                          '${DateFormat.MMMd().add_Hm().format(vitals[i].recordedAt)} · ${vitals[i].statusLabel}',
                          style: TextStyle(
                            fontSize: 12,
                            color: secondaryInk,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    vitals[i].formattedValue,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: primaryInk,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: secondaryInk,
                    ),
                    onPressed: () => health?.deleteVitalLog(vitals[i].id),
                  ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }

  Future<void> _showLogVitalSheet(
    BuildContext context,
    HealthWellnessProvider health,
  ) async {
    VitalType selectedType = VitalType.heartRate;
    final primaryCtrl = TextEditingController(text: '72');
    final secondaryCtrl = TextEditingController(text: '80');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final l10n = ctx.l10n;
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
                    Text(
                      l10n.tr('sb_health_log_vitals_btn'),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.serenWarmTextPrimary(ctx),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: VitalType.values.map((t) {
                        final isSel = t == selectedType;
                        return ChoiceChip(
                          label: Text('${t.emoji} ${t.label}'),
                          selected: isSel,
                          selectedColor: accent.withValues(alpha: 0.18),
                          side: BorderSide.none,
                          showCheckmark: false,
                          onSelected: (_) {
                            setSheetState(() {
                              selectedType = t;
                              primaryCtrl.text = switch (t) {
                                VitalType.heartRate => '72',
                                VitalType.bloodOxygen => '98',
                                VitalType.bloodPressure => '120',
                                VitalType.bodyWeight => '65.0',
                              };
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: primaryCtrl,
                            keyboardType:
                                const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: selectedType.unit,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        if (selectedType == VitalType.bloodPressure) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: secondaryCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Dia mmHg',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final primary =
                              double.tryParse(primaryCtrl.text.trim());
                          if (primary == null) return;
                          final secondary =
                              selectedType == VitalType.bloodPressure
                                  ? double.tryParse(secondaryCtrl.text.trim())
                                  : null;
                          await health.logVital(
                            type: selectedType,
                            primaryValue: primary,
                            secondaryValue: secondary,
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
                        child: Text(l10n.tr('save')),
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

class _QuickStepChip extends StatelessWidget {
  final Key? chipKey;
  final String label;
  final Color accent;
  final VoidCallback? onTap;

  const _QuickStepChip({
    this.chipKey,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: chipKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            widthFactor: 1.0,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
