import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/services/ambient_sound_service.dart';
import '../../../providers/alarm_provider.dart';
import '../../../providers/caffeine_provider.dart';
import '../../../providers/hydration_provider.dart';
import '../../../providers/medication_provider.dart';
import '../../../providers/seren_relaxation_provider.dart';
import '../../../providers/sleep_wellness_provider.dart';
import '../../../providers/wearable_provider.dart';
import '../../widgets/mascot_milestone_stamp_overlay.dart';
import '../../widgets/wearable_sync_sheet.dart';
import '../seren/comfort_and_habits_screen.dart';
import '../seren/mental_wellness_screen.dart';
import '../seren/seren_breathing_screen.dart';
import '../seren/seren_caffeine_screen.dart';
import '../seren/seren_health_screen.dart';
import '../seren/seren_hydration_screen.dart';
import '../seren/seren_medication_screen.dart';
import '../seren/seren_relaxation_screen.dart';
import '../seren/seren_sleep_screen.dart';
import 'bird_house_shared.dart';

/// Seren's House — Personal Wellness, Calm Support & Body Care.
///
/// Strictly unlocked even when Diary PIN/Biometric lock is active, with zero
/// guilt, zero scores, and zero streak metrics anywhere in Seren's sanctuary.
class SerenHouseScreen extends StatelessWidget {
  static const Color serenColor = AppColors.seren;

  const SerenHouseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hydration = tryWatchProvider<HydrationProvider>(context);
    final sleep = tryWatchProvider<SleepWellnessProvider>(context);
    final alarmProvider = tryWatchProvider<AlarmProvider>(context);
    final med = tryWatchProvider<MedicationProvider>(context);
    final caffeine = tryWatchProvider<CaffeineProvider>(context);
    final relax = tryWatchProvider<SerenRelaxationProvider>(context);

