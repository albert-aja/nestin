import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/l10n/app_language.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/user_preferences.dart';
import '../../../data/models/challenge_profile.dart';
import '../../../data/services/widget_sync_service.dart';
import '../../../providers/alarm_provider.dart';
import '../../../providers/before_you_go_provider.dart';
import '../../../providers/caffeine_provider.dart';
import '../../../providers/health_wellness_provider.dart';
import '../../../providers/hydration_provider.dart';
import '../../../providers/inspiration_provider.dart';
import '../../../providers/medication_provider.dart';
import '../../../providers/reading_provider.dart';
import '../../../providers/reminder_provider.dart';
import '../../../providers/routine_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/sleep_wellness_provider.dart';
import '../../../providers/sound_provider.dart';
import '../../../data/models/wearable_source.dart';
import '../../../providers/wearable_provider.dart';
import '../../../providers/oem_hardening_provider.dart';
import '../../../providers/geofence_provider.dart';
import '../../../providers/money_provider.dart';
import '../../../providers/device_control_provider.dart';
import '../../../data/models/location_reminder.dart';
import '../../../data/models/mascot_companion.dart';
import '../../widgets/wearable_sync_sheet.dart';
import '../../widgets/oem_hardening_sheet.dart';
import '../../widgets/money/money_editor_dialogs.dart';
import '../../widgets/nestin_brand_header.dart';
import '../../widgets/security_pin_gate_sheet.dart';
import '../../widgets/treehouse_long_press_picker_sheet.dart';
import '../nest/treehouse_painters.dart';
import '../splash/seasonal_loading_theme.dart';
import '../../widgets/nestin_account_sheet.dart';
import '../alarms/sound_picker_sheet.dart';
import '../discipline/digital_discipline_screen.dart';
import '../scout/location_reminders_screen.dart';
import '../scout/phone_modes_screen.dart';
import '../automation/automation_hub_screen.dart';
import 'permission_center_screen.dart';
import 'wallpaper_studio_screen.dart';
import '../onboarding/mascot_onboarding_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Widget _buildWallpaperStudioEntryTile(
    BuildContext context,
    SettingsProvider provider,
    AppLocalizations l10n,
  ) {
    final prefs = provider.preferences;
    final activeSpec = SeasonalSplashResolver.resolve(
      override: prefs.seasonalSplashOverride,
      customPhotoPath: prefs.customSplashPhotoPath,
      remotePackSlug: prefs.activeRemoteSplashPackSlug,
      installedRemotePackPaths: prefs.installedRemoteSplashPackPaths,
    );
    final activeLabel = provider.hasCustomSplashPhoto
        ? l10n.tr('splash_custom_photo_card_title')
        : (prefs.activeRemoteSplashPackSlug != null &&
                RemoteHolidayWallpaperCatalog.bySlug(
                      prefs.activeRemoteSplashPackSlug,
                    ) !=
                    null
            ? l10n.tr(
                RemoteHolidayWallpaperCatalog.bySlug(
                  prefs.activeRemoteSplashPackSlug,
                )!
                    .titleKey,
              )
            : (prefs.seasonalSplashOverride == null
                ? l10n.tr('splash_season_opt_auto')
                : l10n.tr(prefs.seasonalSplashOverride!.labelKey)));

    final customPath = activeSpec.customWallpaperFilePath;
    Widget thumb;
    if (customPath != null &&
        customPath.isNotEmpty &&
        File(customPath).existsSync()) {
      thumb = Image.file(
        File(customPath),
        width: 44,
        height: 44,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(Icons.wallpaper_rounded),
      );
    } else if (activeSpec.wallpaperAsset != null) {
      thumb = Image.asset(
        activeSpec.wallpaperAsset!,
        width: 44,
        height: 44,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(Icons.wallpaper_rounded),
      );
    } else {
      thumb = Container(
        width: 44,
        height: 44,
        color: activeSpec.accentColor.withValues(alpha: 0.16),
        child: Icon(Icons.wallpaper_rounded, color: activeSpec.accentColor),
      );
    }

    return ListTile(
      key: const Key('settings_seasonal_splash_tile'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(width: 44, height: 44, child: thumb),
      ),
      title: Text(
        l10n.tr('wp_studio_title'),
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary(context),
        ),
      ),
      subtitle: Text(
        l10n.tr('wp_studio_settings_entry_desc', {
          'active': activeLabel,
          'count': provider.installedRemoteSplashPackSlugs.length,
        }),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12.5,
          color: AppColors.textSecondary(context),
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: AppColors.textSecondary(context),
      ),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const WallpaperStudioScreen(),
          ),
        );
      },
    );
  }

  void _tryRescheduleNotificationsForLanguage(BuildContext context) {
    void tryRun<T>(void Function(T) action) {
      try {
        action(context.read<T>());
      } on ProviderNotFoundException catch (_) {}
    }

    tryRun<AlarmProvider>((p) => p.rescheduleNotifications());
    tryRun<ReminderProvider>((p) => p.rescheduleNotifications());
    tryRun<MedicationProvider>((p) => p.rescheduleNotifications());
    tryRun<SleepWellnessProvider>((p) => p.syncWindDownSchedule());
    tryRun<HydrationProvider>((p) => p.refreshReminders());
    tryRun<CaffeineProvider>((p) => p.syncCurfewNotification());
    tryRun<HealthWellnessProvider>((p) => p.refreshMoveReminder());
    tryRun<ReadingProvider>((p) => p.syncEveningReminder());
    tryRun<BeforeYouGoProvider>((p) => p.rescheduleAllNotifications());
    tryRun<InspirationProvider>((p) => p.rescheduleNotificationsIfEnabled());
  }

  void _showGlobalChallengeEditor(
      BuildContext context, SettingsProvider provider) {
    final l10n = context.l10n;
    var profile = provider.globalChallengeProfile;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
                left: 20,
                right: 20,
                top: 20,
              ),
              decoration: BoxDecoration(
                color: AppColors.sheetSurface(context),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.tr('global_challenge_profile'),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border:
                            Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        l10n.tr('global_challenge_banner'),
                        style: const TextStyle(fontSize: 12, color: AppColors.accent),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      title: Text(l10n.tr('wake_up_challenge_active')),
                      value: profile.isEnabled,
                      contentPadding: EdgeInsets.zero,
                      onChanged: (val) {
                        setState(() {
                          profile = profile.copyWith(isEnabled: val);
                        });
                      },
                    ),
                    if (profile.isEnabled) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<ChallengeType>(
                        initialValue: profile.type,
                        decoration: InputDecoration(
                          labelText: l10n.tr('default_challenge_type'),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: ChallengeType.math,
                            child: Text(l10n.tr('challenge_math')),
                          ),
                          DropdownMenuItem(
                            value: ChallengeType.memory,
                            child: Text(l10n.tr('challenge_memory')),
                          ),
                          DropdownMenuItem(
                            value: ChallengeType.typing,
                            child: Text(l10n.tr('challenge_typing')),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => profile = profile.copyWith(type: val));
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<ChallengeDifficulty>(
                        initialValue: profile.difficulty,
                        decoration: InputDecoration(
                          labelText: l10n.tr('default_difficulty'),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: ChallengeDifficulty.easy,
                            child: Text(l10n.tr('difficulty_easy')),
                          ),
                          DropdownMenuItem(
                            value: ChallengeDifficulty.medium,
                            child: Text(l10n.tr('difficulty_medium')),
                          ),
                          DropdownMenuItem(
                            value: ChallengeDifficulty.hard,
                            child: Text(l10n.tr('difficulty_hard')),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() =>
                                profile = profile.copyWith(difficulty: val));
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: profile.questionsCount,
                        decoration: InputDecoration(
                          labelText: l10n.tr('questions_rounds'),
                        ),
                        items: [1, 2, 3, 5].map((cnt) {
                          return DropdownMenuItem(
                            value: cnt,
                            child: Text(
                              l10n.tr('msg', {'cnt': cnt, 'cnt_Rounds': cnt == 1 ? 'Round' : 'Rounds'}),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() =>
                                profile = profile.copyWith(questionsCount: val));
                          }
                        },
                      ),
                      SwitchListTile(
                        title: Text(l10n.tr('allow_snooze_challenge')),
                        value: profile.allowSnoozeDuringChallenge,
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) {
                          setState(() {
                            profile = profile.copyWith(
                                allowSnoozeDuringChallenge: val);
                          });
                        },
                      ),
                    ],
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () {
                        provider.updateGlobalChallengeProfile(profile);
                        Navigator.of(context).pop();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        l10n.tr('save_global_profile'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = Provider.of<SettingsProvider>(context);
    final prefs = provider.preferences;
    final globalProfile = prefs.globalChallengeProfile;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg(context),
      appBar: AppBar(
        backgroundColor: AppColors.scaffoldBg(context),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(l10n.tr('settings')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          NestinBrandHeader(
            subtitle: l10n.tr('settings_subtitle'),
          ),
          const SizedBox(height: 16),

          // Wake-Up Challenge Global Defaults Card
          _sanctuaryCard(
            context,
            child: InkWell(
              onTap: () => _showGlobalChallengeEditor(context, provider),
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.psychology_rounded,
                              color: AppColors.accent, size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.tr('global_challenge_profile'),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                l10n.tr('global_challenge_subtitle'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: AppColors.textSecondary(context)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.elevatedSurface(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              globalProfile.isEnabled
                                  ? l10n.tr('rounds', {'globalProfile_typeLabel': globalProfile.typeLabel, 'globalProfile_difficultyLabel': globalProfile.difficultyLabel, 'globalProfile_questionsCount': globalProfile.questionsCount})
                                  : l10n.tr('disabled_by_default'),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: globalProfile.isEnabled
                                    ? AppColors.adaptive(
                                        context,
                                        dark: AppColors.accent,
                                        light: AppColors.twillDeep,
                                      )
                                    : AppColors.textSecondary(context),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.tr('edit'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.adaptive(
                                context,
                                dark: AppColors.primaryLight,
                                light: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // General Preferences
          Text(
            l10n.tr('general_preferences'),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _sanctuaryCard(
            context,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.translate_rounded),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.tr('language_title'),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  l10n.tr('language_subtitle'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: AppLanguage.values.map((lang) {
                          final selected = prefs.language == lang;
                          return ChoiceChip(
                            label: Text('${lang.flag} ${lang.nativeName}'),
                            selected: selected,
                            selectedColor:
                                AppColors.accent.withValues(alpha: 0.22),
                            backgroundColor: AppColors.elevatedSurface(context),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? AppColors.accent
                                  : AppColors.textSecondary(context),
                            ),
                            side: BorderSide(
                              color: selected
                                  ? AppColors.accent
                                  : Colors.transparent,
                            ),
                            onSelected: (val) async {
                              if (val) {
                                await provider.setLanguage(lang);
                                if (context.mounted) {
                                  _tryRescheduleNotificationsForLanguage(
                                    context,
                                  );
                                }
                              }
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                Divider(height: 0.5, thickness: 0.5, color: AppColors.hairline(context)),
                SwitchListTile(
                  secondary: const Icon(Icons.schedule_rounded),
                  title: Text(l10n.tr('time_format_24h')),
                  subtitle: Text(l10n.tr('time_format_subtitle')),
                  value: prefs.use24Hour,
                  onChanged: (val) => provider.toggle24Hour(val),
                ),
                Divider(height: 0.5, thickness: 0.5, color: AppColors.hairline(context)),
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: Text(l10n.tr('theme_mode')),
                  subtitle: Text(l10n.themeModeLabel(prefs.themeMode).toUpperCase()),
                  trailing: DropdownButton<ThemeMode>(
                    value: prefs.themeMode,
                    underline: const SizedBox(),
                    items: [
                      DropdownMenuItem(
                        value: ThemeMode.dark,
                        child: Text(l10n.tr('theme_dark')),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.light,
                        child: Text(l10n.tr('theme_light')),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.system,
                        child: Text(l10n.tr('theme_system')),
                      ),
                    ],
                    onChanged: (mode) {
                      if (mode != null) provider.setThemeMode(mode);
                    },
                  ),
                ),
                Divider(height: 0.5, thickness: 0.5, color: AppColors.hairline(context)),
                Padding(
                  key: const Key('settings_splash_speed_tile'),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.speed_rounded,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.tr('splash_speed_title'),
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  prefs.splashSpeed.localizedDescription(l10n),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.only(left: 40),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.elevatedSurface(context),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.border(context),
                            ),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<SplashSpeed>(
                              key: const Key('settings_splash_speed_dropdown'),
                              value: prefs.splashSpeed,
                              isExpanded: true,
                              dropdownColor: AppColors.cardSurface(context),
                              items: SplashSpeed.values.map((speed) {
                                return DropdownMenuItem<SplashSpeed>(
                                  value: speed,
                                  child: Text(
                                    speed.localizedShortLabel(l10n),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                              onChanged: (speed) {
                                if (speed != null) {
                                  provider.setSplashSpeed(speed);
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 0.5, thickness: 0.5, color: AppColors.hairline(context)),
                _buildWallpaperStudioEntryTile(context, provider, l10n),
                Divider(height: 0.5, thickness: 0.5, color: AppColors.hairline(context)),
                Padding(
                  key: const Key('settings_treehouse_phase_tile'),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.park_rounded,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.tr('treehouse_phase_setting_title'),
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  prefs.treehousePhaseOverride == null
                                      ? l10n.tr(
                                          'treehouse_phase_setting_auto_desc',
                                        )
                                      : l10n.tr(
                                          'treehouse_phase_setting_override_desc',
                                          {
                                            'phase': l10n.tr(
                                              prefs.treehousePhaseOverride!
                                                  .shortLabelKey,
                                            ),
                                          },
                                        ),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.only(left: 40),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            ChoiceChip(
                              key: const Key(
                                'settings_treehouse_phase_chip_auto',
                              ),
                              label: Text(
                                l10n.tr('treehouse_phase_short_auto'),
                              ),
                              selected: prefs.treehousePhaseOverride == null,
                              selectedColor:
                                  AppColors.accent.withValues(alpha: 0.22),
                              backgroundColor:
                                  AppColors.elevatedSurface(context),
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: prefs.treehousePhaseOverride == null
                                    ? AppColors.accent
                                    : AppColors.textSecondary(context),
                              ),
                              side: BorderSide(
                                color: prefs.treehousePhaseOverride == null
                                    ? AppColors.accent
                                    : Colors.transparent,
                              ),
                              onSelected: (_) =>
                                  provider.setTreehousePhaseOverride(null),
                            ),
                            ...TreehouseDayPhase.values.map((phase) {
                              final selected =
                                  prefs.treehousePhaseOverride == phase;
                              return ChoiceChip(
                                key: Key(
                                  'settings_treehouse_phase_chip_${phase.name}',
                                ),
                                label: Text(l10n.tr(phase.shortLabelKey)),
                                selected: selected,
                                selectedColor:
                                    AppColors.accent.withValues(alpha: 0.22),
                                backgroundColor:
                                    AppColors.elevatedSurface(context),
                                labelStyle: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? AppColors.accent
                                      : AppColors.textSecondary(context),
                                ),
                                side: BorderSide(
                                  color: selected
                                      ? AppColors.accent
                                      : Colors.transparent,
                                ),
                                onSelected: (_) =>
                                    provider.setTreehousePhaseOverride(phase),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 0.5, thickness: 0.5, color: AppColors.hairline(context)),
                SwitchListTile(
                  key: const Key('settings_treehouse_parallax_switch'),
                  secondary: const Icon(Icons.layers_rounded),
                  title: Text(
                    l10n.tr('treehouse_parallax_setting_title'),
                  ),
                  subtitle: Text(
                    l10n.tr('treehouse_parallax_setting_desc'),
                  ),
                  value: prefs.treehouseParallaxEnabled,
                  onChanged: (val) =>
                      provider.setTreehouseParallaxEnabled(val),
                ),
                Divider(height: 0.5, thickness: 0.5, color: AppColors.hairline(context)),
                ListTile(
                  key: const Key('settings_treehouse_long_press_tile'),
                  leading: const Icon(Icons.touch_app_rounded),
                  title: Text(
                    l10n.tr('treehouse_lp_setting_title'),
                  ),
                  subtitle: Text(
                    l10n.tr('treehouse_lp_setting_summary', {
                      'roo': prefs
                          .longPressActionFor(TreehouseBirdRoom.roo)
                          .localizedLabel(l10n),
                      'seren': prefs
                          .longPressActionFor(TreehouseBirdRoom.seren)
                          .localizedLabel(l10n),
                    }),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => TreehouseLongPressPickerSheet.show(context),
                ),
                Divider(height: 0.5, thickness: 0.5, color: AppColors.hairline(context)),
                SwitchListTile(
                  secondary: const Icon(Icons.widgets_rounded),
                  title: Text(
                    l10n.tr('glance_widget_mascots'),
                  ),
                  subtitle: Text(
                    l10n.tr('show_mini_bird_companions_on_alarms'),
                  ),
                  value: prefs.showWidgetMascots,
                  onChanged: (val) async {
                    await provider.toggleWidgetMascots(val);
                    if (!context.mounted) return;
                    try {
                      await WidgetSyncService.instance
                          .syncQuickCapture(showMascots: val);
                    } catch (_) {}
                    if (!context.mounted) return;
                    try {
                      final alarm = context
                          .read<AlarmProvider>()
                          .nextUpcomingAlarm;
                      await WidgetSyncService.instance
                          .syncNextAlarm(alarm, showMascots: val);
                    } catch (_) {}
                    if (!context.mounted) return;
                    try {
                      final routines = context.read<RoutineProvider>().routines;
                      await WidgetSyncService.instance
                          .syncHabits(routines, showMascots: val);
                    } catch (_) {}
                    if (!context.mounted) return;
                    try {
                      final hydration = context.read<HydrationProvider>().data;
                      await WidgetSyncService.instance
                          .syncHydration(hydration, showMascots: val);
                    } catch (_) {}
                  },
                ),
                if (prefs.showWidgetMascots)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.elevatedSurface(context),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.border(context),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _widgetMascotPreviewChip(
                                context,
                                assetPath:
                                    'assets/mascots/sprites/roo/alarm.png',
                                label: l10n.tr('alarms_roo'),
                                accent: AppColors.roo,
                              ),
                              _widgetMascotPreviewChip(
                                context,
                                assetPath:
                                    'assets/mascots/sprites/roo/momentum.png',
                                label: l10n.tr('habits_roo'),
                                accent: AppColors.pippin,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _widgetMascotPreviewChip(
                                context,
                                assetPath:
                                    'assets/mascots/sprites/seren/hydrate.png',
                                label: l10n.tr('hydration_seren'),
                                accent: AppColors.sky,
                              ),
                              _widgetMascotPreviewChip(
                                context,
                                assetPath:
                                    'assets/mascots/sprites/scout/captured.png',
                                label: l10n.tr('capture_flock'),
                                accent: AppColors.scout,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                Divider(height: 0.5, thickness: 0.5, color: AppColors.hairline(context)),
                ListTile(
                  leading: const Icon(Icons.snooze_rounded),
                  title: Text(l10n.tr('default_snooze')),
                  trailing: DropdownButton<int>(
                    value: prefs.defaultSnoozeMinutes,
                    underline: const SizedBox(),
                    items: [5, 9, 10, 15].map((m) {
                      return DropdownMenuItem(
                        value: m,
                        child: Text(
                          l10n.tr('mins', {'m': m}),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) provider.updateDefaultSnooze(val);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Sound Defaults
          Text(
            l10n.tr('audio_volume_defaults'),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _sanctuaryCard(
            context,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          l10n.tr('default_alarm_volume'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${(prefs.defaultVolume * 100).round()}%',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  Slider(
                    value: prefs.defaultVolume,
                    min: 0.1,
                    max: 1.0,
                    divisions: 9,
                    activeColor: AppColors.primary,
                    onChanged: (val) => provider.updateDefaultVolume(val),
                  ),
                  SwitchListTile(
                    title: Text(l10n.tr('gradual_volume_ramp')),
                    subtitle: Text(
                      l10n.tr('rises_over_seconds', {
                        'seconds': prefs.defaultGradualSeconds,
                      }),
                    ),
                    value: prefs.defaultGradualVolume,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) {
                      provider.updateGradualVolume(
                        enabled: val,
                        durationSeconds: prefs.defaultGradualSeconds,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Custom Sound Library Card
          Text(
            l10n.tr('custom_ringtone_library'),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Consumer<SoundProvider>(
            builder: (context, soundProvider, _) {
              final customSounds = soundProvider.customSounds;

              return _sanctuaryCard(
                context,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.audio_file_rounded,
                                color: AppColors.accent, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.tr('imported_audio_files'),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  l10n.tr('custom_in_library', {'customSounds_length': customSounds.length, 'customSounds_sounds': customSounds.length == 1 ? 'sound' : 'sounds'}),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            SoundPickerSheet.show(
                              context,
                              currentSoundId: prefs.defaultSound,
                            );
                          },
                          icon: const Icon(Icons.library_music_rounded, size: 18),
                          label: Text(l10n.tr('manage_import_sounds')),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary(context),
                            side: BorderSide(color: AppColors.border(context)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          // Privacy & Security Lock
          Text(
            l10n.tr('privacy_security_journal'),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _sanctuaryCard(
            context,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.lock_rounded,
                        color: AppColors.accent,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      l10n.tr('lock_private_diary'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      l10n.tr('require_pin_biometric'),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                    value: provider.isDiaryLockEnabled,
                    onChanged: (val) async {
                      if (val && !provider.hasPin) {
                        await SecurityPinGateSheet.verifyOrPrompt(context);
                      } else {
                        provider.toggleDiaryLock(val);
                      }
                    },
                  ),
                  Divider(height: 16, thickness: 0.5, color: AppColors.hairline(context)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.fingerprint_rounded,
                        color: AppColors.primaryLight,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      l10n.tr('biometric_quick_unlock'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      l10n.tr('biometric_subtitle'),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                    value: provider.isBiometricEnabled,
                    onChanged: (val) => provider.toggleBiometric(val),
                  ),
                  Divider(height: 16, thickness: 0.5, color: AppColors.hairline(context)),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.elevatedSurface(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.pin_rounded,
                        color: AppColors.textPrimary(context),
                        size: 20,
                      ),
                    ),
                    title: Text(
                      provider.hasPin
                          ? l10n.tr('change_security_pin_4_8_digits')
                          : l10n.tr('set_security_pin_4_8_digits'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      provider.hasPin
                          ? (provider.hasPinHint
                              ? l10n.tr('pin_clue_configured')
                              : l10n.tr('pin_configured_tap_to_change_or'))
                          : l10n.tr('not_configured_yet'),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary(context),
                    ),
                    onTap: () => SecurityPinGateSheet.setupGlobalPin(context),
                  ),
                  Divider(height: 16, thickness: 0.5, color: AppColors.hairline(context)),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.timer_outlined,
                              color: AppColors.primaryLight,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.tr('diary_auto_lock_timeout'),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  provider.diaryAutoLockDelay
                                      .localizedDescription(l10n),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: DiaryAutoLockDelay.values.map((delay) {
                          final selected =
                              provider.diaryAutoLockDelay == delay;
                          return ChoiceChip(
                            label: Text(delay.localizedLabel(l10n)),
                            selected: selected,
                            selectedColor:
                                AppColors.accent.withValues(alpha: 0.22),
                            backgroundColor:
                                AppColors.elevatedSurface(context),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? AppColors.accent
                                  : AppColors.textSecondary(context),
                            ),
                            side: BorderSide(
                              color: selected
                                  ? AppColors.accent
                                  : Colors.transparent,
                            ),
                            onSelected: (val) {
                              if (val) {
                                provider.updateDiaryAutoLockDelay(delay);
                              }
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                  Divider(height: 16, thickness: 0.5, color: AppColors.hairline(context)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.pippin.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.history_toggle_off_rounded,
                        color: AppColors.pippin,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      l10n.tr('show_throwbacks'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      l10n.tr('show_throwbacks_sub'),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                    value: provider.showThrowbacks,
                    onChanged: (val) => provider.toggleThrowbacks(val),
                  ),
                  Divider(height: 16, thickness: 0.5, color: AppColors.hairline(context)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.twill.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.lightbulb_outline_rounded,
                        color: AppColors.twill,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      l10n.tr('show_journal_prompts'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      l10n.tr('show_journal_prompts_sub'),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                    value: provider.showJournalPrompts,
                    onChanged: (val) => provider.toggleJournalPrompts(val),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Wearable & Health Platforms Integration
          Text(
            l10n.tr('wearable_health_platforms'),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Consumer<WearableProvider>(
            builder: (context, wearable, _) {
              final config = wearable.config;
              return _sanctuaryCard(
                context,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: config.isConnected
                                ? AppColors.success.withValues(alpha: 0.18)
                                : AppColors.accent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.watch_rounded,
                            color: config.isConnected
                                ? AppColors.success
                                : AppColors.accent,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          config.isConnected
                              ? config.selectedPlatform.displayName
                              : l10n.tr('connect_wearable'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          config.isConnected
                              ? l10n.tr('wearable_syncing_sub')
                              : l10n.tr('wearable_platforms_sub'),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textSecondary(context),
                        ),
                        onTap: () => WearableSyncSheet.show(context),
                      ),
                      Divider(height: 16, thickness: 0.5, color: AppColors.hairline(context)),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.electricBlue.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.sync_rounded,
                            color: AppColors.electricBlue,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          l10n.tr('auto_sync_launch'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          l10n.tr('auto_sync_launch_sub'),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                        value: config.autoSyncOnLaunch,
                        onChanged: (val) => wearable.updateConfig(
                          config.copyWith(autoSyncOnLaunch: val),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          // Platform & Reliability Info
          Text(
            l10n.tr('platform_system_reliability'),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Consumer<OemHardeningProvider>(
            builder: (context, oem, _) {
              final status = oem.status;
              final isProt = oem.isProtected;

              return _sanctuaryCard(
                context,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      InkWell(
                        onTap: () => OemHardeningSheet.show(context),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isProt
                                ? AppColors.success.withValues(alpha: 0.12)
                                : AppColors.roo.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isProt
                                  ? AppColors.success.withValues(alpha: 0.3)
                                  : AppColors.roo.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isProt
                                    ? Icons.verified_user_rounded
                                    : Icons.warning_amber_rounded,
                                color: isProt
                                    ? AppColors.success
                                    : AppColors.roo,
                                size: 22,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      status.brandDisplayName,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isProt
                                          ? l10n.tr('protected_bg_kill')
                                          : l10n.tr('tap_to_configure', {'status_riskLabel': status.riskLabel}),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isProt
                                            ? AppColors.success
                                            : AppColors.roo,
                                        fontWeight: FontWeight.w600,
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
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: oem.isKeepAliveActive
                                ? AppColors.success.withValues(alpha: 0.18)
                                : AppColors.electricBlue.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.security_rounded,
                            color: oem.isKeepAliveActive
                                ? AppColors.success
                                : AppColors.electricBlue,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          l10n.tr('keep_alive_guard'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          l10n.tr('keep_alive_guard_sub'),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                        value: oem.config.keepAliveEnabledByUser,
                        onChanged: (val) => oem.toggleKeepAliveService(val),
                      ),
                      if (oem.quickSettingsTileStatus.supported) ...[
                        Divider(height: 16, thickness: 0.5, color: AppColors.hairline(context)),
                        Row(
                          children: [
                            Icon(
                              Icons.dashboard_customize_rounded,
                              size: 18,
                              color: AppColors.textSecondary(context),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.tr('quick_settings_tile_nestin_guard'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    oem.quickSettingsTileStatus.isTileAdded
                                        ? l10n.tr('pinned_to_notification_shade')
                                        : oem.quickSettingsTileStatus
                                                .canRequestAdd
                                            ? l10n.tr('toggle_guard_from_android_quick_settings')
                                            : l10n.tr('pull_down_shade_edit_add_nestin'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (oem.quickSettingsTileStatus.isTileAdded)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.success
                                      .withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  l10n.tr('added'),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.success,
                                  ),
                                ),
                              )
                            else if (oem.quickSettingsTileStatus.canRequestAdd)
                              OutlinedButton(
                                onPressed: () async {
                                  final outcome =
                                      await oem.pinQuickSettingsTile();
                                  if (!context.mounted) return;
                                  if (outcome == 'added' ||
                                      outcome == 'already_added') {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          l10n.tr('nestin_guard_tile_ready_in_quick'),
                                        ),
                                      ),
                                    );
                                  }
                                },
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  minimumSize: const Size(0, 30),
                                ),
                                child: Text(
                                  l10n.tr('pin_tile'),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                      Divider(height: 20, thickness: 0.5, color: AppColors.hairline(context)),
                      _statusRow(
                        icon: Icons.notifications_active_outlined,
                        label: l10n.tr('notifications_engine'),
                        value: l10n.tr('active_high_priority'),
                        color: AppColors.success,
                      ),
                      Divider(height: 20, thickness: 0.5, color: AppColors.hairline(context)),
                      _statusRow(
                        icon: Icons.alarm_on_rounded,
                        label: l10n.tr('exact_alarm_scheduling'),
                        value: l10n.tr('enabled_label'),
                        color: AppColors.success,
                      ),
                      Divider(height: 20, thickness: 0.5, color: AppColors.hairline(context)),
                      _statusRow(
                        icon: Icons.battery_charging_full_rounded,
                        label: l10n.tr('background_wakelock'),
                        value: l10n.tr('supported_label'),
                        color: AppColors.accent,
                      ),
                      Builder(
                        builder: (ctx) {
                          GeofenceProvider? geo;
                          try {
                            geo = Provider.of<GeofenceProvider>(ctx);
                          } catch (_) {}
                          if (geo == null) return const SizedBox.shrink();
                          return Column(
                            children: [
                              Divider(height: 20, thickness: 0.5, color: AppColors.hairline(context)),
                              InkWell(
                                onTap: () => LocationRemindersScreen.push(ctx),
                                borderRadius: BorderRadius.circular(10),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: _statusRow(
                                    icon: Icons.location_on_rounded,
                                    label: l10n.tr('scout_native_geofencing'),
                                    value: l10n.tr('armed', {'geo_armedCount': geo.armedCount, 'geo_label': geo.permissionState.label}),
                                    color: geo.permissionState
                                            .isReadyForBackground
                                        ? AppColors.success
                                        : AppColors.scout,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      Builder(
                        builder: (ctx) {
                          MoneyProvider? money;
                          try {
                            money = Provider.of<MoneyProvider>(ctx);
                          } catch (_) {}
                          if (money == null) return const SizedBox.shrink();
                          return Column(
                            children: [
                              Divider(height: 20, thickness: 0.5, color: AppColors.hairline(context)),
                              InkWell(
                                onTap: () => showMoneySettingsDialog(ctx),
                                borderRadius: BorderRadius.circular(10),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: _statusRow(
                                    icon: Icons.account_balance_wallet_rounded,
                                    label: l10n.tr('twill_money_preferences'),
                                    value: l10n.tr('accounts', {'money_symbol': money.currency.symbol, 'money_code': money.currency.code, 'money_length': money.activeAccounts.length}),
                                    color: AppColors.twillAdaptive(context),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      Builder(
                        builder: (ctx) {
                          DeviceControlProvider? dc;
                          try {
                            dc = Provider.of<DeviceControlProvider>(ctx);
                          } catch (_) {}
                          if (dc == null) return const SizedBox.shrink();
                          final missingReq =
                              dc.registry.requiredMissingPermissions.length;
                          final revokedCount =
                              dc.registry.revokedPermissions.length;
                          return Column(
                            children: [
                              Divider(height: 20, thickness: 0.5, color: AppColors.hairline(context)),
                              InkWell(
                                onTap: () {
                                  Navigator.of(ctx).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const PermissionCenterScreen(),
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: _statusRow(
                                    icon: Icons.verified_user_rounded,
                                    label: l10n.tr('permission_capability_center'),
                                    value: revokedCount > 0
                                        ? '$revokedCount Revoked'
                                        : (missingReq > 0
                                            ? '$missingReq Required Missing'
                                            : l10n.tr('inspected', {'dc_toUpperCase': dc.registry.platform.toUpperCase()})),
                                    color: revokedCount > 0
                                        ? AppColors.error
                                        : (missingReq > 0
                                            ? AppColors.warning
                                            : AppColors.success),
                                  ),
                                ),
                              ),
                              Divider(height: 20, thickness: 0.5, color: AppColors.hairline(context)),
                              InkWell(
                                onTap: () {
                                  Navigator.of(ctx).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const DigitalDisciplineScreen(),
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: _statusRow(
                                    icon: Icons.phonelink_lock_rounded,
                                    label: l10n.tr('roo_digital_discipline'),
                                    value:
                                        '${dc.appRules.where((r) => r.isEnabled).length} App Rules',
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              Divider(height: 20, thickness: 0.5, color: AppColors.hairline(context)),
                              InkWell(
                                onTap: () {
                                  Navigator.of(ctx).push(
                                    MaterialPageRoute(
                                      builder: (_) => const PhoneModesScreen(),
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: _statusRow(
                                    icon: Icons.shield_moon_rounded,
                                    label:
                                        l10n.tr('scout_phone_modes_utilities'),
                                    value: dc.activePhoneMode != null
                                        ? '${dc.activePhoneMode!.name} Active'
                                        : l10n.tr('configure'),
                                    color: AppColors.info,
                                  ),
                                ),
                              ),
                              Divider(height: 20, thickness: 0.5, color: AppColors.hairline(context)),
                              InkWell(
                                onTap: () {
                                  Navigator.of(ctx).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const AutomationHubScreen(),
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: _statusRow(
                                    icon: Icons.auto_awesome_rounded,
                                    label: l10n.tr('nestin_automation_engine'),
                                    value: l10n.tr('configure'),
                                    color: AppColors.accent,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          // Optional Account & Guest Migration
          Text(
            l10n.tr('optional_cloud_identity'),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          const NestinAccountSettingsTile(),
          const SizedBox(height: 20),

          // Companion Guide & Onboarding Tour
          Text(
            l10n.tr('companion_flock_guide'),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _sanctuaryCard(
            context,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.groups_2_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.tr('meet_the_6_bird_companions'),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              l10n.tr('explore_roo_scout_seren_pippin_twill'),
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: NestinFlock.companions
                        .map(
                          (bird) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: bird.accentColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: bird.accentColor.withValues(alpha: 0.32),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Image.asset(
                                  bird.primarySpriteAsset,
                                  width: 20,
                                  height: 20,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => Icon(
                                    bird.fallbackIcon,
                                    size: 16,
                                    color: bird.accentColor,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  bird.name,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.adaptive(
                                      context,
                                      dark: bird.accentColor,
                                      light: bird.lightInkColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    key: const Key('settings_replay_mascot_tour_button'),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              const MascotOnboardingScreen(isReplay: true),
                        ),
                      );
                    },
                    icon: const Icon(Icons.replay_circle_filled_rounded,
                        size: 18),
                    label: Text(
                      l10n.tr('replay_onboarding_tour'),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary(context),
                      side: BorderSide(color: AppColors.border(context)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // About Nestin Card
          _sanctuaryCard(
            context,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/logo.jpg',
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 52,
                        height: 52,
                        color: AppColors.primary,
                        child: const Icon(Icons.home_rounded, color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Nestin',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          l10n.tr('about_version'),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.tr('about_tagline'),
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _sanctuaryCard(
    BuildContext context, {
    required Widget child,
  }) {
    return Container(
      decoration: AppColors.sanctuaryHeroCardDecoration(context, radius: 20),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }

  Widget _statusRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _widgetMascotPreviewChip(
    BuildContext context, {
    required String assetPath,
    required String label,
    required Color accent,
  }) {
    return Expanded(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 26,
            height: 26,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.14),
              border: Border.all(color: accent.withValues(alpha: 0.42)),
            ),
            child: Image.asset(
              assetPath,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Icon(
                Icons.flutter_dash_rounded,
                size: 14,
                color: accent,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
