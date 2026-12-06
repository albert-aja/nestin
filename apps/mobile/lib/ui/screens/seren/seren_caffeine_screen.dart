import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/caffeine_data.dart';
import '../../../domain/sleep/caffeine_calculator.dart';
import '../../../providers/alarm_provider.dart';
import '../../../providers/caffeine_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/sleep_wellness_provider.dart';
import 'seren_body_care_shared.dart';

/// Open-Canvas Caffeine & Curfew Sanctuary Screen.
///
/// Promotes [CaffeineTrackerSheet] onto the Warm Earthy Sanctuary canvas with
/// a single decay Hero card, 2h-step pharmacokinetic curve (`25mg` calm
/// baseline + bedtime marker), horizontal quick-log strip + backfill sheet,
/// and metabolism/curfew controls.
class SerenCaffeineScreen extends StatelessWidget {
  const SerenCaffeineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canvasBg = AppColors.serenWarmCanvas(context);
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    final secondaryInk = AppColors.serenWarmTextSecondary(context);
    final accent = serenAccentAdaptive(context);
    final sage = serenSageAdaptive(context);
    final terracotta = AppColors.serenTerracottaAdaptive(context);

    final caffeine = tryWatchSeren<CaffeineProvider>(context);
    final sleep = tryWatchSeren<SleepWellnessProvider>(context);
    final alarm = tryWatchSeren<AlarmProvider>(context);
    final settings = tryWatchSeren<SettingsProvider>(context);
    final isIndonesian = settings?.locale.languageCode == 'id';

    final now = DateTime.now();
    final targetBedtime = sleep?.getTargetBedtime(
          currentTime: now,
          nextAlarmTime: alarm?.nextUpcomingAlarm?.nextOccurrence(now),
        ) ??
        _fallbackTonightBedtime(now);

    final residualNow = caffeine?.residualNow(now: now) ?? 0.0;
    final bedtimeResidual = caffeine?.residualAt(targetBedtime) ?? 0.0;
    final bedtimeImpact = caffeine?.impactAt(targetBedtime) ?? CaffeineSleepImpact.clear;
    final clearTime = caffeine?.estimatedClearTime(fromTime: now, thresholdMg: 25.0);
    final todayEntries = caffeine?.todayEntries ?? const <CaffeineEntry>[];
    final todayTotalMg = caffeine?.todayTotalMg ?? 0;

    final startCurve = DateTime(now.year, now.month, now.day, 6, 0);
    final endCurve = targetBedtime.isAfter(now.add(const Duration(hours: 6)))
        ? targetBedtime.add(const Duration(hours: 3))
        : now.add(const Duration(hours: 9));
    final points = caffeine?.buildDecayCurve(
          startTime: startCurve,
          endTime: endCurve,
          step: const Duration(hours: 2),
        ) ??
        const <CaffeineProjectionPoint>[];

    final curfewTime = caffeine?.resolvedCurfewTime(
          referenceDate: now,
          targetBedtime: targetBedtime,
        ) ??
        targetBedtime.subtract(const Duration(hours: 8));
    final pastCurfew =
        (caffeine?.curfewEnabled ?? true) && (caffeine?.isPastCurfew(now: now, targetBedtime: targetBedtime) ?? false);

    final elevOrMod = bedtimeImpact == CaffeineSleepImpact.elevated ||
        bedtimeImpact == CaffeineSleepImpact.moderate;