    final serenAccent = AppColors.serenAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);

    final now = DateTime.now();
    String sleepSub = l10n.tr('house_seren_sleep_sub_off');
    if (sleep != null && sleep.isEnabled) {
      final bed = sleep.getTargetBedtime(
        currentTime: now,
        nextAlarmTime: alarmProvider?.nextUpcomingAlarm?.nextOccurrence(now),
      );
      final formatted =
          '${bed.hour.toString().padLeft(2, '0')}:${bed.minute.toString().padLeft(2, '0')}';
      sleepSub = l10n.tr('house_seren_sleep_sub_on', {'time': formatted});
    }

    final hydrationSub = hydration != null
        ? l10n.tr('house_seren_hydration_sub', {
            'glasses': hydration.glassesConsumed,
            'goal': hydration.dailyGoalGlasses,
            'ml': hydration.currentMilliliters,
          })
        : l10n.tr('water_goal');

    final medSub = med != null && med.todayDosesTotalCount > 0
        ? l10n.tr('house_seren_med_sub', {
            'taken': med.todayDosesTakenCount,
            'total': med.todayDosesTotalCount,
          })
        : l10n.tr('house_seren_med_empty');

    final caffeineSub = l10n.tr(
      'house_seren_caffeine_sub',
      {'mg': caffeine?.todayTotalMg ?? 0},
    );

    return Scaffold(
      key: const Key('seren_house_screen'),
      backgroundColor: AppColors.scaffoldBg(context),
      appBar: AppBar(
        backgroundColor: AppColors.scaffoldBg(context),
        surfaceTintColor: Colors.transparent,
        titleSpacing: 4,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.tr('house_seren_title'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(context),
              ),
            ),
            Text(
              l10n.tr('nest_seren_subtitle'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          _buildMentalWellnessHero(context, l10n, serenAccent),
          const SizedBox(height: 12),
          _buildRelaxAudioBar(context, l10n, relax, sleep, serenAccent, sageAccent),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              l10n.tr('house_seren_body_care'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(context),
              ),
            ),
          ),
          BirdToolGrid(
            tiles: [
              BirdToolTile(
                tileKey: const Key('seren_tool_sleep'),
                title: l10n.tr('house_seren_sleep_title'),
                subtitle: sleepSub,
                icon: Icons.nightlight_round,
                accentColor: serenAccent,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SerenSleepScreen(),
                  ),
                ),
              ),
              BirdToolTile(
                tileKey: const Key('seren_tool_hydration'),
                title: l10n.tr('house_seren_hydration_title'),
                subtitle: hydrationSub,
                icon: Icons.water_drop_rounded,
                accentColor: sageAccent,
                trailingBadge: hydration != null
                    ? SizedBox(
                        width: 48,
                        height: 48,
                        child: IconButton(
                          key: const Key('seren_tool_hydration_add_btn'),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          onPressed: () async {
                            HapticFeedback.lightImpact();
                            final met = await hydration.addGlass();
                            if (!context.mounted) return;
                            tryReadProvider<WearableProvider>(context)
                                ?.syncHydrationToWearable(
                              hydration.currentMilliliters,
                            );
                            if (met) {
                              MascotMilestoneStampOverlay.showSerenRefreshed(
                                context,
                                currentMl: hydration.currentMilliliters,
                                targetMl: hydration.targetMilliliters,
                              );
                            }
                          },
                          icon: Icon(
                            Icons.add_circle_rounded,
                            color: serenAccent,
                            size: 24,
                          ),
                        ),
                      )
                    : null,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SerenHydrationScreen(),
                  ),
                ),
              ),
              BirdToolTile(
                tileKey: const Key('seren_tool_medication'),
                title: l10n.tr('house_seren_med_title'),
                subtitle: medSub,
                icon: Icons.medication_rounded,
                accentColor: serenAccent,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SerenMedicationScreen(),
                  ),
                ),
              ),
              BirdToolTile(
                tileKey: const Key('seren_tool_caffeine'),
                title: l10n.tr('house_seren_caffeine_title'),
                subtitle: caffeineSub,
                icon: Icons.coffee_rounded,
                accentColor: sageAccent,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SerenCaffeineScreen(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildHealthAndWearablesTile(context, l10n, serenAccent, sageAccent),
        ],
      ),
    );
  }

  Widget _buildMentalWellnessHero(
    BuildContext context,
    AppLocalizations l10n,
    Color serenAccent,
  ) {
    return Container(
      key: const Key('seren_house_mental_hero'),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      decoration: birdHouseCardDecoration(
        context,
        heroTintColor: serenColor,
        radius: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.tr('house_seren_hero_title'),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.tr('house_seren_hero_subtitle'),
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      serenAccent.withValues(alpha: 0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: BirdHeroSpriteHalo(
                  assetPath: 'assets/mascots/sprites/seren/peace.png',
                  accentColor: serenAccent,
                  fallbackIcon: Icons.spa_rounded,
                  size: 80,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('seren_hero_open_support_btn'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const MentalWellnessScreen(),
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: serenAccent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(Icons.spa_rounded, size: 17),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.tr('house_seren_hero_cta'),
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextButton.icon(
                  key: const Key('seren_hero_quick_breath_btn'),
                  onPressed: () => SerenBreathingScreen.open(
                    context,
                    initialSessionId: 'breath_coherent',
                    initialDurationMinutes: 1,
                    autoStart: true,
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: serenAccent.withValues(alpha: 0.12),
                    foregroundColor: AppColors.textPrimary(context),
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: Icon(
                    Icons.air_rounded,
                    size: 17,
                    color: serenAccent,
                  ),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.tr('house_seren_hero_quick_breath'),
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(
            height: 1,
            thickness: 0.5,
            color: AppColors.divider(context),
          ),
          const SizedBox(height: 4),
          InkWell(
            key: const Key('seren_hero_comfort_habits_footer'),
            borderRadius: BorderRadius.circular(12),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ComfortAndHabitsScreen(),
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.bookmark_border_rounded,
                      size: 18,
                      color: serenAccent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.tr('house_seren_comfort_habits_footer'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 19,
                      color: AppColors.textSecondary(context),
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

  Widget _buildRelaxAudioBar(
    BuildContext context,
    AppLocalizations l10n,
    SerenRelaxationProvider? relax,
    SleepWellnessProvider? sleep,
    Color serenAccent,
    Color sageAccent,
  ) {
    final isDark = AppColors.isDark(context);
    final isSleepPlaying = sleep != null && sleep.isWindDownAudioPlaying;
    final isAnyPlaying = (relax?.isMixerPlaying ?? false) || isSleepPlaying;

    return Container(
      key: const Key('seren_relax_audio_card'),
      padding: const EdgeInsets.all(16),
      decoration: birdHouseCardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            key: const Key('seren_relax_bar'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SerenRelaxationScreen(),
              ),
            ),
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: Image.asset(
                      'assets/mascots/sprites/seren/headphones_bliss.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.surround_sound_rounded,
                        color: serenAccent,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.tr('house_seren_relax_title'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isAnyPlaying
                              ? l10n.tr('house_seren_relax_playing')
                              : l10n.tr('house_seren_relax_idle'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary(context),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: isSleepPlaying
                ? Container(
                    key: const Key('seren_wind_down_live_strip'),
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: serenAccent.withValues(alpha: isDark ? 0.14 : 0.10),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: sageAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.tr('seren_playing_timer_strip', {
                              'time': sleep.formattedRemainingTime,
                            }),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(context),
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        TextButton.icon(
                          key: const Key('seren_quick_stop_audio_btn'),
                          onPressed: () => sleep.stopWindDownAudio(),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            foregroundColor: AppColors.textPrimary(context),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          icon: Icon(
                            Icons.stop_circle_outlined,
                            size: 18,
                            color: serenAccent,
                          ),
                          label: Text(
                            l10n.tr('seren_mini_player_stop'),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Row(
                    key: const Key('seren_wind_down_quick_pills'),
                    children: [
                      Expanded(
                        child: InkWell(
                          key: const Key('seren_quick_rain_btn'),
                          onTap: sleep == null
                              ? null
                              : () {
                                  sleep.startWindDownAudio(
                                    soundType: AmbientSoundType.rain,
                                    durationMinutes: 30,
                                  );
                                },
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.scout.withValues(
                                alpha: isDark ? 0.14 : 0.10,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.water_drop_rounded,
                                  size: 15,
                                  color: AppColors.scoutAdaptive(context),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    l10n.tr('k_1_tap_30m_rain'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary(context),
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          key: const Key('seren_quick_forest_btn'),
                          onTap: sleep == null
                              ? null
                              : () {
                                  sleep.startWindDownAudio(
                                    soundType: AmbientSoundType.forest,
                                    durationMinutes: 30,
                                  );
                                },
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.semanticSage.withValues(
                                alpha: isDark ? 0.14 : 0.10,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.park_rounded,
                                  size: 15,
                                  color: sageAccent,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    l10n.tr('k_1_tap_30m_forest'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary(context),
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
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

  Widget _buildHealthAndWearablesTile(
    BuildContext context,
    AppLocalizations l10n,
    Color serenAccent,
    Color sageAccent,
  ) {
    final isDark = AppColors.isDark(context);

    return InkWell(
      key: const Key('seren_tool_health_wearables'),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const SerenHealthScreen(),
        ),
      ),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.all(16),
        decoration: birdHouseCardDecoration(context, radius: 20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: sageAccent.withValues(
                  alpha: isDark ? 0.16 : 0.11,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.favorite_rounded,
                color: sageAccent,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr('house_seren_health_wearables'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.tr('house_seren_health_sub'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              key: const Key('seren_tool_wearables_btn'),
              onTap: () => WearableSyncSheet.show(context),
              borderRadius: BorderRadius.circular(999),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Center(
                  child: BirdStatusPill(
                    label: l10n.tr('house_seren_wearable_btn'),
                    dotColor: sageAccent,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
