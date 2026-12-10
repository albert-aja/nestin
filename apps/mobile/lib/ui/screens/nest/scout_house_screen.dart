import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/weather_service.dart';
import '../../../providers/automation_provider.dart';
import '../../../providers/before_you_go_provider.dart';
import '../../../providers/device_control_provider.dart';
import '../../../providers/geofence_provider.dart';
import '../../widgets/before_you_go_weather_banner.dart';
import '../../widgets/oem_hardening_sheet.dart';
import '../../widgets/oem_warning_banner.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../automation/automation_hub_screen.dart';
import '../explore/nestin_discover_screen.dart';
import '../scout/before_you_go_screen.dart';
import '../scout/location_reminders_screen.dart';
import '../scout/phone_modes_screen.dart';
import '../scout/scout_sanctuary_shared.dart';
import '../settings/permission_center_screen.dart';
import 'bird_house_shared.dart';

/// Scout's House — Alive Open-Canvas Sanctuary for Everyday Assistance & Utilities.
class ScoutHouseScreen extends StatefulWidget {
  static const Color scoutColor = AppColors.scout;

  const ScoutHouseScreen({super.key});

  @override
  State<ScoutHouseScreen> createState() => _ScoutHouseScreenState();
}

class _ScoutHouseScreenState extends State<ScoutHouseScreen> {
  WeatherProviderInterface? _weatherService;
  WeatherInfo? _weatherInfo;

  @override
  void initState() {
    super.initState();
    _weatherService =
        tryReadProvider<WeatherProviderInterface>(context) ??
            LocalWeatherService();
    final service = _weatherService;
    if (service is LocalWeatherService) {
      service.addWeatherListener(_onWeatherUpdated);
    }
    _loadWeather();
  }

  void _onWeatherUpdated() {
    if (mounted) _loadWeather();
  }

  Future<void> _loadWeather() async {
    final info =
        await (_weatherService ?? LocalWeatherService()).getCurrentWeather();
    if (mounted) setState(() => _weatherInfo = info);
  }

  @override
  void dispose() {
    final service = _weatherService;
    if (service is LocalWeatherService) {
      service.removeWeatherListener(_onWeatherUpdated);
    }
    super.dispose();
  }