    return Scaffold(
      key: const Key('seren_caffeine_screen'),
      backgroundColor: canvasBg,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SerenScreenAppBar(
                title: l10n.tr('sb_caffeine_title'),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // 1. Single-Hero Decay Status Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: serenHeroCardDecoration(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _DecayStatColumn(
                                label: l10n.tr('sb_caffeine_residual_now'),
                                value: '${residualNow.round()} mg',
                                valueColor: primaryInk,
                              ),
                            ),
                            Expanded(
                              child: _DecayStatColumn(
                                label: l10n.tr('sb_caffeine_est_bedtime'),
                                value: '${bedtimeResidual.round()} mg',
                                valueColor: elevOrMod ? terracotta : sage,
                              ),
                            ),
                            Expanded(
                              child: _DecayStatColumn(
                                label: l10n.tr('sb_caffeine_clear_time'),
                                value: clearTime != null
                                    ? formatClockHm(clearTime.hour, clearTime.minute)
                                    : (residualNow <= 25
                                        ? l10n.tr('sb_caffeine_clear_now')
                                        : '—'),
                                valueColor: sage,
                              ),
                            ),
                          ],
                        ),
                        if (pastCurfew) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: terracotta.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 16,
                                  color: terracotta,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    l10n.tr('sb_caffeine_past_curfew'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: primaryInk,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Full-Width Pharmacokinetic Decay Curve Card
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    decoration: serenWarmCardDecoration(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.tr('sb_caffeine_curve_title'),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: primaryInk,
                                ),
                              ),
                            ),
                            Text(
                              l10n.tr('sb_caffeine_curve_bedtime_label', {
                                'time': formatClockHm(
                                  targetBedtime.hour,
                                  targetBedtime.minute,
                                ),
                              }),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: elevOrMod ? terracotta : accent,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 132,
                          width: double.infinity,
                          child: CustomPaint(
                            key: const Key('seren_caffeine_decay_chart'),
                            painter: _CaffeineDecayCurvePainter(
                              points: points,
                              targetBedtime: targetBedtime,
                              lineColor: accent,
                              fillColor: accent.withValues(alpha: 0.14),
                              thresholdColor: sage,
                              bedtimeColor: elevOrMod ? terracotta : accent,
                              labelColor: secondaryInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // 3. Quick Log Presets + Custom/Backfill Sheet
                  SerenSectionLabel(
                    text: l10n.tr('sb_caffeine_quick_log'),
                    trailing: TextButton(
                      key: const Key('seren_caffeine_custom_btn'),
                      onPressed: caffeine == null
                          ? null
                          : () => _showCustomDrinkSheet(
                                context,
                                caffeine,
                                isIndonesian: isIndonesian,
                              ),
                      child: Text(
                        l10n.tr('sb_caffeine_custom_backfill'),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _CaffeinePresetChip(
                          chipKey: const Key('seren_caffeine_preset_espresso'),
                          label: l10n.tr('sb_caffeine_preset_espresso'),
                          mg: 63,
                          onTap: () => caffeine?.logDrink(
                            type: StimulantType.espresso,
                            caffeineMg: 63,
                            label: l10n.tr('sb_caffeine_preset_espresso'),
                            isIndonesian: isIndonesian,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _CaffeinePresetChip(
                          chipKey: const Key('seren_caffeine_preset_brewed'),
                          label: l10n.tr('sb_caffeine_preset_brewed'),
                          mg: 95,
                          onTap: () => caffeine?.logDrink(
                            type: StimulantType.coffee,
                            caffeineMg: 95,
                            label: l10n.tr('sb_caffeine_preset_brewed'),
                            isIndonesian: isIndonesian,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _CaffeinePresetChip(
                          chipKey: const Key('seren_caffeine_preset_matcha'),
                          label: l10n.tr('sb_caffeine_preset_matcha'),
                          mg: 70,
                          onTap: () => caffeine?.logDrink(
                            type: StimulantType.matcha,
                            caffeineMg: 70,
                            label: l10n.tr('sb_caffeine_preset_matcha'),
                            isIndonesian: isIndonesian,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _CaffeinePresetChip(
                          chipKey: const Key('seren_caffeine_preset_green_tea'),
                          label: l10n.tr('sb_caffeine_preset_green_tea'),
                          mg: 30,
                          onTap: () => caffeine?.logDrink(
                            type: StimulantType.tea,
                            caffeineMg: 30,
                            label: l10n.tr('sb_caffeine_preset_green_tea'),
                            isIndonesian: isIndonesian,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _CaffeinePresetChip(
                          chipKey: const Key('seren_caffeine_preset_decaf'),
                          label: l10n.tr('sb_caffeine_preset_decaf'),
                          mg: 2,
                          onTap: () => caffeine?.logDrink(
                            type: StimulantType.tea,
                            caffeineMg: 2,
                            label: l10n.tr('sb_caffeine_preset_decaf'),
                            isIndonesian: isIndonesian,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // 4. Today's Drinks List (Open Canvas + 0.5dp Hairlines)
                  SerenSectionLabel(
                    text: l10n.tr('sb_caffeine_today_drinks'),
                    trailing: Text(
                      l10n.tr('sb_caffeine_today_total', {
                        'mg': '$todayTotalMg',
                      }),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: secondaryInk,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (todayEntries.isEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.tr('sb_caffeine_no_drinks'),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: primaryInk,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            l10n.tr('sb_caffeine_no_drinks_hint'),
                            style: TextStyle(fontSize: 13, color: secondaryInk),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    for (int i = 0; i < todayEntries.length; i++) ...[
                      if (i > 0) serenHairline(context),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Text(
                              todayEntries[i].type.emoji,
                              style: const TextStyle(fontSize: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    todayEntries[i].label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      color: primaryInk,
                                    ),
                                  ),
                                  Text(
                                    DateFormat('HH:mm')
                                        .format(todayEntries[i].consumedAt),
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
                            Text(
                              '${todayEntries[i].caffeineMg} mg',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: primaryInk,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: secondaryInk,
                              ),
                              onPressed: () =>
                                  caffeine?.deleteEntry(todayEntries[i].id),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 10),
                  serenHairline(context),
                  const SizedBox(height: 16),

                  // 5. Metabolism & Curfew Controls
                  SerenSectionLabel(text: l10n.tr('sb_caffeine_settings_section')),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.tr('sb_caffeine_halflife_label'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: primaryInk,
                          ),
                        ),
                      ),
                      Wrap(
                        spacing: 6,
                        children: [4.0, 5.0, 6.0].map((hours) {
                          final selected =
                              ((caffeine?.halfLifeHours ?? 5.0) - hours).abs() <
                                  0.25;
                          return ChoiceChip(
                            label: Text('${hours.toInt()}h'),
                            selected: selected,
                            selectedColor: accent.withValues(alpha: 0.18),
                            side: BorderSide.none,
                            showCheckmark: false,
                            labelStyle: TextStyle(
                              color: selected ? accent : primaryInk,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                            onSelected: caffeine == null
                                ? null
                                : (_) {
                                    HapticFeedback.selectionClick();
                                    caffeine.updateConfig(
                                      caffeine.config.copyWith(
                                        halfLifeHours: hours,
                                      ),
                                      targetBedtime: targetBedtime,
                                    );
                                  },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.tr('sb_caffeine_curfew_title'),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: primaryInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.tr('sb_caffeine_curfew_sub', {
                                'time': formatClockHm(
                                  curfewTime.hour,
                                  curfewTime.minute,
                                ),
                                'bedtime': formatClockHm(
                                  targetBedtime.hour,
                                  targetBedtime.minute,
                                ),
                              }),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: secondaryInk,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      serenBodySwitch(
                        context: context,
                        switchKey: const Key('seren_caffeine_curfew_switch'),
                        value: caffeine?.curfewEnabled ?? true,
                        onChanged: (enabled) {
                          caffeine?.toggleCurfewEnabled(
                            enabled,
                            targetBedtime: targetBedtime,
                          );
                        },
                      ),
                    ],
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static DateTime _fallbackTonightBedtime(DateTime now) {
    var candidate = DateTime(now.year, now.month, now.day, 22, 30);
    if (!candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    return candidate;
  }

  Future<void> _showCustomDrinkSheet(
    BuildContext context,
    CaffeineProvider caffeine, {
    required bool isIndonesian,
  }) async {
    final labelCtrl = TextEditingController();
    final mgCtrl = TextEditingController(text: '80');
    TimeOfDay consumedTime = TimeOfDay.now();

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
                      l10n.tr('sb_caffeine_sheet_title'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: primaryInk,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: labelCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.tr('sb_caffeine_sheet_name'),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: mgCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: l10n.tr('sb_caffeine_sheet_mg'),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: consumedTime,
                            );
                            if (picked != null) {
                              setSheetState(() => consumedTime = picked);
                            }
                          },
                          icon: const Icon(Icons.schedule_rounded, size: 17),
                          label: Text(
                            formatClockHm(
                              consumedTime.hour,
                              consumedTime.minute,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final parsedMg =
                              int.tryParse(mgCtrl.text.trim()) ?? 80;
                          final now = DateTime.now();
                          final timestamp = DateTime(
                            now.year,
                            now.month,
                            now.day,
                            consumedTime.hour,
                            consumedTime.minute,
                          );
                          await caffeine.logDrink(
                            type: StimulantType.custom,
                            caffeineMg: parsedMg.clamp(1, 1000),
                            label: labelCtrl.text.trim(),
                            consumedAt: timestamp,
                            isIndonesian: isIndonesian,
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
                        child: Text(l10n.tr('sb_caffeine_sheet_save')),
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

class _DecayStatColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _DecayStatColumn({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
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
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _CaffeinePresetChip extends StatelessWidget {
  final Key? chipKey;
  final String label;
  final int mg;
  final VoidCallback onTap;

  const _CaffeinePresetChip({
    this.chipKey,
    required this.label,
    required this.mg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: chipKey,
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      borderRadius: BorderRadius.circular(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: serenWarmCardDecoration(context, radius: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.serenWarmTextPrimary(context),
                ),
              ),
              Text(
                '$mg mg',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.serenWarmTextSecondary(context),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CaffeineDecayCurvePainter extends CustomPainter {
  final List<CaffeineProjectionPoint> points;
  final DateTime targetBedtime;
  final Color lineColor;
  final Color fillColor;
  final Color thresholdColor;
  final Color bedtimeColor;
  final Color labelColor;

  _CaffeineDecayCurvePainter({
    required this.points,
    required this.targetBedtime,
    required this.lineColor,
    required this.fillColor,
    required this.thresholdColor,
    required this.bedtimeColor,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double padLeft = 8;
    const double padRight = 8;
    const double padTop = 10;
    const double padBottom = 22;
    final chartW = math.max(10.0, size.width - padLeft - padRight);
    final chartH = math.max(10.0, size.height - padTop - padBottom);

    double maxMg = 120.0;
    for (final p in points) {
      if (p.residualMg > maxMg) maxMg = p.residualMg;
    }

    // Calm 25mg baseline
    final y25 = padTop + chartH * (1.0 - (25.0 / maxMg).clamp(0.0, 1.0));
    final basePaint = Paint()
      ..color = thresholdColor.withValues(alpha: 0.45)
      ..strokeWidth = 1.2;
    for (double x = padLeft; x < padLeft + chartW; x += 8) {
      canvas.drawLine(
        Offset(x, y25),
        Offset(math.min(x + 4, padLeft + chartW), y25),
        basePaint,
      );
    }

    if (points.length >= 2) {
      final startMs = points.first.time.millisecondsSinceEpoch.toDouble();
      final spanMs = math.max(
        1.0,
        points.last.time.millisecondsSinceEpoch.toDouble() - startMs,
      );

      final path = Path();
      final fillPath = Path();
      for (int i = 0; i < points.length; i++) {
        final tNorm =
            (points[i].time.millisecondsSinceEpoch.toDouble() - startMs) / spanMs;
        final x = padLeft + tNorm * chartW;
        final y = padTop +
            chartH * (1.0 - (points[i].residualMg / maxMg).clamp(0.0, 1.0));
        if (i == 0) {
          path.moveTo(x, y);
          fillPath.moveTo(x, padTop + chartH);
          fillPath.lineTo(x, y);
        } else {
          final prevT =
              (points[i - 1].time.millisecondsSinceEpoch.toDouble() - startMs) /
                  spanMs;
          final prevX = padLeft + prevT * chartW;
          final prevY = padTop +
              chartH * (1.0 - (points[i - 1].residualMg / maxMg).clamp(0.0, 1.0));
          final midX = (prevX + x) / 2;
          path.cubicTo(midX, prevY, midX, y, x, y);
          fillPath.cubicTo(midX, prevY, midX, y, x, y);
        }
        if (i == points.length - 1) {
          fillPath
            ..lineTo(x, padTop + chartH)
            ..close();
        }
      }

      canvas.drawPath(fillPath, Paint()..color = fillColor);
      canvas.drawPath(
        path,
        Paint()
          ..color = lineColor
          ..strokeWidth = 2.4
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );

      // Vertical bedtime marker if in window
      final bedMs = targetBedtime.millisecondsSinceEpoch.toDouble();
      if (bedMs >= startMs && bedMs <= startMs + spanMs) {
        final bx = padLeft + ((bedMs - startMs) / spanMs) * chartW;
        canvas.drawLine(
          Offset(bx, padTop),
          Offset(bx, padTop + chartH),
          Paint()
            ..color = bedtimeColor.withValues(alpha: 0.7)
            ..strokeWidth = 1.5,
        );
      }

      // Draw sparse hour labels at bottom
      final labelIndices = <int>{0, points.length ~/ 2, points.length - 1};
      for (final idx in labelIndices) {
        final p = points[idx];
        final tNorm =
            (p.time.millisecondsSinceEpoch.toDouble() - startMs) / spanMs;
        final lx = padLeft + tNorm * chartW;
        final tp = TextPainter(
          text: TextSpan(
            text: formatClockHm(p.time.hour, p.time.minute),
            style: TextStyle(
              fontSize: 10.5,
              color: labelColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final dx = (lx - tp.width / 2).clamp(0.0, size.width - tp.width);
        tp.paint(canvas, Offset(dx, padTop + chartH + 4));
      }
    }
  }

  @override
  bool shouldRepaint(_CaffeineDecayCurvePainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.targetBedtime != targetBedtime ||
      oldDelegate.lineColor != lineColor;
}
