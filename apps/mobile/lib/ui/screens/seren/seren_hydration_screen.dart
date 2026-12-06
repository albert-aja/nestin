import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/hydration_provider.dart';
import '../../../providers/wearable_provider.dart';
import '../../widgets/hydration_sparkline_card.dart';
import '../../widgets/mascot_milestone_stamp_overlay.dart';
import 'seren_body_care_shared.dart';

/// Calm, dock-free Open-Canvas Hydration sanctuary screen.
///
/// Promotes [HydrationSettingsSheet] & [HydrationSparklineCard] onto the
/// Warm Earthy Sanctuary canvas while preserving 100% of [HydrationProvider]
/// math and Android [HydrationWidgetProvider] two-way sync.
class SerenHydrationScreen extends StatelessWidget {
  const SerenHydrationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hydration = tryWatchSeren<HydrationProvider>(context);
    final canvasBg = AppColors.serenWarmCanvas(context);
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    final secondaryInk = AppColors.serenWarmTextSecondary(context);
    final accent = serenAccentAdaptive(context);
    final sage = serenSageAdaptive(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final currentMl = hydration?.currentMilliliters ?? 0;
    final targetMl = hydration?.targetMilliliters ?? 2000;
    final glasses = hydration?.glassesConsumed ?? 0;
    final goalGlasses = hydration?.dailyGoalGlasses ?? 8;
    final isGoalMet = hydration?.isGoalMet ?? false;
    final fraction = (hydration?.progressFraction ?? 0.0).clamp(0.0, 1.0);

    return Scaffold(
      key: const Key('seren_hydration_screen'),
      backgroundColor: canvasBg,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SerenScreenAppBar(
                title: l10n.tr('sb_hydration_title'),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // 1. Single-Hero Fluid Progress Card
                  _HydrationHeroCard(
                    currentMl: currentMl,
                    targetMl: targetMl,
                    glasses: glasses,
                    goalGlasses: goalGlasses,
                    isGoalMet: isGoalMet,
                    fraction: fraction,
                    reduceMotion: reduceMotion,
                    onRemoveGlass: hydration == null || glasses <= 0
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            hydration.removeGlass();
                          },
                    onAddGlass: hydration == null
                        ? null
                        : () async {
                            HapticFeedback.lightImpact();
                            final newlyMet = await hydration.addGlass();
                            if (!context.mounted) return;
                            tryReadSeren<WearableProvider>(context)
                                ?.syncHydrationToWearable(
                              hydration.currentMilliliters,
                            );
                            if (newlyMet) {
                              MascotMilestoneStampOverlay.showSerenRefreshed(
                                context,
                                currentMl: hydration.currentMilliliters,
                                targetMl: hydration.targetMilliliters,
                              );
                            }
                          },
                  ),
                  const SizedBox(height: 16),

                  // 2. 7-Day Rhythm Sparkline (Borderless Warm Card)
                  const HydrationSparklineCard(openCanvasMode: true),
                  const SizedBox(height: 22),

                  // 3. Daily Target Stepper (Open Canvas + Hairline)
                  SerenSectionLabel(text: l10n.tr('sb_hydration_goal_section')),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.tr('sb_hydration_goal_value', {
                                'glasses': '$goalGlasses',
                                'ml': '$targetMl',
                              }),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: primaryInk,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.tr('ml_glass'),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: secondaryInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _StepperCircleButton(
                        buttonKey: const Key('seren_hydration_goal_minus'),
                        icon: Icons.remove_rounded,
                        color: secondaryInk,
                        onTap: hydration == null || goalGlasses <= 4
                            ? null
                            : () {
                                HapticFeedback.selectionClick();
                                hydration.setDailyGoal(goalGlasses - 1);
                              },
                      ),
                      const SizedBox(width: 8),
                      _StepperCircleButton(
                        buttonKey: const Key('seren_hydration_goal_plus'),
                        icon: Icons.add_rounded,
                        color: accent,
                        onTap: hydration == null || goalGlasses >= 16
                            ? null
                            : () {
                                HapticFeedback.selectionClick();
                                hydration.setDailyGoal(goalGlasses + 1);
                              },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  serenHairline(context),
                  const SizedBox(height: 16),

                  // 4. Gentle Reminders & Schedule (Open Canvas + Hairline)
                  SerenSectionLabel(
                    text: l10n.tr('sb_hydration_reminders_section'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.tr('sb_hydration_reminders_title'),
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                color: primaryInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.tr('sb_hydration_reminders_sub', {
                                'interval':
                                    '${hydration?.reminderIntervalMinutes ?? 90}',
                                'start':
                                    '${(hydration?.startHour ?? 7).toString().padLeft(2, '0')}:00',
                                'end':
                                    '${(hydration?.endHour ?? 21).toString().padLeft(2, '0')}:00',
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
                        switchKey:
                            const Key('seren_hydration_reminders_switch'),
                        value: hydration?.remindersEnabled ?? true,
                        onChanged: (enabled) {
                          hydration?.toggleReminders(enabled);
                        },
                      ),
                    ],
                  ),
                  if (hydration != null && hydration.remindersEnabled) ...[
                    const SizedBox(height: 12),
                    Text(
                      l10n.tr('sb_hydration_interval_label'),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: secondaryInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [60, 90, 120].map((minutes) {
                        final selected =
                            hydration.reminderIntervalMinutes == minutes;
                        return ChoiceChip(
                          label: Text(
                            '${minutes}m',
                            style: const TextStyle(
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          selected: selected,
                          selectedColor: accent.withValues(alpha: 0.18),
                          side: BorderSide.none,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            color: selected ? accent : primaryInk,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            hydration.updateSchedule(
                              intervalMinutes: minutes,
                            );
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.tr('sb_hydration_window_label'),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: secondaryInk,
                            ),
                          ),
                        ),
                        _WindowHourChip(
                          label: formatClockHm(hydration.startHour, 0),
                          onTap: () {
                            final next = hydration.startHour >= 11
                                ? 6
                                : hydration.startHour + 1;
                            hydration.updateSchedule(startHour: next);
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            '–',
                            style: TextStyle(color: secondaryInk),
                          ),
                        ),
                        _WindowHourChip(
                          label: formatClockHm(hydration.endHour, 0),
                          onTap: () {
                            final next = hydration.endHour >= 23
                                ? 18
                                : hydration.endHour + 1;
                            hydration.updateSchedule(endHour: next);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () async {
                          await hydration.testSendReminderNow();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text(l10n.tr('sb_hydration_test_sent')),
                            ),
                          );
                        },
                        icon: Icon(
                          Icons.notifications_active_outlined,
                          size: 18,
                          color: accent,
                        ),
                        label: Text(
                          l10n.tr('sb_hydration_test_nudge'),
                          style: TextStyle(
                            color: accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  serenHairline(context),
                  const SizedBox(height: 16),

                  // 5. Home Widget Two-Way Sync Reassurance Note
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: sage.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.widgets_rounded,
                          color: sage,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.tr('sb_hydration_widget_sync_title'),
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: primaryInk,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              l10n.tr('sb_hydration_widget_sync_sub'),
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.4,
                                color: secondaryInk,
                              ),
                            ),
                          ],
                        ),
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
}

class _HydrationHeroCard extends StatelessWidget {
  final int currentMl;
  final int targetMl;
  final int glasses;
  final int goalGlasses;
  final bool isGoalMet;
  final double fraction;
  final bool reduceMotion;
  final VoidCallback? onRemoveGlass;
  final VoidCallback? onAddGlass;

  const _HydrationHeroCard({
    required this.currentMl,
    required this.targetMl,
    required this.glasses,
    required this.goalGlasses,
    required this.isGoalMet,
    required this.fraction,
    required this.reduceMotion,
    required this.onRemoveGlass,
    required this.onAddGlass,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    final secondaryInk = AppColors.serenWarmTextSecondary(context);
    final accent = serenAccentAdaptive(context);
    final sage = serenSageAdaptive(context);

    return Container(
      decoration: serenHeroCardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: fraction, end: fraction),
              duration:
                  reduceMotion ? Duration.zero : const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, animatedFill, _) {
                return CustomPaint(
                  painter: _HydrationWavePainter(
                    fillFraction: animatedFill,
                    waveColor: (isGoalMet ? sage : accent).withValues(
                      alpha: AppColors.isDark(context) ? 0.22 : 0.16,
                    ),
                    secondaryWaveColor: sage.withValues(
                      alpha: AppColors.isDark(context) ? 0.12 : 0.09,
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 56,
                        height: 56,
                        color: (isGoalMet ? sage : accent)
                            .withValues(alpha: 0.14),
                        child: isGoalMet
                            ? Image.asset(
                                'assets/mascots/seren/refreshed.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.water_drop_rounded,
                                  color: sage,
                                  size: 28,
                                ),
                              )
                            : Image.asset(
                                'assets/mascots/seren/peace.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.water_drop_outlined,
                                  color: accent,
                                  size: 28,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$currentMl / $targetMl ml',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: primaryInk,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isGoalMet
                                ? l10n.tr('sb_hydration_goal_reached')
                                : l10n.tr('sb_hydration_gentle_sip'),
                            style: TextStyle(
                              fontSize: 13,
                              color: secondaryInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: (isGoalMet ? sage : accent)
                            .withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$glasses/$goalGlasses',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isGoalMet ? sage : accent,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                if (isGoalMet) ...[
                  const SizedBox(height: 12),
                  Container(
                    key: const Key('seren_hydration_refreshed_stamp'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: sage.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome_rounded, size: 14, color: sage),
                        const SizedBox(width: 6),
                        Text(
                          l10n.tr('sb_hydration_refreshed_stamp'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                            color: sage,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Flexible(
                      flex: 2,
                      child: InkWell(
                        key: const Key('seren_hydration_minus_btn'),
                        onTap: onRemoveGlass,
                        borderRadius: BorderRadius.circular(14),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.serenWarmCard(context)
                                  .withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  l10n.tr('sb_hydration_minus_glass'),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: onRemoveGlass == null
                                        ? secondaryInk.withValues(alpha: 0.45)
                                        : primaryInk,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 3,
                      child: InkWell(
                        key: const Key('seren_hydration_plus_btn'),
                        onTap: onAddGlass,
                        borderRadius: BorderRadius.circular(14),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isGoalMet ? sage : accent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  l10n.tr('sb_hydration_plus_glass'),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HydrationWavePainter extends CustomPainter {
  final double fillFraction;
  final Color waveColor;
  final Color secondaryWaveColor;

  _HydrationWavePainter({
    required this.fillFraction,
    required this.waveColor,
    required this.secondaryWaveColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (fillFraction <= 0.01) return;
    final clamped = fillFraction.clamp(0.0, 1.0);
    final baseY = size.height * (1.0 - (clamped * 0.78));

    final backPath = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 8) {
      final dy = math.sin((x / size.width) * math.pi * 2 + 0.9) * 5;
      backPath.lineTo(x, baseY - 6 + dy);
    }
    backPath
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(backPath, Paint()..color = secondaryWaveColor);

    final frontPath = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 8) {
      final dy = math.sin((x / size.width) * math.pi * 2) * 5;
      frontPath.lineTo(x, baseY + dy);
    }
    frontPath
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(frontPath, Paint()..color = waveColor);
  }

  @override
  bool shouldRepaint(_HydrationWavePainter oldDelegate) =>
      oldDelegate.fillFraction != fillFraction ||
      oldDelegate.waveColor != waveColor;
}

class _StepperCircleButton extends StatelessWidget {
  final Key? buttonKey;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _StepperCircleButton({
    this.buttonKey,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: buttonKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Container(
          decoration: serenWarmCardDecoration(context, radius: 24),
          child: Icon(
            icon,
            color: onTap == null ? color.withValues(alpha: 0.35) : color,
            size: 20,
          ),
        ),
      ),
    );
  }
}

class _WindowHourChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _WindowHourChip({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: serenWarmCardDecoration(context, radius: 12),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.serenWarmTextPrimary(context),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}
