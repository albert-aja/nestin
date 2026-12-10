import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/seren_relaxation_models.dart';
import '../../../data/services/ambient_sound_service.dart';
import '../../../providers/alarm_provider.dart';
import '../../../providers/caffeine_provider.dart';
import '../../../providers/hydration_provider.dart';
import '../../../providers/medication_provider.dart';
import '../../../providers/seren_relaxation_provider.dart';
import '../../../providers/sleep_wellness_provider.dart';
import '../../../providers/wearable_provider.dart';
import '../../widgets/mascot_milestone_stamp_overlay.dart';
import '../../widgets/sanctuary_primitives.dart';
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

/// Seren's House — Alive Open-Canvas Sanctuary for Wellness, Calm & Body Care.
///
/// Strictly unlocked even when Diary PIN/Biometric lock is active, with zero
/// guilt, zero scores, and zero streak metrics anywhere in Seren's sanctuary.
class SerenHouseScreen extends StatelessWidget {
  static const Color serenColor = AppColors.seren;

  const SerenHouseScreen({super.key});

  String _resolveActiveMixTitle(
    AppLocalizations l10n,
    SerenRelaxationProvider? relax,
    SleepWellnessProvider? sleep,
  ) {
    if (sleep != null && sleep.isWindDownAudioPlaying) {
      return sleep.activeAmbientSound.localizedLabel(l10n);
    }
    if (relax == null) {
      return l10n.tr('house_seren_relax_default_mix');
    }
    final presetId = relax.activeSoundscapeId;
    if (presetId != null && presetId.isNotEmpty) {
      for (final p in [
        ...relax.curatedPresets,
        ...relax.customSoundscapes,
      ]) {
        if (p.id == presetId) return p.displayName;
      }
    }
    if (relax.activeTracks.isNotEmpty) {
      final firstId = relax.activeTracks.first.soundId;
      if (firstId == 'rain' && relax.activeTracks.length == 1 && !relax.isMixerPlaying) {
        return l10n.tr('house_seren_relax_default_mix');
      }
      return SerenRelaxationCatalog.soundById(firstId).title;
    }
    return l10n.tr('house_seren_relax_default_mix');
  }

  String _resolveRelaxSubtitle(
    AppLocalizations l10n,
    SerenRelaxationProvider? relax,
    SleepWellnessProvider? sleep,
  ) {
    if (sleep != null && sleep.isWindDownAudioPlaying) {
      return l10n.tr('seren_playing_timer_strip', {
        'time': sleep.formattedRemainingTime,
      });
    }
    if (relax != null && relax.isTimerActive) {
      return l10n.tr('seren_playing_timer_strip', {
        'time': relax.formattedTimerRemaining,
      });
    }
    if (relax != null && relax.isMixerPlaying) {
      return l10n.tr('house_seren_relax_playing');
    }
    return l10n.tr('house_seren_relax_mix_sub');
  }

