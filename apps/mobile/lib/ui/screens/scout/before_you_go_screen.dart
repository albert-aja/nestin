import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/alarm_category.dart';
import '../../../data/models/before_you_go.dart';
import '../../../data/models/calendar_event.dart';
import '../../../data/services/weather_service.dart';
import '../../../providers/before_you_go_provider.dart';
import '../../../providers/calendar_provider.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../../widgets/swipe_action_card.dart';
import '../nest/bird_house_shared.dart';
import 'departure_check_in_screen.dart';
import 'scout_sanctuary_shared.dart';

/// Dock-free Alive Open-Canvas Sanctuary screen for Scout's BeforeYouGo
/// checklists, inline weather scenario & gear tips, and departure heads-up
/// schedules (banner or opt-in full-screen check-in).
class BeforeYouGoScreen extends StatefulWidget {
  final String? initialPresetId;
  final String? initialEventId;
  final int initialTab;

  const BeforeYouGoScreen({
    super.key,
    this.initialPresetId,
    this.initialEventId,
    this.initialTab = 0,
  });

  static Future<void> push(
    BuildContext context, {
    String? initialPresetId,
    String? initialEventId,
    int initialTab = 0,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BeforeYouGoScreen(
          initialPresetId: initialPresetId,
          initialEventId: initialEventId,
          initialTab: initialTab,
        ),
      ),
    );
  }

  @override
  State<BeforeYouGoScreen> createState() => _BeforeYouGoScreenState();
}

