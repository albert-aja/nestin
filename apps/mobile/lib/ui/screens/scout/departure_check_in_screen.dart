import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/before_you_go.dart';
import '../../../data/services/weather_service.dart';
import '../../../providers/before_you_go_provider.dart';
import '../../widgets/before_you_go_weather_banner.dart';
import '../nest/bird_house_shared.dart';
import 'scout_sanctuary_shared.dart';

/// Calm dark-denim sanctuary overlay for opt-in Full-Screen Departure Check-In.
///
/// Can be mounted inside [NestinRootOverlay] when a foreground departure heads-up
/// triggers, or pushed directly via [DepartureCheckInScreen.open] (e.g. from
/// `Test Full-Screen Check-In`).
class DepartureCheckInScreen extends StatelessWidget {
  final DepartureEvent event;
  final bool isRootOverlay;

  const DepartureCheckInScreen({
    super.key,
    required this.event,
    this.isRootOverlay = false,
  });

  static Future<void> open(
    BuildContext context, {
    required DepartureEvent event,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => DepartureCheckInScreen(
          event: event,
          isRootOverlay: false,
        ),
      ),
    );
  }

  void _close(BuildContext context, BeforeYouGoProvider? provider) {
    if (isRootOverlay) {
      provider?.dismissDepartureCheckIn();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final langCode = l10n.isIndonesian ? 'id' : 'en';
    final provider = tryWatchProvider<BeforeYouGoProvider>(context);
    final preset = provider?.findPresetById(event.presetId) ??
        provider?.activePreset;
    final weather = provider?.currentWeather;
    final suggestions = (provider != null && preset != null)
        ? provider.suggestedWeatherItemsForPreset(preset)
        : const <WeatherSuggestedItem>[];

    final unchecked = preset?.items.where((i) => !i.isChecked).toList() ??
        const <DepartureChecklistItem>[];
    final prioritized = <DepartureChecklistItem>[
      ...unchecked.where((i) => i.isEssential),
      ...unchecked.where((i) => !i.isEssential),
    ];

    const bgTop = Color(0xFF141820);
    const bgBottom = AppColors.darkCanvas;
    const inkPrimary = AppColors.darkTextPrimary;
    const inkSecondary = AppColors.darkTextSecondary;
    const scoutAccent = AppColors.scoutLight;
    const sageAccent = AppColors.semanticSageLight;

    return PopScope(
      canPop: !isRootOverlay,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isRootOverlay) {
          provider?.dismissDepartureCheckIn();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          key: const Key('departure_check_in_screen'),
          backgroundColor: bgBottom,
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [bgTop, bgBottom],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Align(
                  alignment: const Alignment(0, -0.78),
                  child: IgnorePointer(
                    child: Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            scoutAccent.withValues(alpha: 0.16),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                        child: Row(
                          children: [
                            BirdStatusPill(
                              label: l10n.tr('scout_departure_checkin_badge'),
                              dotColor: scoutAccent,
                              onTintedHero: true,
                            ),
                            const Spacer(),
                            IconButton(
                              key: const Key('departure_checkin_close_btn'),
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              tooltip: l10n.tr('close'),
                              icon: const Icon(
                                Icons.close_rounded,
                                color: inkSecondary,
                              ),
                              onPressed: () => _close(context, provider),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                          children: [
                            Center(
                              child: SizedBox(
                                width: 82,
                                height: 82,
                                child: Image.asset(
                                  'assets/mascots/sprites/scout/before_you_go.png',
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.door_front_door_outlined,
                                    size: 46,
                                    color: scoutAccent,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Center(
                              child: Text(
                                event.formattedDepartureTime,
                                style: const TextStyle(
                                  fontSize: 44,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -1.4,
                                  height: 1.0,
                                  color: inkPrimary,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              event.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                                color: inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${preset?.name ?? 'BeforeYouGo'} · ${event.leadLabel}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: inkSecondary,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            if (weather != null) ...[
                              const SizedBox(height: 18),
                              _buildWeatherStrip(
                                context,
                                l10n: l10n,
                                langCode: langCode,
                                weather: weather,
                                suggestions: suggestions,
                                provider: provider,
                                preset: preset,
                              ),
                            ],
                            const SizedBox(height: 18),
                            Container(
                              padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                              decoration: BoxDecoration(
                                color: AppColors.darkCard,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          prioritized.isEmpty
                                              ? l10n.tr(
                                                  'scout_checkin_all_items_done',
                                                )
                                              : l10n.tr(
                                                  'scout_checkin_remaining_items',
                                                  {'count': prioritized.length},
                                                ),
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: inkPrimary,
                                            fontFeatures: [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (preset != null)
                                        Text(
                                          l10n.tr('scout_ready_count', {
                                            'checked': preset.checkedCount,
                                            'total': preset.totalCount,
                                          }),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: inkSecondary,
                                            fontFeatures: [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (prioritized.isNotEmpty &&
                                      preset != null &&
                                      provider != null) ...[
                                    const SizedBox(height: 8),
                                    ...prioritized.map((item) {
                                      return Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          InkWell(
                                            onTap: () => provider.toggleItem(
                                              preset.id,
                                              item.id,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            child: Row(
                                              children: [
                                                scoutCircularCheckRing(
                                                  context: context,
                                                  checked: item.isChecked,
                                                  darkOverlay: true,
                                                  activeColor: sageAccent,
                                                  onTap: () =>
                                                      provider.toggleItem(
                                                    preset.id,
                                                    item.id,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    item.label,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 14.5,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color: inkPrimary,
                                                    ),
                                                  ),
                                                ),
                                                if (item.isEssential) ...[
                                                  const SizedBox(width: 8),
                                                  Icon(
                                                    Icons.star_rounded,
                                                    size: 16,
                                                    color: AppColors.twillLight,
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          if (item.id != prioritized.last.id)
                                            const Divider(
                                              height: 0.5,
                                              thickness: 0.5,
                                              color: AppColors.darkHairline,
                                            ),
                                        ],
                                      );
                                    }),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextButton(
                                key: const Key('departure_checkin_snooze_btn'),
                                onPressed: () async {
                                  HapticFeedback.selectionClick();
                                  if (provider != null) {
                                    if (isRootOverlay) {
                                      await provider.snoozeActiveCheckIn();
                                    } else {
                                      await provider.snoozeDeparture(
                                        eventId: event.id,
                                        presetId: event.presetId,
                                      );
                                    }
                                  }
                                  if (context.mounted && !isRootOverlay) {
                                    Navigator.of(context).maybePop();
                                  }
                                },
                                style: TextButton.styleFrom(
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.10),
                                  foregroundColor: inkPrimary,
                                  minimumSize: const Size(0, 54),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                                child: Text(
                                  l10n.tr('notif_action_snooze_5m'),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: FilledButton(
                                key:
                                    const Key('departure_checkin_all_ready_btn'),
                                onPressed: () async {
                                  HapticFeedback.mediumImpact();
                                  if (provider != null) {
                                    if (isRootOverlay) {
                                      await provider
                                          .completeActiveCheckInReady();
                                    } else {
                                      await provider.markPresetAllReady(
                                        event.presetId,
                                        eventId: event.id,
                                      );
                                    }
                                  }
                                  if (context.mounted && !isRootOverlay) {
                                    Navigator.of(context).maybePop();
                                  }
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: scoutAccent,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 54),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                                child: Text(
                                  l10n.tr('scout_checkin_all_ready'),
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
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
    );
  }

  Widget _buildWeatherStrip(
    BuildContext context, {
    required AppLocalizations l10n,
    required String langCode,
    required WeatherInfo weather,
    required List<WeatherSuggestedItem> suggestions,
    required BeforeYouGoProvider? provider,
    required DeparturePreset? preset,
  }) {
    final visual = BeforeYouGoWeatherBanner.resolveWeatherVisual(context, weather);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.scoutLight.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(visual.icon, size: 18, color: visual.color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${weather.temperatureCelsius.round()}°C · ${weather.condition}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkTextPrimary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            weather.advice,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.darkTextSecondary,
            ),
          ),
          if (suggestions.isNotEmpty &&
              provider != null &&
              preset != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: suggestions.map((s) {
                final label = s.localizedLabel(langCode);
                return InkWell(
                  onTap: () => provider.addWeatherSuggestionToPreset(
                    preset.id,
                    s,
                    localizedLabelOverride: label,
                  ),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.scoutLight.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(s.icon, size: 13, color: AppColors.scoutLight),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            '+ $label',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.darkTextPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
