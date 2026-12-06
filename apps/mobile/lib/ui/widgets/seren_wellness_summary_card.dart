import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/health_wellness_provider.dart';
import '../../providers/hydration_provider.dart';
import '../screens/nest/bird_house_shared.dart';
import '../screens/seren/mental_wellness_screen.dart';
import '../screens/seren/seren_breathing_screen.dart';
import '../screens/seren/seren_relaxation_screen.dart';
import 'health_wellness_sheet.dart';

class SerenWellnessSummaryCard extends StatelessWidget {
  final bool isCompact;

  const SerenWellnessSummaryCard({
    super.key,
    this.isCompact = false,
  });

  double _readHydrationFraction(BuildContext context) {
    try {
      return Provider.of<HydrationProvider>(context).progressFraction;
    } catch (_) {
      return 0.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final serenAccent = AppColors.serenAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);

    return Consumer<HealthWellnessProvider>(
      builder: (context, health, _) {
        final today = health.todayActivity;
        final latestSleep = health.latestSleepLog;
        final goals = health.goals;
        final hydrationFrac = _readHydrationFraction(context);
        final insight = health.wellnessInsight(
          hydrationFraction: hydrationFrac,
        );

        final hrDisplay = today.restingHeartRate != null
            ? '${today.restingHeartRate} bpm'
            : '-- bpm';

        return Container(
          padding: EdgeInsets.all(isCompact ? 14 : 16),
          decoration: birdHouseCardDecoration(context, radius: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header row
              InkWell(
                onTap: () => HealthWellnessSheet.show(context),
                borderRadius: BorderRadius.circular(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: serenAccent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.spa_rounded,
                          color: serenAccent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.tr('seren_health_activity'),
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                            Text(
                              l10n.tr('steps_sleep_cycles_vitals_breathing'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textSecondary(context),
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 3 Domain Snapshot Tiles
              Row(
                children: [
                  Expanded(
                    child: _metricTile(
                      context: context,
                      onTap: () =>
                          HealthWellnessSheet.show(context, initialTabIndex: 0),
                      icon: Icons.directions_walk_rounded,
                      accent: today.isStepGoalMet ? sageAccent : serenAccent,
                      label: l10n.tr('seren_summary_daily_steps'),
                      value: NumberFormat('#,###').format(today.steps),
                      sub:
                          '${today.distanceKmWithStride(goals.strideLengthMeters).toStringAsFixed(1)}km / ${NumberFormat('#,###').format(today.stepGoal)}',
                      progress: today.stepProgress,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _metricTile(
                      context: context,
                      onTap: () =>
                          HealthWellnessSheet.show(context, initialTabIndex: 1),
                      icon: Icons.bedtime_rounded,
                      accent: serenAccent,
                      label: l10n.tr('seren_summary_last_sleep'),
                      value: latestSleep?.formattedDuration ??
                          l10n.tr('seren_summary_log_sleep'),
                      sub: latestSleep != null
                          ? latestSleep.qualityRating.label
                          : l10n.tr('seren_summary_target_sleep', {
                              'target': goals.formattedSleepTarget,
                            }),
                      progress: latestSleep != null
                          ? (latestSleep.durationMinutes /
                                  goals.sleepTargetMinutes)
                              .clamp(0.0, 1.0)
                          : 0.0,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _metricTile(
                      context: context,
                      onTap: () =>
                          HealthWellnessSheet.show(context, initialTabIndex: 2),
                      icon: Icons.favorite_rounded,
                      accent: sageAccent,
                      label: l10n.tr('seren_summary_vitals_calm'),
                      value: hrDisplay,
                      sub: l10n.tr('seren_summary_calm_today', {
                        'minutes': today.mindfulMinutes,
                      }),
                      progress: today.mindfulProgress,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Seren Insight Line
              if (!isCompact) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.recessedSurface(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    insight,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],

              // 1-Tap Quick Actions Row
              Row(
                children: [
                  Expanded(
                    child: _quickPillButton(
                      context,
                      icon: Icons.add_rounded,
                      accent: serenAccent,
                      label: l10n.tr('seren_summary_add_1k_steps'),
                      onTap: () => health.addSteps(1000),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _quickPillButton(
                      context,
                      icon: Icons.nightlight_round,
                      accent: serenAccent,
                      label: l10n.tr('seren_summary_log_sleep'),
                      onTap: () =>
                          HealthWellnessSheet.show(context, initialTabIndex: 1),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _quickPillButton(
                      context,
                      icon: Icons.air_rounded,
                      accent: sageAccent,
                      label: l10n.tr('seren_summary_breathe'),
                      onTap: () => SerenBreathingScreen.open(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                key: const Key('seren_summary_open_mental_wellness_btn'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const MentalWellnessScreen(),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: serenAccent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(48, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                icon: const Icon(Icons.spa_rounded, size: 16),
                label: Text(
                  l10n.tr('seren_summary_open_mental_wellness'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                key: const Key('seren_summary_open_relaxation_btn'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SerenRelaxationScreen(),
                    ),
                  );
                },
                style: TextButton.styleFrom(
                  backgroundColor: serenAccent.withValues(alpha: 0.12),
                  foregroundColor: AppColors.textPrimary(context),
                  minimumSize: const Size(48, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                icon: Icon(
                  Icons.surround_sound_rounded,
                  size: 16,
                  color: serenAccent,
                ),
                label: Text(
                  l10n.tr('seren_open_relaxation_sanctuary'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _quickPillButton(
    BuildContext context, {
    required IconData icon,
    required Color accent,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.recessedSurface(context),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: accent),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricTile({
    required BuildContext context,
    required VoidCallback onTap,
    required IconData icon,
    required Color accent,
    required String label,
    required String value,
    required String sub,
    required double progress,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.recessedSurface(context),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 13, color: accent),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textSecondary(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(context),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              style: TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary(context),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 3,
                backgroundColor: AppColors.trackSurface(context),
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