  double _resolveRelaxProgress(
    SerenRelaxationProvider? relax,
    SleepWellnessProvider? sleep,
  ) {
    if (sleep != null && sleep.isWindDownAudioPlaying) {
      return sleep.audioProgress.clamp(0.05, 1.0);
    }
    if (relax != null && relax.isTimerActive && relax.timerTotalSeconds > 0) {
      final elapsed = relax.timerTotalSeconds - relax.timerRemainingSeconds;
      return (elapsed / relax.timerTotalSeconds).clamp(0.05, 1.0);
    }
    if (relax != null && relax.isMixerPlaying) {
      return 0.62;
    }
    return 0.34;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = AppColors.isDark(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final hydration = tryWatchProvider<HydrationProvider>(context);
    final sleep = tryWatchProvider<SleepWellnessProvider>(context);
    final alarmProvider = tryWatchProvider<AlarmProvider>(context);
    final med = tryWatchProvider<MedicationProvider>(context);
    final caffeine = tryWatchProvider<CaffeineProvider>(context);
    final relax = tryWatchProvider<SerenRelaxationProvider>(context);

    final serenAccent = AppColors.serenAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);

    final now = DateTime.now();
    String sleepValue = l10n.tr('house_seren_sleep_sub_off');
    if (sleep != null && sleep.isEnabled) {
      final bed = sleep.getTargetBedtime(
        currentTime: now,
        nextAlarmTime: alarmProvider?.nextUpcomingAlarm?.nextOccurrence(now),
      );
      final formatted =
          '${bed.hour.toString().padLeft(2, '0')}:${bed.minute.toString().padLeft(2, '0')}';
      sleepValue = formatted;
    }

    final hydrationValue = hydration != null
        ? l10n.tr('glasses', {
            'hydration_glassesConsumed': hydration.glassesConsumed,
            'hydration_dailyGoalGlasses': hydration.dailyGoalGlasses,
          })
        : '0/8';

    final String medValue;
    if (med != null && med.todayDosesTotalCount > 0) {
      if (med.todayDosesTakenCount >= med.todayDosesTotalCount) {
        medValue = l10n.tr('house_seren_med_all_taken');
      } else {
        medValue = l10n.tr('house_seren_med_sub', {
          'taken': med.todayDosesTakenCount,
          'total': med.todayDosesTotalCount,
        });
      }
    } else {
      medValue = l10n.tr('house_seren_med_empty');
    }

    final totalMg = caffeine?.todayTotalMg ?? 0;
    final caffeineValue = totalMg == 0
        ? l10n.tr('house_seren_caffeine_clear')
        : l10n.tr('house_seren_caffeine_sub', {'mg': totalMg});

    return Scaffold(
      key: const Key('seren_house_screen'),
      backgroundColor: AppColors.scaffoldBg(context),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AtmosphericSkyWash.domain(
              tint: AppColors.seren,
              darkTint: AppColors.serenLight,
            ),
          ),
          SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                // Minimal Top Bar: Back arrow + quiet uppercase NESTIN label
                Row(
                  children: [
                    BackButton(
                      key: const Key('seren_house_back_btn'),
                      color: AppColors.textPrimary(context),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      l10n.tr('brand_nestin_upper'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.6,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ],
                ),

                // Open-Canvas Lavender-Mist Header (generous right reserve for Seren)
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 6, 112, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.tr('house_seren_title'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 27,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.tr('nest_seren_subtitle'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 26),

                // Focal Card 1 + Perched Seren Dove Sprite on top-right edge
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _buildMentalWellnessHero(
                      context,
                      l10n,
                      serenAccent: serenAccent,
                      isDark: isDark,
                      disableAnimations: disableAnimations,
                    ),
                    Positioned(
                      top: -58,
                      right: 12,
                      child: IgnorePointer(
                        child: SizedBox(
                          key: const Key('seren_perched_mascot'),
                          width: 92,
                          height: 92,
                          child: Stack(
                            alignment: Alignment.bottomCenter,
                            children: [
                              Positioned(
                                bottom: 6,
                                child: Container(
                                  width: 52,
                                  height: 9,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    color: Colors.black.withValues(
                                      alpha: isDark ? 0.28 : 0.10,
                                    ),
                                  ),
                                ),
                              ),
                              Image.asset(
                                'assets/mascots/sprites/seren/peace.png',
                                width: 90,
                                height: 90,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.spa_rounded,
                                  size: 46,
                                  color: serenAccent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Focal Card 2: High-Contrast Dark `Relax & Unwind` Audio Player
                _buildDarkRelaxAudioCard(
                  context,
                  l10n: l10n,
                  relax: relax,
                  sleep: sleep,
                  isDark: isDark,
                  disableAnimations: disableAnimations,
                ),

                const SizedBox(height: 26),

                // Tier 3: Unboxed Hairline `Body Care` List
                Padding(
                  padding: const EdgeInsets.only(left: 2, bottom: 8),
                  child: Text(
                    l10n.tr('house_seren_body_care'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ),

                SanctuaryHairlineRow(
                  rowKey: const Key('seren_tool_sleep'),
                  icon: Icons.bedtime_outlined,
                  iconColor: serenAccent,
                  title: l10n.tr('house_seren_sleep_title'),
                  trailingValue: sleepValue,
                  trailingTabular: true,
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SerenSleepScreen(),
                    ),
                  ),
                ),

                SanctuaryHairlineRow(
                  rowKey: const Key('seren_tool_hydration'),
                  icon: Icons.water_drop_outlined,
                  iconColor: serenAccent,
                  title: l10n.tr('house_seren_hydration_title'),
                  trailingValue: hydrationValue,
                  trailingTabular: true,
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SerenHydrationScreen(),
                    ),
                  ),
                  trailing: hydration != null
                      ? InkWell(
                          key: const Key('seren_tool_hydration_add_btn'),
                          borderRadius: BorderRadius.circular(999),
                          onTap: () async {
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
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: serenAccent.withValues(
                                    alpha: isDark ? 0.22 : 0.14,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  l10n.tr('house_seren_hydration_plus_one'),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: serenAccent,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      : null,
                ),

                SanctuaryHairlineRow(
                  rowKey: const Key('seren_tool_medication'),
                  icon: Icons.medication_outlined,
                  iconColor: serenAccent,
                  title: l10n.tr('house_seren_med_title'),
                  trailingValue: medValue,
                  trailingTabular: true,
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SerenMedicationScreen(),
                    ),
                  ),
                ),

                SanctuaryHairlineRow(
                  rowKey: const Key('seren_tool_caffeine'),
                  icon: Icons.coffee_outlined,
                  iconColor: AppColors.echoAdaptive(context),
                  title: l10n.tr('house_seren_caffeine_title'),
                  trailingValue: caffeineValue,
                  trailingTabular: true,
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SerenCaffeineScreen(),
                    ),
                  ),
                ),

                SanctuaryHairlineRow(
                  rowKey: const Key('seren_tool_health_wearables'),
                  icon: Icons.favorite_border_rounded,
                  iconColor: sageAccent,
                  title: l10n.tr('house_seren_health_wearables'),
                  showDivider: false,
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SerenHealthScreen(),
                    ),
                  ),
                  trailing: InkWell(
                    key: const Key('seren_tool_wearables_btn'),
                    onTap: () => WearableSyncSheet.show(context),
                    borderRadius: BorderRadius.circular(999),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      child: Center(
                        child: BirdStatusPill(
                          label: l10n.tr('house_seren_wearable_btn'),
                          dotColor: sageAccent,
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

  Widget _buildMentalWellnessHero(
    BuildContext context,
    AppLocalizations l10n, {
    required Color serenAccent,
    required bool isDark,
    required bool disableAnimations,
  }) {
    return Container(
      key: const Key('seren_house_mental_hero'),
      decoration: AppColors.sanctuaryHeroForSeren(context, radius: 22),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: CustomPaint(
          painter: AtmosphericBackdropPainter(
            style: AtmosphericBackdropStyle.starryTwilight,
            isDark: isDark,
            disableAnimations: disableAnimations,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 88),
                  child: Text(
                    l10n.tr('house_seren_hero_overline'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: serenAccent,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(right: 80),
                  child: Text(
                    l10n.tr('house_seren_hero_cta'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.35,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.tr('house_seren_hero_starry_sub'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: AppColors.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        key: const Key('seren_hero_open_support_btn'),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const MentalWellnessScreen(),
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: serenAccent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            l10n.tr('house_seren_hero_cta'),
                            maxLines: 1,
                            softWrap: false,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextButton(
                        key: const Key('seren_hero_quick_breath_btn'),
                        onPressed: () => SerenBreathingScreen.open(
                          context,
                          initialSessionId: 'breath_coherent',
                          initialDurationMinutes: 1,
                          autoStart: true,
                        ),
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.tintedHeroSecondaryPillBg(
                            context,
                            serenAccent,
                          ),
                          foregroundColor:
                              AppColors.tintedHeroSecondaryPillFg(context),
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            l10n.tr('house_seren_hero_breath_short'),
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color:
                                  AppColors.tintedHeroSecondaryPillFg(context),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(
                  height: 0.5,
                  thickness: 0.5,
                  color: AppColors.hairline(context),
                ),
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.tr('house_seren_comfort_habits_footer'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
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
          ),
        ),
      ),
    );
  }

  Widget _buildDarkRelaxAudioCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required SerenRelaxationProvider? relax,
    required SleepWellnessProvider? sleep,
    required bool isDark,
    required bool disableAnimations,
  }) {
    final isSleepPlaying = sleep != null && sleep.isWindDownAudioPlaying;
    final isAnyPlaying = (relax?.isMixerPlaying ?? false) || isSleepPlaying;
    final mixTitle = _resolveActiveMixTitle(l10n, relax, sleep);
    final mixSub = _resolveRelaxSubtitle(l10n, relax, sleep);
    final progress = _resolveRelaxProgress(relax, sleep);

    const cardTextPrimary = Color(0xFFF7F5F0);
    const cardTextSecondary = Color(0xFFB8B3C6);
    const playOrbColor = Color(0xFFF7F5F0);

    return Container(
      key: const Key('seren_relax_audio_card'),
      decoration: AppColors.darkFocalCardDecoration(context, radius: 22),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: const Key('seren_relax_bar'),
          borderRadius: BorderRadius.circular(22),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const SerenRelaxationScreen(),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.tr('house_seren_relax_overline'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                              color: AppColors.serenLight,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            mixTitle,
                            key: const Key('seren_relax_mix_title'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.25,
                              color: cardTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            mixSub,
                            key: const Key('seren_relax_mix_subtitle'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              color: cardTextSecondary,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    ClipOval(
                      child: SizedBox(
                        width: 54,
                        height: 54,
                        child: CustomPaint(
                          painter: AtmosphericBackdropPainter(
                            style: AtmosphericBackdropStyle.mistyTwilightVignette,
                            isDark: true,
                            disableAnimations: disableAnimations,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: SizedBox(
                          height: 3,
                          child: LinearProgressIndicator(
                            value: progress,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.14),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.serenLight,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Semantics(
                      button: true,
                      label: l10n.tr('house_seren_relax_title'),
                      child: InkWell(
                        key: const Key('seren_relax_play_toggle'),
                        borderRadius: BorderRadius.circular(999),
                        onTap: (relax == null && sleep == null)
                            ? null
                            : () async {
                                HapticFeedback.lightImpact();
                                if (isSleepPlaying) {
                                  await sleep.stopWindDownAudio();
                                } else if (relax != null) {
                                  await relax.toggleMixerPlayback();
                                }
                              },
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: playOrbColor,
                          ),
                          child: Icon(
                            isAnyPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: AppColors.darkFocalAudioCard,
                            size: 26,
                          ),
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
    );
  }
}