class _BeforeYouGoScreenState extends State<BeforeYouGoScreen> {
  final TextEditingController _newItemCtrl = TextEditingController();
  final GlobalKey _schedulesSectionKey = GlobalKey();
  bool _newItemEssential = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = tryReadProvider<BeforeYouGoProvider>(context);
      if (provider != null) {
        if (widget.initialPresetId != null &&
            provider.findPresetById(widget.initialPresetId) != null) {
          provider.selectActivePreset(widget.initialPresetId!);
        } else if (widget.initialEventId != null) {
          final ev = provider.findEventById(widget.initialEventId);
          if (ev != null) {
            provider.selectActivePreset(ev.presetId);
          }
        }
      }
      if (widget.initialTab == 1) {
        _scrollToSchedules();
      }
    });
  }

  @override
  void dispose() {
    _newItemCtrl.dispose();
    super.dispose();
  }

  void _scrollToSchedules() {
    final targetCtx = _schedulesSectionKey.currentContext;
    if (targetCtx != null) {
      Scrollable.ensureVisible(
        targetCtx,
        duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
            ? Duration.zero
            : const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _cycleWeatherScenario(BeforeYouGoProvider provider) async {
    HapticFeedback.selectionClick();
    const values = LocalWeatherScenario.values;
    final currentIdx = values.indexOf(provider.localWeatherScenario);
    final nextScenario = values[(currentIdx + 1) % values.length];
    await provider.setLocalWeatherScenario(nextScenario);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.watch<BeforeYouGoProvider>();
    final preset = provider.activePreset;
    final scoutAccent = AppColors.scoutAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);
    final isDark = AppColors.isDark(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Scaffold(
      key: const Key('before_you_go_screen'),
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
            child: Column(
              children: [
                ScoutOpenCanvasHeader(
                  backButtonKey: const Key('byg_back_btn'),
                  title: l10n.tr('scout_before_you_go_title'),
                  actions: [
                    scoutSculptedAddButton(
                      context: context,
                      buttonKey: const Key('byg_header_add_schedule_btn'),
                      tooltip: l10n.tr('new_departure_trip'),
                      onPressed: () => _showAddChoiceSheet(context, provider),
                    ),
                  ],
                ),
                Expanded(
                  child: ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                    itemCount: preset.items.length,
                    onReorderItem: (oldIndex, newIndex) {
                      provider.reorderItems(
                        preset.id,
                        oldIndex,
                        newIndex,
                        adjustForRemoval: false,
                      );
                    },
                    header: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Single sleek horizontal preset pill strip
                        _buildPresetStrip(context, provider, preset, l10n, scoutAccent),
                        const SizedBox(height: 10),

                        // Compact inline Checklists | Schedules toggle
                        _buildInlineSectionToggle(
                          context,
                          preset: preset,
                          eventCount: provider.events.length,
                          l10n: l10n,
                          scoutAccent: scoutAccent,
                        ),
                        const SizedBox(height: 18),

                        // Streamlined Hero Card + Perched Scout
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            _buildHeroCard(
                              context,
                              provider: provider,
                              preset: preset,
                              l10n: l10n,
                              scoutAccent: scoutAccent,
                              sageAccent: sageAccent,
                              isDark: isDark,
                              disableAnimations: disableAnimations,
                            ),
                            SanctuaryPerchedBird(
                              birdKey: const Key('byg_perched_scout'),
                              assetPath:
                                  'assets/mascots/sprites/scout/before_you_go.png',
                              fallbackIcon: Icons.door_front_door_outlined,
                              fallbackColor: scoutAccent,
                              top: -28,
                              right: 12,
                              size: 76,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        if (preset.items.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 18,
                            ),
                            child: Text(
                              l10n.tr('no_items_in_add_items_above', {
                                'preset_name': preset.name,
                              }),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary(context),
                              ),
                            ),
                          ),
                      ],
                    ),
                    itemBuilder: (context, index) {
                      final item = preset.items[index];
                      return KeyedSubtree(
                        key: ValueKey('${preset.id}_${item.id}'),
                        child: SwipeActionCard(
                          dismissKey:
                              ValueKey('swipe_${preset.id}_${item.id}'),
                          borderRadius: 14,
                          swipeRightStyle: SwipeActionStyle(
                            label: l10n.tr('done'),
                            icon: Icons.check_circle_outline_rounded,
                            color: sageAccent,
                          ),
                          swipeLeftStyle: SwipeActionStyle(
                            label: l10n.tr('delete_item'),
                            icon: Icons.delete_outline_rounded,
                            color: AppColors.rooAdaptive(context),
                          ),
                          onSwipeRight: () =>
                              provider.toggleItem(preset.id, item.id),
                          onSwipeLeft: () {
                            final snapshotPreset = preset;
                            provider.removeItem(preset.id, item.id);
                            showUndoSnackBar(
                              context: context,
                              message: item.label,
                              onUndo: () =>
                                  provider.updatePreset(snapshotPreset),
                            );
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  scoutCircularCheckRing(
                                    context: context,
                                    checkKey: Key('byg_check_${item.id}'),
                                    checked: item.isChecked,
                                    activeColor: sageAccent,
                                    onTap: () => provider.toggleItem(
                                      preset.id,
                                      item.id,
                                    ),
                                  ),
                                  Expanded(
                                    child: InkWell(
                                      onTap: () => _showEditItemDialog(
                                        context,
                                        provider,
                                        preset.id,
                                        item,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: AnimatedDefaultTextStyle(
                                                duration: disableAnimations
                                                    ? Duration.zero
                                                    : const Duration(
                                                        milliseconds: 180,
                                                      ),
                                                style: TextStyle(
                                                  fontSize: 14.5,
                                                  fontWeight: item.isEssential
                                                      ? FontWeight.w600
                                                      : FontWeight.w500,
                                                  decoration: item.isChecked
                                                      ? TextDecoration
                                                          .lineThrough
                                                      : null,
                                                  color: item.isChecked
                                                      ? AppColors.textSecondary(
                                                          context,
                                                        )
                                                      : AppColors.textPrimary(
                                                          context,
                                                        ),
                                                ),
                                                child: Text(item.label),
                                              ),
                                            ),
                                            if (item.isEssential) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: scoutAccent,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  ReorderableDragStartListener(
                                    index: index,
                                    child: SizedBox(
                                      width: 44,
                                      height: 48,
                                      child: Icon(
                                        Icons.drag_handle_rounded,
                                        size: 18,
                                        color: AppColors.textMuted(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Divider(
                                height: 0.5,
                                thickness: 0.5,
                                indent: 48,
                                color: AppColors.hairline(context),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    footer: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildAddItemBar(
                          context,
                          provider: provider,
                          preset: preset,
                          l10n: l10n,
                          scoutAccent: scoutAccent,
                        ),
                        _buildSchedulesSection(
                          context,
                          provider: provider,
                          l10n: l10n,
                          scoutAccent: scoutAccent,
                          sageAccent: sageAccent,
                        ),
                      ],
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

  Future<void> _showAddChoiceSheet(
    BuildContext context,
    BeforeYouGoProvider provider,
  ) async {
    final l10n = context.l10n;
    final scoutAccent = AppColors.scoutAdaptive(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.sheetSurface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.scrimHandle(sheetCtx),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              SanctuaryHairlineRow(
                icon: Icons.add_alarm_rounded,
                iconColor: scoutAccent,
                title: l10n.tr('schedule_departure_heads_up'),
                subtitle: l10n.tr('scout_schedule_departure_btn'),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  showDepartureEventEditorDialog(
                    context,
                    initialPresetId: provider.activePresetId,
                  );
                },
              ),
              SanctuaryHairlineRow(
                icon: Icons.checklist_rounded,
                iconColor: scoutAccent,
                title: l10n.tr('new_checklist_preset'),
                subtitle: l10n.tr('e_g_work_travel_gym_weekend'),
                showDivider: false,
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  showDeparturePresetDialog(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInlineSectionToggle(
    BuildContext context, {
    required DeparturePreset preset,
    required int eventCount,
    required AppLocalizations l10n,
    required Color scoutAccent,
  }) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.recessedSurface(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SectionJumpPill(
              pillKey: const Key('byg_jump_checklists_pill'),
              label: l10n.tr('checklists', {
                'provider_checkedCount': preset.checkedCount,
                'provider_totalCount': preset.totalCount,
              }),
              selected: true,
              accent: scoutAccent,
              onTap: () {},
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SectionJumpPill(
              pillKey: const Key('byg_jump_schedules_pill'),
              label: l10n.tr('schedules', {
                'provider_length': eventCount,
              }),
              selected: false,
              accent: scoutAccent,
              onTap: _scrollToSchedules,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPresetStrip(
    BuildContext context,
    BeforeYouGoProvider provider,
    DeparturePreset activePreset,
    AppLocalizations l10n,
    Color scoutAccent,
  ) {
    final isDark = AppColors.isDark(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ...provider.presets.map((p) {
            final selected = p.id == activePreset.id;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                key: Key('byg_preset_pill_${p.id}'),
                onTap: () {
                  HapticFeedback.selectionClick();
                  provider.selectActivePreset(p.id);
                },
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? scoutAccent
                        : (isDark
                            ? AppColors.darkCard
                            : AppColors.lightCard),
                    borderRadius: BorderRadius.circular(999),
                    border: !selected && !isDark
                        ? Border.all(
                            color: AppColors.lightCardEdgeHairline,
                            width: 0.5,
                          )
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        p.icon,
                        size: 15,
                        color: selected
                            ? Colors.white
                            : AppColors.textSecondary(context),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        p.name,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : AppColors.textPrimary(context),
                        ),
                      ),
                      if (selected) ...[
                        const SizedBox(width: 2),
                        PopupMenuButton<String>(
                          key: const Key('byg_active_preset_menu'),
                          tooltip: l10n.tr('scout_byg_preset_actions'),
                          padding: EdgeInsets.zero,
                          color: AppColors.cardSurface(context),
                          onSelected: (action) async {
                            if (action == 'edit') {
                              await showDeparturePresetDialog(
                                context,
                                existing: activePreset,
                              );
                            } else if (action == 'delete') {
                              await provider.deletePreset(activePreset.id);
                            }
                          },
                          itemBuilder: (menuCtx) => [
                            PopupMenuItem<String>(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.edit_outlined,
                                    size: 17,
                                    color: scoutAccent,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(l10n.tr('edit_preset')),
                                ],
                              ),
                            ),
                            if (provider.presets.length > 1)
                              PopupMenuItem<String>(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.delete_outline_rounded,
                                      size: 17,
                                      color: AppColors.rooAdaptive(menuCtx),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(l10n.tr('delete_preset')),
                                  ],
                                ),
                              ),
                          ],
                          child: const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(
                              Icons.more_horiz_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
          InkWell(
            key: const Key('byg_new_preset_btn'),
            onTap: () => showDeparturePresetDialog(context),
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: scoutAccent.withValues(alpha: isDark ? 0.18 : 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                l10n.tr('scout_new_preset_short'),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: scoutAccent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(
    BuildContext context, {
    required BeforeYouGoProvider provider,
    required DeparturePreset preset,
    required AppLocalizations l10n,
    required Color scoutAccent,
    required Color sageAccent,
    required bool isDark,
    required bool disableAnimations,
  }) {
    final weather = provider.currentWeather;
    final missingSuggestions = provider.suggestedWeatherItemsForPreset(preset);
    final firstSuggestion =
        missingSuggestions.isNotEmpty ? missingSuggestions.first : null;
    final langCode = l10n.isIndonesian ? 'id' : 'en';

    return Container(
      key: const Key('byg_hero_card'),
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
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Preset title + X / Y packed + slim animated progress bar
                Padding(
                  padding: const EdgeInsets.only(right: 84),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            preset.icon,
                            size: 17,
                            color: scoutAccent,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              preset.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.tr('scout_byg_packed_count', {
                              'checked': preset.checkedCount,
                              'total': preset.totalCount,
                            }),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary(context),
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            begin: preset.completionFraction,
                            end: preset.completionFraction,
                          ),
                          duration: disableAnimations
                              ? Duration.zero
                              : const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          builder: (_, value, _) => LinearProgressIndicator(
                            value: value,
                            minHeight: 4.5,
                            backgroundColor: isDark
                                ? Colors.white.withValues(alpha: 0.14)
                                : Colors.white.withValues(alpha: 0.65),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              preset.allChecked ? sageAccent : scoutAccent,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. Single compact weather / gear pill (tappable to preview or add gear)
                if (weather != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.tintedHeroSecondaryPillBg(
                        context,
                        scoutAccent,
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: InkWell(
                            key: const Key('byg_cycle_weather_btn'),
                            onTap: () => _cycleWeatherScenario(provider),
                            borderRadius: BorderRadius.circular(999),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    weather.rainChancePercent >= 50
                                        ? Icons.umbrella_outlined
                                        : (weather.temperatureCelsius <= 21
                                            ? Icons.air_rounded
                                            : Icons.wb_sunny_outlined),
                                    size: 14,
                                    color: scoutAccent,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${weather.temperatureCelsius.round()}°C',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary(context),
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  if (firstSuggestion == null) ...[
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        '· ${weather.condition}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textSecondary(context),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (firstSuggestion != null)
                          Flexible(
                            child: InkWell(
                              onTap: () => provider.addWeatherSuggestionToPreset(
                                preset.id,
                                firstSuggestion,
                                localizedLabelOverride:
                                    firstSuggestion.localizedLabel(langCode),
                              ),
                              borderRadius: const BorderRadius.horizontal(
                                right: Radius.circular(999),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(0, 6, 11, 6),
                                child: Text(
                                  '· + ${firstSuggestion.localizedLabel(langCode)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: scoutAccent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],

                // 3. One clean primary button (Mark All Ready OR subtle Reset when 100%)
                if (preset.items.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  if (!preset.allChecked)
                    FilledButton.icon(
                      key: const Key('byg_mark_all_ready_btn'),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        provider.markPresetAllReady(preset.id);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: scoutAccent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      icon: const Icon(Icons.done_all_rounded, size: 17),
                      label: Text(
                        l10n.tr('mark_all_ready'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    TextButton.icon(
                      key: const Key('byg_reset_preset_btn'),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        provider.resetPresetItems(preset.id);
                      },
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.tintedHeroSecondaryPillBg(
                          context,
                          scoutAccent,
                        ),
                        foregroundColor:
                            AppColors.tintedHeroSecondaryPillFg(context),
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: Text(
                        l10n.tr('reset_2'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddItemBar(
    BuildContext context, {
    required BeforeYouGoProvider provider,
    required DeparturePreset preset,
    required AppLocalizations l10n,
    required Color scoutAccent,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              SizedBox(
                width: 48,
                height: 44,
                child: Icon(
                  Icons.add_rounded,
                  size: 20,
                  color: scoutAccent,
                ),
              ),
              Expanded(
                child: TextField(
                  key: const Key('byg_add_item_field'),
                  controller: _newItemCtrl,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submitNewItem(provider, preset.id),
                  style: TextStyle(
                    fontSize: 14.5,
                    color: AppColors.textPrimary(context),
                  ),
                  decoration: InputDecoration(
                    hintText: l10n.tr('scout_byg_add_item_hint'),
                    hintStyle: TextStyle(
                      fontSize: 14.5,
                      color: AppColors.textMuted(context),
                    ),
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              Tooltip(
                message: l10n.tr('mark_as_essential_featured_in_heads'),
                child: IconButton(
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
                  onPressed: () =>
                      setState(() => _newItemEssential = !_newItemEssential),
                  icon: Icon(
                    _newItemEssential
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: _newItemEssential
                        ? scoutAccent
                        : AppColors.textMuted(context),
                    size: 19,
                  ),
                ),
              ),
              TextButton(
                key: const Key('byg_add_item_btn'),
                onPressed: () => _submitNewItem(provider, preset.id),
                style: TextButton.styleFrom(
                  foregroundColor: scoutAccent,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                child: Text(
                  l10n.tr('add'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        Divider(
          height: 0.5,
          thickness: 0.5,
          indent: 48,
          color: AppColors.hairline(context),
        ),
      ],
    );
  }

  void _submitNewItem(BeforeYouGoProvider provider, String presetId) {
    final label = _newItemCtrl.text.trim();
    if (label.isEmpty) return;
    provider.addItem(presetId, label, isEssential: _newItemEssential);
    _newItemCtrl.clear();
    setState(() => _newItemEssential = false);
  }

  Future<void> _showEditItemDialog(
    BuildContext context,
    BeforeYouGoProvider provider,
    String presetId,
    DepartureChecklistItem item,
  ) async {
    final ctrl = TextEditingController(text: item.label);
    var essential = item.isEssential;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final l10n = ctx.l10n;
          final scoutAccent = AppColors.scoutAdaptive(ctx);
          return AlertDialog(
            backgroundColor: AppColors.cardSurface(ctx),
            title: Text(
              l10n.tr('edit_checklist_item'),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: l10n.tr('item_label'),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.tr('essential_item'),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            l10n.tr(
                              'prioritized_in_pre_departure_notifications',
                            ),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary(ctx),
                            ),
                          ),
                        ],
                      ),
                    ),
                    scoutSwitch(
                      context: ctx,
                      value: essential,
                      onChanged: (v) => setDialogState(() => essential = v),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(l10n.tr('cancel')),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: scoutAccent,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  final nextLabel = ctrl.text.trim();
                  if (nextLabel.isNotEmpty) {
                    provider.updateItem(
                      presetId,
                      item.copyWith(label: nextLabel, isEssential: essential),
                    );
                    Navigator.of(ctx).pop();
                  }
                },
                child: Text(l10n.tr('save')),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSchedulesSection(
    BuildContext context, {
    required BeforeYouGoProvider provider,
    required AppLocalizations l10n,
    required Color scoutAccent,
    required Color sageAccent,
  }) {
    final events = provider.upcomingEvents();
    final calProvider = tryWatchProvider<CalendarProvider>(context);
    final now = DateTime.now();
    final unlinkedCalendarEvents = calProvider == null
        ? const <CalendarEvent>[]
        : calProvider.upcomingEvents(now, limit: 4).where((ce) {
            if (ce.startTime == null) return false;
            return provider.findEventByLinkedCalendarId(ce.id) == null;
          }).toList();

    return Column(
      key: _schedulesSectionKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.tr('scout_scheduled_departures_header', {
                  'count': provider.events.length,
                }),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary(context),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              TextButton(
                key: const Key('byg_schedule_departure_btn'),
                onPressed: () => showDepartureEventEditorDialog(
                  context,
                  initialPresetId: provider.activePresetId,
                ),
                style: TextButton.styleFrom(
                  backgroundColor: scoutAccent.withValues(alpha: 0.12),
                  foregroundColor: scoutAccent,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: Text(
                  l10n.tr('scout_schedule_departure_btn'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(
              Icons.notifications_active_outlined,
              size: 14,
              color: AppColors.textSecondary(context),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                l10n.tr('heads_up_notifications_support_android_shade'),
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary(context),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (events.isEmpty)
          Container(
            decoration: scoutSurfaceDecoration(context),
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  size: 32,
                  color: scoutAccent,
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.tr('no_smart_departure_heads_up_yet'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.tr('schedule_a_recurring_routine_e_g'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _QuickSchedulePill(
                      icon: Icons.work_outline_rounded,
                      label: l10n.tr('leaving_for_work_mon_fri_07'),
                      accent: scoutAccent,
                      onTap: () => provider.addDepartureEvent(
                        title: l10n.tr('leaving_for_work'),
                        presetId: DeparturePreset.workPresetId,
                        hour: 7,
                        minute: 10,
                        recurrence: DepartureRecurrenceType.weekdays,
                        selectedDays: const {1, 2, 3, 4, 5},
                        leadMinutes: 15,
                      ),
                    ),
                    _QuickSchedulePill(
                      icon: Icons.flight_takeoff_rounded,
                      label: l10n.tr('going_to_airport_today_16_00'),
                      accent: AppColors.twillAdaptive(context),
                      onTap: () => provider.addDepartureEvent(
                        title: l10n.tr('going_to_airport'),
                        presetId: DeparturePreset.travelPresetId,
                        hour: 16,
                        minute: 0,
                        recurrence: DepartureRecurrenceType.oneTime,
                        oneTimeDate: DateTime.now(),
                        leadMinutes: 30,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          ...events.map((ev) {
            final preset = provider.findPresetById(ev.presetId);
            final nextDep = ev.nextDepartureAfter(now);
            final nextNotif = ev.nextNotificationAfter(now);
            final activeSnooze = provider.snoozeForEvent(ev.id, now);
            final isSnoozed =
                activeSnooze != null && activeSnooze.isActiveAt(now);
            final isReadyToday = ev.isCompletedForDate(now);
            final ochre = AppColors.twillAdaptive(context);

            return Container(
              key: Key('byg_event_card_${ev.id}'),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: scoutSurfaceDecoration(context, radius: 20),
              padding: const EdgeInsets.fromLTRB(14, 8, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SanctuaryHairlineRow(
                    icon: preset?.icon ?? Icons.departure_board_outlined,
                    iconColor: scoutAccent,
                    title: ev.title,
                    subtitle:
                        '${ev.recurrenceSummary} · ${ev.formattedDepartureTime}',
                    trailingTabular: true,
                    showDivider: false,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    trailing: scoutSwitch(
                      context: context,
                      value: ev.isEnabled,
                      onChanged: (_) =>
                          provider.toggleDepartureEventEnabled(ev.id),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _MetaBadgePill(
                        icon: Icons.notifications_none_rounded,
                        label: '${ev.leadLabel} (${ev.formattedNotificationTime})',
                        color: ochre,
                        tabular: true,
                      ),
                      if (preset != null)
                        _MetaBadgePill(
                          icon: preset.icon,
                          label:
                              '${preset.name} (${preset.checkedCount}/${preset.totalCount})',
                          color: scoutAccent,
                          tabular: true,
                        ),
                      _MetaBadgePill(
                        icon: ev.headsUpStyle ==
                                DepartureHeadsUpStyle.fullScreenCheckIn
                            ? Icons.fullscreen_rounded
                            : Icons.notifications_active_outlined,
                        label: ev.headsUpStyle.label,
                        color: ev.headsUpStyle ==
                                DepartureHeadsUpStyle.fullScreenCheckIn
                            ? scoutAccent
                            : AppColors.textSecondary(context),
                      ),
                      if (ev.linkedCalendarEventId != null)
                        _MetaBadgePill(
                          icon: Icons.event_outlined,
                          label: l10n.tr('calendar_linked'),
                          color: sageAccent,
                        ),
                      if (isSnoozed)
                        _MetaBadgePill(
                          icon: Icons.snooze_rounded,
                          label: l10n.tr('snoozed_5m', {
                            'activeSnooze_formattedSnoozedUntil':
                                activeSnooze.formattedSnoozedUntil,
                            'activeSnooze_x': activeSnooze.snoozeCount > 1
                                ? ' (${activeSnooze.snoozeCount}x)'
                                : '',
                          }),
                          color: ochre,
                          tabular: true,
                        ),
                      if (isReadyToday)
                        _MetaBadgePill(
                          icon: Icons.verified_outlined,
                          label: l10n.tr('marked_ready_today'),
                          color: sageAccent,
                        ),
                    ],
                  ),
                  if (nextNotif != null && nextDep != null && ev.isEnabled) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.tr('next_heads_up', {
                        'l10n_mm': l10n.formatDate(
                          nextNotif,
                          'EEE, MMM d • HH:mm',
                        ),
                      }),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: sageAccent,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Divider(
                    height: 0.5,
                    thickness: 0.5,
                    color: AppColors.hairline(context),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        if (ev.isEnabled)
                          TextButton.icon(
                            onPressed: () async {
                              final snoozed = await provider.snoozeDeparture(
                                eventId: ev.id,
                                presetId: ev.presetId,
                              );
                              if (!context.mounted || snoozed == null) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    l10n.tr('snoozed_5m_until_2', {
                                      'ev_title': ev.title,
                                      'snoozed_formattedSnoozedUntil':
                                          snoozed.formattedSnoozedUntil,
                                    }),
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.snooze_rounded, size: 15),
                            label: Text(
                              l10n.tr('notif_action_snooze_5m'),
                              style: const TextStyle(fontSize: 12),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: scoutAccent,
                            ),
                          ),
                        TextButton.icon(
                          onPressed: () {
                            provider.triggerTestNotification(ev.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  l10n.tr(
                                    'sent_scout_beforeyougo_preview_for',
                                    {'ev_title': ev.title},
                                  ),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.notifications_none_rounded,
                            size: 15,
                          ),
                          label: Text(
                            l10n.tr('test_alert'),
                            style: const TextStyle(fontSize: 12),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: scoutAccent,
                          ),
                        ),
                        if (ev.headsUpStyle ==
                            DepartureHeadsUpStyle.fullScreenCheckIn)
                          TextButton.icon(
                            key: Key('byg_test_fullscreen_${ev.id}'),
                            onPressed: () => DepartureCheckInScreen.open(
                              context,
                              event: ev,
                            ),
                            icon: const Icon(Icons.fullscreen_rounded, size: 15),
                            label: Text(
                              l10n.tr('scout_test_fullscreen_checkin'),
                              style: const TextStyle(fontSize: 12),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: scoutAccent,
                            ),
                          ),
                        TextButton.icon(
                          onPressed: () {
                            if (preset != null) {
                              provider.selectActivePreset(preset.id);
                            }
                            showDepartureEventEditorDialog(
                              context,
                              existing: ev,
                            );
                          },
                          icon: const Icon(Icons.edit_outlined, size: 15),
                          label: Text(
                            l10n.tr('edit_2'),
                            style: const TextStyle(fontSize: 12),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textSecondary(context),
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.tr('delete_schedule'),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 17,
                            color: AppColors.textSecondary(context),
                          ),
                          onPressed: () =>
                              provider.deleteDepartureEvent(ev.id),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        if (unlinkedCalendarEvents.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            l10n.tr('upcoming_calendar_events'),
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary(context),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: scoutSurfaceDecoration(context, radius: 20),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                for (var i = 0; i < unlinkedCalendarEvents.length; i++)
                  Builder(
                    builder: (ctx) {
                      final ce = unlinkedCalendarEvents[i];
                      return SanctuaryHairlineRow(
                        icon: ce.category.icon,
                        iconColor: scoutAccent,
                        title: ce.title,
                        subtitle:
                            '${l10n.formatDate(ce.date, 'EEE, MMM d')} · ${ce.formattedTime()}',
                        trailingTabular: true,
                        showDivider: i < unlinkedCalendarEvents.length - 1,
                        trailing: TextButton(
                          onPressed: () => showDepartureEventEditorDialog(
                            context,
                            linkCalendarEvent: ce,
                            initialPresetId: provider.activePresetId,
                          ),
                          style: TextButton.styleFrom(
                            backgroundColor:
                                scoutAccent.withValues(alpha: 0.12),
                            foregroundColor: scoutAccent,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          child: Text(
                            l10n.tr('heads_up'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionJumpPill extends StatelessWidget {
  final Key? pillKey;
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _SectionJumpPill({
    this.pillKey,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return InkWell(
      key: pillKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? (isDark ? AppColors.darkCard : AppColors.lightCard)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? accent : AppColors.textSecondary(context),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _QuickSchedulePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  const _QuickSchedulePill({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: accent),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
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
}

class _MetaBadgePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool tabular;

  const _MetaBadgePill({
    required this.icon,
    required this.label,
    required this.color,
    this.tabular = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(context),
                fontFeatures:
                    tabular ? const [FontFeature.tabularFigures()] : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<DeparturePreset?> showDeparturePresetDialog(
  BuildContext context, {
  DeparturePreset? existing,
}) async {
  final provider = Provider.of<BeforeYouGoProvider>(context, listen: false);
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  var iconCode =
      existing?.iconCodePoint ?? Icons.backpack_outlined.codePoint;
  var colorVal = existing?.colorValue ?? AppColors.scout.toARGB32();

  final colorOptions = [
    AppColors.scout.toARGB32(),
    AppColors.seren.toARGB32(),
    AppColors.twill.toARGB32(),
    AppColors.pippin.toARGB32(),
    AppColors.roo.toARGB32(),
    AppColors.echo.toARGB32(),
  ];

  return showDialog<DeparturePreset?>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setStateDialog) {
        final l10n = ctx.l10n;
        final scoutAccent = AppColors.scoutAdaptive(ctx);
        return AlertDialog(
          backgroundColor: AppColors.cardSurface(ctx),
          title: Text(
            existing == null
                ? l10n.tr('new_checklist_preset')
                : l10n.tr('edit_preset'),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: l10n.tr('preset_name'),
                    hintText: l10n.tr('e_g_work_travel_gym_weekend'),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.tr('icon'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: DeparturePreset.availableIcons.map((ic) {
                    final selected = ic.codePoint == iconCode;
                    return InkWell(
                      onTap: () =>
                          setStateDialog(() => iconCode = ic.codePoint),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: selected
                              ? scoutAccent.withValues(alpha: 0.20)
                              : AppColors.recessedSurface(ctx),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          ic,
                          size: 18,
                          color: selected
                              ? scoutAccent
                              : AppColors.textSecondary(ctx),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.tr('color'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: colorOptions.map((c) {
                    final selected = c == colorVal;
                    return InkWell(
                      onTap: () => setStateDialog(() => colorVal = c),
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: Color(c),
                        child: selected
                            ? const Icon(
                                Icons.check,
                                size: 14,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.tr('cancel')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scoutAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                DeparturePreset saved;
                if (existing == null) {
                  saved = await provider.createPreset(
                    name: name,
                    iconCodePoint: iconCode,
                    colorValue: colorVal,
                  );
                } else {
                  saved = existing.copyWith(
                    name: name,
                    iconCodePoint: iconCode,
                    colorValue: colorVal,
                  );
                  await provider.updatePreset(saved);
                }
                if (ctx.mounted) Navigator.of(ctx).pop(saved);
              },
              child: Text(l10n.tr('save')),
            ),
          ],
        );
      },
    ),
  );
}

Future<DepartureEvent?> showDepartureEventEditorDialog(
  BuildContext context, {
  DepartureEvent? existing,
  CalendarEvent? linkCalendarEvent,
  String? initialPresetId,
}) async {
  final provider = Provider.of<BeforeYouGoProvider>(context, listen: false);
  final calProvider = tryReadProvider<CalendarProvider>(context);

  final titleCtrl = TextEditingController(
    text: existing?.title ?? linkCalendarEvent?.title ?? '',
  );
  var recurrence = existing?.recurrence ?? DepartureRecurrenceType.weekdays;
  if (existing == null && linkCalendarEvent != null) {
    recurrence = DepartureRecurrenceType.oneTime;
  }
  var oneTimeDate =
      existing?.oneTimeDate ?? linkCalendarEvent?.date ?? DateTime.now();
  var selectedTime = existing?.departureTimeOfDay ??
      linkCalendarEvent?.startTime ??
      const TimeOfDay(hour: 7, minute: 10);
  var selectedDays = Set<int>.from(
    existing?.selectedDays.isNotEmpty == true
        ? existing!.selectedDays
        : const {1, 2, 3, 4, 5},
  );
  var leadMinutes = existing?.leadMinutes ??
      linkCalendarEvent?.departureLeadMinutes ??
      15;
  var customLeadMode =
      !DepartureEvent.quickLeadMinuteOptions.contains(leadMinutes);
  final customLeadCtrl =
      TextEditingController(text: leadMinutes.toString());
  var headsUpStyle =
      existing?.headsUpStyle ?? DepartureHeadsUpStyle.banner;

  var presetId = existing?.presetId ??
      linkCalendarEvent?.beforeYouGoPresetId ??
      initialPresetId ??
      provider.activePresetId;
  if (!provider.presets.any((p) => p.id == presetId)) {
    presetId = provider.presets.first.id;
  }

  var alsoAddToCalendar = false;

  return showDialog<DepartureEvent?>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setStateDialog) {
        final l10n = ctx.l10n;
        final scoutAccent = AppColors.scoutAdaptive(ctx);
        final effectiveNotifyTime = DateTime(
          2026,
          1,
          2,
          selectedTime.hour,
          selectedTime.minute,
        ).subtract(Duration(minutes: leadMinutes));
        final notifyStr =
            '${effectiveNotifyTime.hour.toString().padLeft(2, '0')}:${effectiveNotifyTime.minute.toString().padLeft(2, '0')}';
        final departStr =
            '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}';

        return AlertDialog(
          backgroundColor: AppColors.cardSurface(ctx),
          title: Text(
            existing == null
                ? l10n.tr('schedule_departure_heads_up')
                : l10n.tr('edit_departure_schedule'),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleCtrl,
                    autofocus: existing == null && linkCalendarEvent == null,
                    decoration: scoutSoftFilledInputDecoration(
                      ctx,
                      labelText: l10n.tr('event_title'),
                      hintText: l10n.tr('e_g_leaving_for_work_going'),
                      prefixIcon: Icons.departure_board_outlined,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: presetId,
                    decoration: scoutSoftFilledInputDecoration(
                      ctx,
                      labelText: l10n.tr('beforeyougo_checklist_preset'),
                      prefixIcon: Icons.checklist_rounded,
                    ),
                    items: provider.presets
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(
                              l10n.tr('items', {
                                'p_name': p.name,
                                'p_totalCount': p.totalCount,
                              }),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setStateDialog(() => presetId = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.tr('schedule_repeat'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 38,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var idx = 0;
                              idx < DepartureRecurrenceType.values.length;
                              idx++) ...[
                            if (idx > 0) const SizedBox(width: 6),
                            Builder(
                              builder: (_) {
                                final r = DepartureRecurrenceType.values[idx];
                                final selected = recurrence == r;
                                return ChoiceChip(
                                  selected: selected,
                                  selectedColor: scoutAccent,
                                  side: BorderSide.none,
                                  showCheckmark: false,
                                  label: Text(
                                    r.label,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: selected
                                          ? Colors.white
                                          : AppColors.textPrimary(ctx),
                                    ),
                                  ),
                                  onSelected: (_) {
                                    setStateDialog(() {
                                      recurrence = r;
                                      if (r == DepartureRecurrenceType.weekdays) {
                                        selectedDays = {1, 2, 3, 4, 5};
                                      } else if (r ==
                                          DepartureRecurrenceType.weekends) {
                                        selectedDays = {6, 7};
                                      } else if (r ==
                                          DepartureRecurrenceType.daily) {
                                        selectedDays = {1, 2, 3, 4, 5, 6, 7};
                                      }
                                    });
                                  },
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (recurrence == DepartureRecurrenceType.customDays) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final entry in {
                          1: l10n.tr('mon'),
                          2: l10n.tr('tue'),
                          3: l10n.tr('wed'),
                          4: l10n.tr('thu'),
                          5: l10n.tr('fri'),
                          6: l10n.tr('sat'),
                          7: l10n.tr('sun'),
                        }.entries)
                          FilterChip(
                            selected: selectedDays.contains(entry.key),
                            selectedColor: scoutAccent,
                            side: BorderSide.none,
                            showCheckmark: false,
                            label: Text(
                              entry.value,
                              style: TextStyle(
                                fontSize: 11,
                                color: selectedDays.contains(entry.key)
                                    ? Colors.white
                                    : AppColors.textPrimary(ctx),
                              ),
                            ),
                            onSelected: (sel) {
                              setStateDialog(() {
                                if (sel) {
                                  selectedDays.add(entry.key);
                                } else if (selectedDays.length > 1) {
                                  selectedDays.remove(entry.key);
                                }
                              });
                            },
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (recurrence == DepartureRecurrenceType.oneTime) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: oneTimeDate,
                                firstDate: DateTime.now()
                                    .subtract(const Duration(days: 1)),
                                lastDate: DateTime.now()
                                    .add(const Duration(days: 365 * 2)),
                              );
                              if (picked != null) {
                                setStateDialog(() => oneTimeDate = picked);
                              }
                            },
                            icon: const Icon(
                              Icons.calendar_today_outlined,
                              size: 14,
                            ),
                            label: Text(
                              l10n.formatDate(oneTimeDate, 'EEE, MMM d'),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: selectedTime,
                            );
                            if (picked != null) {
                              setStateDialog(() => selectedTime = picked);
                            }
                          },
                          icon: const Icon(Icons.schedule_rounded, size: 15),
                          label: Text(
                            l10n.tr('depart', {'departStr': departStr}),
                            style: const TextStyle(
                              fontSize: 12,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.tr('reminder_notification_lead_time'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 38,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (var idx = 0;
                              idx < DepartureEvent.quickLeadMinuteOptions.length;
                              idx++) ...[
                            if (idx > 0) const SizedBox(width: 6),
                            Builder(
                              builder: (_) {
                                final mins =
                                    DepartureEvent.quickLeadMinuteOptions[idx];
                                final selected =
                                    !customLeadMode && leadMinutes == mins;
                                return ChoiceChip(
                                  selected: selected,
                                  selectedColor: scoutAccent,
                                  side: BorderSide.none,
                                  showCheckmark: false,
                                  label: Text(
                                    mins == 0
                                        ? l10n.tr('at_time')
                                        : l10n.tr('m_before', {'mins': mins}),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: selected
                                          ? Colors.white
                                          : AppColors.textPrimary(ctx),
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  onSelected: (_) {
                                    setStateDialog(() {
                                      customLeadMode = false;
                                      leadMinutes = mins;
                                      customLeadCtrl.text = mins.toString();
                                    });
                                  },
                                );
                              },
                            ),
                          ],
                          const SizedBox(width: 6),
                          ChoiceChip(
                            selected: customLeadMode,
                            selectedColor: scoutAccent,
                            side: BorderSide.none,
                            showCheckmark: false,
                            label: Text(
                              l10n.tr('custom_2'),
                              style: TextStyle(
                                fontSize: 11,
                                color: customLeadMode
                                    ? Colors.white
                                    : AppColors.textPrimary(ctx),
                              ),
                            ),
                            onSelected: (_) =>
                                setStateDialog(() => customLeadMode = true),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (customLeadMode) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: customLeadCtrl,
                      keyboardType: TextInputType.number,
                      decoration: scoutSoftFilledInputDecoration(
                        ctx,
                        labelText: l10n.tr('minutes_before_departure_0_180'),
                        isDense: true,
                      ),
                      onChanged: (txt) {
                        final parsed = int.tryParse(txt.trim());
                        if (parsed != null) {
                          setStateDialog(() {
                            leadMinutes = parsed.clamp(0, 180);
                          });
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: 12),

                  // Opt-in Heads-Up Alert Style toggle
                  Text(
                    l10n.tr('scout_heads_up_style_label'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: DepartureHeadsUpStyle.values.map((style) {
                      final selected = headsUpStyle == style;
                      return ChoiceChip(
                        key: Key('byg_style_${style.name}'),
                        selected: selected,
                        selectedColor: scoutAccent,
                        side: BorderSide.none,
                        showCheckmark: false,
                        label: Text(
                          style.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: selected
                                ? Colors.white
                                : AppColors.textPrimary(ctx),
                          ),
                        ),
                        onSelected: (_) =>
                            setStateDialog(() => headsUpStyle = style),
                      );
                    }).toList(),
                  ),
                  if (headsUpStyle ==
                      DepartureHeadsUpStyle.fullScreenCheckIn) ...[
                    const SizedBox(height: 4),
                    Text(
                      l10n.tr('scout_heads_up_fullscreen_sub'),
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary(ctx),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scoutAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.notifications_active_outlined,
                          size: 16,
                          color: scoutAccent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            leadMinutes == 0
                                ? l10n.tr(
                                    'scout_notifies_right_at',
                                    {'departStr': departStr},
                                  )
                                : l10n.tr(
                                    'scout_pushes_heads_up_at_m',
                                    {
                                      'notifyStr': notifyStr,
                                      'leadMinutes': leadMinutes,
                                    },
                                  ),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (existing == null &&
                      linkCalendarEvent == null &&
                      calProvider != null &&
                      recurrence == DepartureRecurrenceType.oneTime) ...[
                    const SizedBox(height: 6),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      activeColor: scoutAccent,
                      title: Text(
                        l10n.tr('also_add_to_calendar_events'),
                        style: const TextStyle(fontSize: 12),
                      ),
                      value: alsoAddToCalendar,
                      onChanged: (v) => setStateDialog(
                        () => alsoAddToCalendar = v ?? false,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.tr('cancel')),
            ),
            FilledButton(
              onPressed: () async {
                final title = titleCtrl.text.trim();
                if (title.isEmpty) return;

                var linkedCalId =
                    existing?.linkedCalendarEventId ?? linkCalendarEvent?.id;
                if (existing == null &&
                    linkCalendarEvent == null &&
                    alsoAddToCalendar &&
                    calProvider != null &&
                    recurrence == DepartureRecurrenceType.oneTime) {
                  linkedCalId = const Uuid().v4();
                  await calProvider.addEvent(
                    CalendarEvent(
                      id: linkedCalId,
                      title: title,
                      date: oneTimeDate,
                      startTime: selectedTime,
                      hasReminder: true,
                      beforeYouGoPresetId: presetId,
                      departureLeadMinutes: leadMinutes,
                      category:
                          AlarmCategory.fromType(AlarmCategoryType.personal),
                      createdAt: DateTime.now(),
                    ),
                  );
                } else if (linkCalendarEvent != null && calProvider != null) {
                  await calProvider.updateEvent(
                    linkCalendarEvent.copyWith(
                      beforeYouGoPresetId: presetId,
                      departureLeadMinutes: leadMinutes,
                      hasReminder: true,
                    ),
                  );
                }

                DepartureEvent saved;
                if (existing != null) {
                  saved = existing.copyWith(
                    title: title,
                    presetId: presetId,
                    hour: selectedTime.hour,
                    minute: selectedTime.minute,
                    recurrence: recurrence,
                    selectedDays: selectedDays,
                    oneTimeDate: recurrence == DepartureRecurrenceType.oneTime
                        ? oneTimeDate
                        : null,
                    clearOneTimeDate:
                        recurrence != DepartureRecurrenceType.oneTime,
                    leadMinutes: leadMinutes,
                    headsUpStyle: headsUpStyle,
                  );
                  await provider.updateDepartureEvent(saved);
                } else {
                  saved = await provider.addDepartureEvent(
                    title: title,
                    presetId: presetId,
                    hour: selectedTime.hour,
                    minute: selectedTime.minute,
                    recurrence: recurrence,
                    selectedDays: selectedDays,
                    oneTimeDate: recurrence == DepartureRecurrenceType.oneTime
                        ? oneTimeDate
                        : null,
                    leadMinutes: leadMinutes,
                    headsUpStyle: headsUpStyle,
                    linkedCalendarEventId: linkedCalId,
                  );
                }
                if (ctx.mounted) Navigator.of(ctx).pop(saved);
              },
              style: FilledButton.styleFrom(
                backgroundColor: scoutAccent,
                foregroundColor: Colors.white,
              ),
              child: Text(l10n.tr('save_schedule')),
            ),
          ],
        );
      },
    ),
  );
}