  void _openPermissionsAndBackupSheet(BuildContext context) {
    final l10n = context.l10n;
    final scoutAccent = AppColors.scoutAdaptive(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.sheetSurface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.scrimHandle(sheetCtx),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.tr('house_scout_perm_sheet_title'),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary(sheetCtx),
                ),
              ),
              const SizedBox(height: 8),
              SanctuaryHairlineRow(
                icon: Icons.verified_user_outlined,
                iconColor: AppColors.sageAdaptive(sheetCtx),
                title: l10n.tr('permission_capability_center'),
                subtitle: l10n.tr('inspect_device_support_rationales_os_settings'),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary(sheetCtx),
                ),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PermissionCenterScreen(),
                    ),
                  );
                },
              ),
              SanctuaryHairlineRow(
                icon: Icons.battery_saver_outlined,
                iconColor: scoutAccent,
                title: l10n.tr('house_scout_oem_guard_title'),
                subtitle: l10n.tr('house_scout_oem_guard_sub'),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary(sheetCtx),
                ),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  OemHardeningSheet.show(context);
                },
              ),
              SanctuaryHairlineRow(
                icon: Icons.file_download_outlined,
                iconColor: AppColors.twillAdaptive(sheetCtx),
                title: l10n.tr('export_local_backup_json'),
                subtitle: l10n.tr('download_all_alarms_tasks_notes_journal'),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary(sheetCtx),
                ),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _handleDataExport(context);
                },
              ),
              SanctuaryHairlineRow(
                icon: Icons.restore_page_outlined,
                iconColor: scoutAccent,
                title: l10n.tr('scout_backup_restore_btn'),
                subtitle: l10n.tr('scout_backup_card_sub'),
                showDivider: false,
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary(sheetCtx),
                ),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  final storage = tryReadProvider<StorageService>(context);
                  if (storage != null) {
                    showOfflineBackupRestorePreviewSheet(context, storage);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleDataExport(BuildContext context) {
    final storage = tryReadProvider<StorageService>(context);
    if (storage == null) return;
    showOfflineBackupExportSheet(context, storage);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = AppColors.isDark(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final bygProvider = tryWatchProvider<BeforeYouGoProvider>(context);
    final geofenceProvider = tryWatchProvider<GeofenceProvider>(context);
    final deviceControl = tryWatchProvider<DeviceControlProvider>(context);
    final automation = tryWatchProvider<AutomationProvider>(context);

    final scoutAccent = AppColors.scoutAdaptive(context);
    final armedCount = geofenceProvider?.armedCount ?? 0;
    final activeRules =
        automation?.rules.where((r) => r.isEnabled).length ?? 0;
    final activeModeName = deviceControl?.activePhoneMode?.name;

    return Scaffold(
      key: const Key('scout_house_screen'),
      backgroundColor: AppColors.scaffoldBg(context),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AtmosphericSkyWash.domain(
              tint: AppColors.scout,
              darkTint: AppColors.scoutLight,
            ),
          ),
          SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                SanctuaryHouseHeader(
                  backButtonKey: const Key('scout_house_back_btn'),
                  title: l10n.tr('house_scout_title'),
                  subtitle: l10n.tr('nest_scout_subtitle'),
                  brandUpperLabel: l10n.tr('brand_nestin_upper'),
                ),
                const SizedBox(height: 26),

                // Tier 1+2: BeforeYouGo & Weather Hero + Perched Scout
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _buildHeroCard(
                      context,
                      l10n: l10n,
                      bygProvider: bygProvider,
                      scoutAccent: scoutAccent,
                      isDark: isDark,
                      disableAnimations: disableAnimations,
                    ),
                    SanctuaryPerchedBird(
                      birdKey: const Key('scout_perched_mascot'),
                      assetPath:
                          'assets/mascots/sprites/scout/before_you_go.png',
                      fallbackIcon: Icons.door_front_door_outlined,
                      fallbackColor: scoutAccent,
                    ),
                  ],
                ),

                const SizedBox(height: 10),
                const OemWarningBanner(),
                const SizedBox(height: 22),

                Padding(
                  padding: const EdgeInsets.only(left: 2, bottom: 8),
                  child: Text(
                    l10n.tr('house_scout_section'),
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
                  rowKey: const Key('scout_tool_location'),
                  icon: Icons.location_on_outlined,
                  iconColor: scoutAccent,
                  title: l10n.tr('house_scout_location_title'),
                  trailingValue: l10n.tr(
                    'house_scout_location_sub',
                    {'count': armedCount},
                  ),
                  trailingDotColor: armedCount > 0
                      ? scoutAccent
                      : AppColors.textMuted(context),
                  trailingTabular: true,
                  dividerIndent: 40,
                  onTap: () => LocationRemindersScreen.push(context),
                ),
                SanctuaryHairlineRow(
                  rowKey: const Key('scout_tool_phone_modes'),
                  icon: Icons.shield_moon_outlined,
                  iconColor: scoutAccent,
                  title: l10n.tr('house_scout_modes_title'),
                  trailingValue: activeModeName != null
                      ? l10n.tr('mode_active_label', {'name': activeModeName})
                      : l10n.tr('house_scout_modes_sub'),
                  trailingDotColor: activeModeName != null
                      ? AppColors.sageAdaptive(context)
                      : null,
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PhoneModesScreen(),
                    ),
                  ),
                ),
                SanctuaryHairlineRow(
                  rowKey: const Key('scout_tool_automations'),
                  icon: Icons.auto_awesome_outlined,
                  iconColor: AppColors.twillAdaptive(context),
                  title: l10n.tr('house_scout_auto_title'),
                  trailingValue: l10n.tr(
                    'house_scout_auto_sub',
                    {'count': activeRules},
                  ),
                  trailingDotColor: activeRules > 0
                      ? AppColors.twillAdaptive(context)
                      : AppColors.textMuted(context),
                  trailingTabular: true,
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AutomationHubScreen(),
                    ),
                  ),
                ),
                SanctuaryHairlineRow(
                  rowKey: const Key('scout_tool_permissions_backup'),
                  icon: Icons.verified_user_outlined,
                  iconColor: AppColors.sageAdaptive(context),
                  title: l10n.tr('house_scout_perm_backup_title'),
                  trailingValue: l10n.tr('house_scout_perm_backup_sub'),
                  dividerIndent: 40,
                  onTap: () => _openPermissionsAndBackupSheet(context),
                ),
                SanctuaryHairlineRow(
                  rowKey: const Key('scout_tool_weekend_generator'),
                  icon: Icons.explore_outlined,
                  iconColor: scoutAccent,
                  title: l10n.tr('house_scout_weekend_title'),
                  trailingValue: l10n.tr('house_scout_weekend_sub'),
                  showDivider: false,
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const NestinDiscoverScreen(),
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

  Widget _buildHeroCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required BeforeYouGoProvider? bygProvider,
    required Color scoutAccent,
    required bool isDark,
    required bool disableAnimations,
  }) {
    final weather = bygProvider?.currentWeather ?? _weatherInfo;
    final preset = bygProvider?.activePreset;
    final visual = weather != null
        ? BeforeYouGoWeatherBanner.resolveWeatherVisual(context, weather)
        : null;

    return Container(
      key: const Key('scout_house_hero_card'),
      decoration: AppColors.sanctuaryHeroForScout(context, radius: 22),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: CustomPaint(
          painter: AtmosphericBackdropPainter(
            style: AtmosphericBackdropStyle.denimSkyClouds,
            isDark: isDark,
            disableAnimations: disableAnimations,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 88),
                  child: BirdStatusPill(
                    pillKey: const Key('scout_hero_label_pill'),
                    label: l10n.tr('house_scout_hero_title'),
                    dotColor: visual?.color ?? scoutAccent,
                    onTintedHero: true,
                  ),
                ),
                const SizedBox(height: 12),
                if (weather != null) ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 82),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (visual != null)
                          Icon(visual.icon, color: visual.color, size: 22),
                        Text(
                          '${weather.temperatureCelsius.round()}°C',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.6,
                            color: AppColors.textPrimary(context),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          weather.condition,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    weather.advice,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ],
                if (bygProvider != null) ...[
                  const SizedBox(height: 12),
                  BeforeYouGoWeatherBanner(
                    provider: bygProvider,
                    compact: true,
                    borderless: true,
                    barePills: true,
                    stripTintColor: scoutAccent,
                  ),
                ],
                if (preset != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    '${preset.name} · ${l10n.tr('nest_pill_scout_ready', {'checked': preset.checkedCount, 'total': preset.totalCount})}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary(context),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('scout_hero_open_checklist_btn'),
                        onPressed: () => BeforeYouGoScreen.push(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: scoutAccent,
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
                        icon: const Icon(Icons.checklist_rtl_rounded, size: 17),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            l10n.tr('house_scout_open_checklist'),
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
                    if (bygProvider != null &&
                        preset != null &&
                        !preset.allChecked &&
                        preset.totalCount > 0) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextButton(
                          key: const Key('scout_hero_mark_ready_btn'),
                          onPressed: () async {
                            HapticFeedback.lightImpact();
                            await bygProvider.markPresetAllReady(preset.id);
                          },
                          style: TextButton.styleFrom(
                            backgroundColor: AppColors.tintedHeroSecondaryPillBg(
                              context,
                              scoutAccent,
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
                              l10n.tr('house_scout_mark_ready'),
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color:
                                    AppColors.tintedHeroSecondaryPillFg(context),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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
