import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/alarm_category.dart';
import '../../../data/models/location_reminder.dart';
import '../../../data/models/saved_place.dart';
import '../../../providers/geofence_provider.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../../widgets/swipe_action_card.dart';
import '../nest/bird_house_shared.dart';
import 'scout_sanctuary_shared.dart';

enum _LocationFilter {
  all,
  armed,
  triggered,
}

/// Dock-free Alive Open-Canvas Sanctuary screen for Scout's Location Reminders,
/// Saved Places, and Geofence Boundary Simulator.
class LocationRemindersScreen extends StatefulWidget {
  final int initialTab;

  const LocationRemindersScreen({super.key, this.initialTab = 0});

  static Future<void> push(BuildContext context, {int initialTab = 0}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LocationRemindersScreen(initialTab: initialTab),
      ),
    );
  }

  @override
  State<LocationRemindersScreen> createState() =>
      _LocationRemindersScreenState();
}

class _LocationRemindersScreenState extends State<LocationRemindersScreen> {
  _LocationFilter _filter = _LocationFilter.all;
  String? _selectedPlaceId;
  String? _simPlaceId;
  final GlobalKey _placesSectionKey = GlobalKey();
  final GlobalKey _activitySectionKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.initialTab == 1) {
        _scrollTo(_placesSectionKey);
      } else if (widget.initialTab == 2) {
        _showSimulatorAndActivitySheet(context);
      }
    });
  }

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
            ? Duration.zero
            : const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  List<LocationReminder> _filteredReminders(GeofenceProvider provider) {
    final Iterable<LocationReminder> base;
    switch (_filter) {
      case _LocationFilter.all:
        base = provider.reminders;
      case _LocationFilter.armed:
        base = provider.armedReminders;
      case _LocationFilter.triggered:
        base = provider.reminders
            .where((r) => r.lastTriggeredAt != null || r.isCompleted);
    }
    if (_selectedPlaceId == null) return base.toList();
    return base.where((r) => r.placeId == _selectedPlaceId).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.watch<GeofenceProvider>();
    final scoutAccent = AppColors.scoutAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);
    final filtered = _filteredReminders(provider);
    final selectedPlace = _selectedPlaceId != null
        ? provider.findPlaceById(_selectedPlaceId!)
        : null;

    return Scaffold(
      key: const Key('location_reminders_screen'),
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
                  backButtonKey: const Key('loc_rem_back_btn'),
                  title: l10n.tr('scout_loc_title_short'),
                  actions: [
                    IconButton(
                      key: const Key('loc_rem_test_log_btn'),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: l10n.tr('scout_loc_test_log'),
                      icon: Icon(
                        Icons.history_toggle_off_rounded,
                        color: scoutAccent,
                      ),
                      onPressed: () => _showSimulatorAndActivitySheet(context),
                    ),
                    scoutSculptedAddButton(
                      context: context,
                      buttonKey: const Key('loc_rem_header_add_btn'),
                      tooltip: l10n.tr('new_location_reminder'),
                      onPressed: () => showLocationReminderEditorDialog(
                        context,
                        initialPlaceId: _selectedPlaceId,
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                    children: [
                      // Permission & native geofencing status strip
                      _buildPermissionStatusCard(
                        context,
                        provider: provider,
                        l10n: l10n,
                        scoutAccent: scoutAccent,
                        sageAccent: sageAccent,
                      ),
                      const SizedBox(height: 14),

                      // Clean single-row filter pills (All | Armed | Triggered)
                      _buildFilterPillRow(
                        context,
                        provider: provider,
                        l10n: l10n,
                        scoutAccent: scoutAccent,
                      ),
                      const SizedBox(height: 16),

                      // Saved Places horizontal pill strip
                      _buildSavedPlacesStrip(
                        context,
                        provider: provider,
                        selectedPlace: selectedPlace,
                        l10n: l10n,
                        scoutAccent: scoutAccent,
                      ),
                      const SizedBox(height: 16),

                      // Location Reminders list
                      if (filtered.isEmpty)
                        _buildEmptyCard(
                          context,
                          icon: Icons.location_searching_rounded,
                          title: _filter == _LocationFilter.armed
                              ? l10n.tr('scout_loc_no_armed')
                              : (_filter == _LocationFilter.triggered
                                  ? l10n.tr('scout_loc_no_triggered')
                                  : l10n.tr('no_matching_location_triggers')),
                          subtitle: l10n.tr(
                            'create_an_arrival_or_departure_reminder',
                          ),
                          scoutAccent: scoutAccent,
                          ctaLabel: l10n.tr('new_location_reminder'),
                          onCta: () => showLocationReminderEditorDialog(
                            context,
                            initialPlaceId: _selectedPlaceId,
                          ),
                        )
                      else
                        ...filtered.map(
                          (item) => _buildReminderCard(
                            context,
                            provider: provider,
                            item: item,
                            place: provider.findPlaceById(item.placeId),
                            l10n: l10n,
                            scoutAccent: scoutAccent,
                            sageAccent: sageAccent,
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
    );
  }

  Widget _buildPermissionStatusCard(
    BuildContext context, {
    required GeofenceProvider provider,
    required AppLocalizations l10n,
    required Color scoutAccent,
    required Color sageAccent,
  }) {
    final perm = provider.permissionState;
    final Color dotColor;
    final String message;
    final String actionLabel;
    VoidCallback actionCallback;

    if (perm == LocationPermissionState.alwaysGranted) {
      dotColor = sageAccent;
      message = l10n.tr('background_geofencing_armed_active_rules', {
        'provider_armedCount': provider.armedCount,
      });
      actionLabel = l10n.tr('scout_loc_gps_refresh');
      actionCallback = () async {
        final coord = await provider.refreshCurrentLocation(
          evaluateTransitions: true,
        );
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              coord != null
                  ? l10n.tr('gps_updated', {
                      'coord_4': coord.longitude.toStringAsFixed(4),
                    })
                  : l10n.tr('no_recent_gps_fix_returned_by'),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      };
    } else if (perm == LocationPermissionState.whileInUse) {
      dotColor = AppColors.twillAdaptive(context);
      message = l10n.tr('foreground_only_grant_always_allow_for');
      actionLabel = l10n.tr('always');
      actionCallback = () => provider.requestBackgroundPermission();
    } else if (perm == LocationPermissionState.deniedForever) {
      dotColor = AppColors.rooAdaptive(context);
      message = l10n.tr('location_permission_disabled_enable_in_system');
      actionLabel = l10n.tr('settings');
      actionCallback = () => provider.openLocationSettings();
    } else {
      dotColor = scoutAccent;
      message = l10n.tr('grant_location_permission_to_arm_native');
      actionLabel = l10n.tr('enable');
      actionCallback = () => provider.requestForegroundPermission();
    }

    return Container(
      decoration: scoutSurfaceDecoration(context, radius: 18),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dotColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary(context),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: actionCallback,
            style: TextButton.styleFrom(
              backgroundColor: scoutAccent.withValues(alpha: 0.14),
              foregroundColor: scoutAccent,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(0, 36),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: Text(
              actionLabel,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPillRow(
    BuildContext context, {
    required GeofenceProvider provider,
    required AppLocalizations l10n,
    required Color scoutAccent,
  }) {
    final armedCount = provider.armedCount;
    final triggeredCount = provider.reminders
        .where((r) => r.lastTriggeredAt != null || r.isCompleted)
        .length;
    final totalCount = provider.reminders.length;

    return Row(
      key: const Key('loc_rem_filter_row'),
      children: [
        Expanded(
          child: _FilterPill(
            pillKey: const Key('loc_filter_all'),
            label: '${l10n.tr('scout_loc_filter_all')} ($totalCount)',
            selected: _filter == _LocationFilter.all,
            accent: scoutAccent,
            onTap: () => setState(() => _filter = _LocationFilter.all),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FilterPill(
            pillKey: const Key('loc_filter_armed'),
            label: '${l10n.tr('scout_loc_filter_armed')} ($armedCount)',
            selected: _filter == _LocationFilter.armed,
            accent: scoutAccent,
            onTap: () => setState(() => _filter = _LocationFilter.armed),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FilterPill(
            pillKey: const Key('loc_filter_triggered'),
            label:
                '${l10n.tr('scout_loc_filter_triggered')} ($triggeredCount)',
            selected: _filter == _LocationFilter.triggered,
            accent: scoutAccent,
            onTap: () => setState(() => _filter = _LocationFilter.triggered),
          ),
        ),
      ],
    );
  }

  Widget _buildSavedPlacesStrip(
    BuildContext context, {
    required GeofenceProvider provider,
    required SavedPlace? selectedPlace,
    required AppLocalizations l10n,
    required Color scoutAccent,
  }) {
    final places = provider.places;
    final isDark = AppColors.isDark(context);

    return Column(
      key: _placesSectionKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.tr('scout_loc_saved_places'),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary(context),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ...places.map((place) {
                final selected = _selectedPlaceId == place.id;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    key: Key('loc_place_pill_${place.id}'),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _selectedPlaceId = selected ? null : place.id;
                      });
                    },
                    onLongPress: () => _showPlaceOptionsSheet(
                      context,
                      provider: provider,
                      place: place,
                      l10n: l10n,
                      scoutAccent: scoutAccent,
                    ),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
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
                            scoutPlaceCategoryIcon(place.category),
                            size: 15,
                            color: selected ? Colors.white : scoutAccent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            place.name,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary(context),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            place.formattedRadius,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: selected
                                  ? Colors.white.withValues(alpha: 0.85)
                                  : AppColors.textSecondary(context),
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              InkWell(
                key: const Key('loc_add_place_pill'),
                onTap: () => showSavedPlaceEditorDialog(context),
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
                    l10n.tr('scout_loc_place_short'),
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
        ),
        if (selectedPlace != null) ...[
          const SizedBox(height: 10),
          Container(
            decoration: scoutSurfaceDecoration(context, radius: 16),
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Row(
              children: [
                Icon(
                  scoutPlaceCategoryIcon(selectedPlace.category),
                  size: 18,
                  color: scoutAccent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedPlace.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      Text(
                        '${selectedPlace.formattedCoordinates} · ${selectedPlace.formattedRadius}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary(context),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.tr('edit_place'),
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: AppColors.textSecondary(context),
                  ),
                  onPressed: () => showSavedPlaceEditorDialog(
                    context,
                    existing: selectedPlace,
                  ),
                ),
                IconButton(
                  tooltip: l10n.tr('delete_place'),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.textSecondary(context),
                  ),
                  onPressed: () {
                    setState(() => _selectedPlaceId = null);
                    provider.deletePlace(selectedPlace.id);
                  },
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  void _showPlaceOptionsSheet(
    BuildContext context, {
    required GeofenceProvider provider,
    required SavedPlace place,
    required AppLocalizations l10n,
    required Color scoutAccent,
  }) {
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
              const SizedBox(height: 14),
              Text(
                place.name,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary(sheetCtx),
                ),
              ),
              const SizedBox(height: 8),
              SanctuaryHairlineRow(
                icon: Icons.add_alert_outlined,
                iconColor: scoutAccent,
                title: l10n.tr('add_reminder_for', {'place_name': place.name}),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  showLocationReminderEditorDialog(
                    context,
                    initialPlaceId: place.id,
                  );
                },
              ),
              SanctuaryHairlineRow(
                icon: Icons.edit_outlined,
                iconColor: AppColors.textSecondary(sheetCtx),
                title: l10n.tr('edit_place'),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  showSavedPlaceEditorDialog(context, existing: place);
                },
              ),
              SanctuaryHairlineRow(
                icon: Icons.delete_outline_rounded,
                iconColor: AppColors.rooAdaptive(sheetCtx),
                title: l10n.tr('delete_place'),
                showDivider: false,
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  if (_selectedPlaceId == place.id) {
                    setState(() => _selectedPlaceId = null);
                  }
                  provider.deletePlace(place.id);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReminderCard(
    BuildContext context, {
    required GeofenceProvider provider,
    required LocationReminder item,
    required SavedPlace? place,
    required AppLocalizations l10n,
    required Color scoutAccent,
    required Color sageAccent,
  }) {
    final placeName = place?.name ?? l10n.tr('unknown_place');
    final radiusLabel = place != null ? ' · ${place.formattedRadius}' : '';
    final freqLabel = item.oneTimeOnly
        ? l10n.tr('scout_loc_trigger_once')
        : l10n.tr('repeats_m_cooldown', {
            'item_safeCooldownMinutes': item.safeCooldownMinutes,
          });
    final subtitle =
        '${item.triggerType.displayName} · $placeName$radiusLabel · $freqLabel';

    return SwipeActionCard.deleteOnly(
      dismissKey: ValueKey('loc_swipe_${item.id}'),
      borderRadius: 14,
      swipeLeftStyle: SwipeActionStyle(
        label: l10n.tr('delete_reminder'),
        icon: Icons.delete_outline_rounded,
        color: AppColors.rooAdaptive(context),
      ),
      onSwipeLeft: () => provider.deleteReminder(item.id),
      child: InkWell(
        key: Key('loc_reminder_card_${item.id}'),
        onTap: () => showLocationReminderEditorDialog(
          context,
          existing: item,
        ),
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 11),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            decoration: item.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                            color: item.isCompleted
                                ? AppColors.textSecondary(context)
                                : AppColors.textPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary(context),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  scoutSwitch(
                    context: context,
                    value: item.isEnabled,
                    onChanged: (_) => provider.toggleEnabled(item.id),
                  ),
                ],
              ),
            ),
            Divider(
              height: 0.5,
              thickness: 0.5,
              color: AppColors.hairline(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSimulatorAndActivitySheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheetSurface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final l10n = sheetCtx.l10n;
        final provider = sheetCtx.watch<GeofenceProvider>();
        final scoutAccent = AppColors.scoutAdaptive(sheetCtx);
        final sageAccent = AppColors.sageAdaptive(sheetCtx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: SingleChildScrollView(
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
                  const SizedBox(height: 14),
                  _buildSimulatorAndActivitySection(
                    sheetCtx,
                    provider: provider,
                    l10n: l10n,
                    scoutAccent: scoutAccent,
                    sageAccent: sageAccent,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSimulatorAndActivitySection(
    BuildContext context, {
    required GeofenceProvider provider,
    required AppLocalizations l10n,
    required Color scoutAccent,
    required Color sageAccent,
  }) {
    final places = provider.places;
    final selectedPlace = places.isEmpty
        ? null
        : places.firstWhere(
            (p) => p.id == _simPlaceId,
            orElse: () => places.first,
          );

    return Column(
      key: _activitySectionKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.tr('scout_loc_activity_simulator'),
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary(context),
          ),
        ),
        const SizedBox(height: 10),
        if (selectedPlace != null) ...[
          Container(
            decoration: scoutSurfaceDecoration(context, radius: 20),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.radar_rounded, color: scoutAccent, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('geofence_boundary_simulator'),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.tr('test_arrival_and_departure_alerts_at'),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: selectedPlace.id,
                  isExpanded: true,
                  dropdownColor: AppColors.sheetSurface(context),
                  decoration: InputDecoration(
                    labelText: l10n.tr('target_place'),
                    isDense: true,
                  ),
                  items: places
                      .map(
                        (p) => DropdownMenuItem(
                          value: p.id,
                          child: Row(
                            children: [
                              Icon(
                                scoutPlaceCategoryIcon(p.category),
                                size: 16,
                                color: scoutAccent,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  p.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => _simPlaceId = val),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        key: const Key('loc_sim_arrive_btn'),
                        onPressed: () async {
                          await provider.evaluateCoordinateSweep(
                            selectedPlace.clampedLatitude + 0.05,
                            selectedPlace.clampedLongitude + 0.05,
                            isSimulated: true,
                          );
                          final fired = await provider.evaluateCoordinateSweep(
                            selectedPlace.clampedLatitude,
                            selectedPlace.clampedLongitude,
                            isSimulated: true,
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                fired.isEmpty
                                    ? l10n.tr(
                                        'simulated_arrival_at_no_matching_arrival',
                                        {'selectedPlace_name': selectedPlace.name},
                                      )
                                    : l10n.tr(
                                        'arrival_fired_reminder_s_at',
                                        {
                                          'fired_length': fired.length,
                                          'selectedPlace_name':
                                              selectedPlace.name,
                                        },
                                      ),
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          backgroundColor: scoutAccent.withValues(alpha: 0.12),
                          foregroundColor: scoutAccent,
                          minimumSize: const Size(0, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        icon: const Icon(Icons.login_rounded, size: 15),
                        label: Text(
                          l10n.tr('simulate_arrive'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextButton.icon(
                        key: const Key('loc_sim_leave_btn'),
                        onPressed: () async {
                          await provider.evaluateCoordinateSweep(
                            selectedPlace.clampedLatitude,
                            selectedPlace.clampedLongitude,
                            isSimulated: true,
                          );
                          final fired = await provider.evaluateCoordinateSweep(
                            selectedPlace.clampedLatitude + 0.05,
                            selectedPlace.clampedLongitude + 0.05,
                            isSimulated: true,
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                fired.isEmpty
                                    ? l10n.tr(
                                        'simulated_departure_from_no_matching_departure',
                                        {'selectedPlace_name': selectedPlace.name},
                                      )
                                    : l10n.tr(
                                        'departure_fired_reminder_s_from',
                                        {
                                          'fired_length': fired.length,
                                          'selectedPlace_name':
                                              selectedPlace.name,
                                        },
                                      ),
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          backgroundColor: scoutAccent.withValues(alpha: 0.12),
                          foregroundColor: scoutAccent,
                          minimumSize: const Size(0, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 15),
                        label: Text(
                          l10n.tr('simulate_leave'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.tr('recent_trigger_log'),
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary(context),
              ),
            ),
            if (provider.logs.isNotEmpty)
              TextButton(
                onPressed: provider.clearLogs,
                child: Text(
                  l10n.tr('clear_3'),
                  style: TextStyle(fontSize: 12, color: scoutAccent),
                ),
              ),
          ],
        ),
        if (provider.logs.isEmpty)
          Container(
            decoration: scoutSurfaceDecoration(context, radius: 20),
            padding: const EdgeInsets.all(16),
            child: Text(
              l10n.tr('no_geofence_events_recorded_yet'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary(context),
              ),
            ),
          )
        else
          Container(
            decoration: scoutSurfaceDecoration(context, radius: 20),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                for (var i = 0; i < provider.logs.length; i++)
                  Builder(
                    builder: (ctx) {
                      final log = provider.logs[i];
                      final timeStr =
                          l10n.formatDate(log.triggeredAt, 'MMM d • HH:mm');
                      return SanctuaryHairlineRow(
                        icon: scoutTransitionEventIcon(log.event),
                        iconColor: scoutAccent,
                        title: log.reminderTitle,
                        subtitle:
                            '${log.event.displayName} ${log.placeName} · $timeStr',
                        trailingTabular: true,
                        showDivider: i < provider.logs.length - 1,
                        trailing: BirdStatusPill(
                          label: log.isSimulated
                              ? l10n.tr('simulated')
                              : l10n.tr('native_os'),
                          dotColor: log.isSimulated
                              ? AppColors.twillAdaptive(ctx)
                              : sageAccent,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color scoutAccent,
    required String ctaLabel,
    required VoidCallback onCta,
  }) {
    return Container(
      decoration: scoutSurfaceDecoration(context, radius: 20),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        children: [
          Icon(icon, size: 36, color: scoutAccent),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary(context),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: onCta,
            style: FilledButton.styleFrom(
              backgroundColor: scoutAccent,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: Text(
              ctaLabel,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final Key? pillKey;
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _FilterPill({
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
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(999),
      child: Container(
        constraints: const BoxConstraints(minHeight: 42),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? accent
              : (isDark ? AppColors.darkCard : AppColors.lightCard),
          borderRadius: BorderRadius.circular(999),
          border: !selected && !isDark
              ? Border.all(
                  color: AppColors.lightCardEdgeHairline,
                  width: 0.5,
                )
              : null,
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textPrimary(context),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens a modal bottom sheet to create or edit a [LocationReminder].
Future<void> showLocationReminderEditorDialog(
  BuildContext context, {
  LocationReminder? existing,
  String? initialPlaceId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.sheetSurface(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _LocationReminderEditorSheet(
      existing: existing,
      initialPlaceId: initialPlaceId,
    ),
  );
}

class _LocationReminderEditorSheet extends StatefulWidget {
  final LocationReminder? existing;
  final String? initialPlaceId;

  const _LocationReminderEditorSheet({
    this.existing,
    this.initialPlaceId,
  });

  @override
  State<_LocationReminderEditorSheet> createState() =>
      _LocationReminderEditorSheetState();
}

class _LocationReminderEditorSheetState
    extends State<_LocationReminderEditorSheet> {
  late TextEditingController _titleCtrl;
  late TextEditingController _notesCtrl;
  String? _selectedPlaceId;
  late GeofenceTriggerType _triggerType;
  late AlarmCategory _category;
  late bool _oneTimeOnly;
  late bool _checkDeparture;
  late int _cooldown;
  bool _showMoreOptions = false;

  @override
  void initState() {
    super.initState();
    final provider = Provider.of<GeofenceProvider>(context, listen: false);
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _selectedPlaceId = e?.placeId ??
        widget.initialPlaceId ??
        (provider.places.isNotEmpty ? provider.places.first.id : null);
    _triggerType = e?.triggerType ?? GeofenceTriggerType.arrive;
    _category =
        e?.category ?? AlarmCategory.fromType(AlarmCategoryType.personal);
    _oneTimeOnly = e?.oneTimeOnly ?? false;
    _checkDeparture = e?.checkDepartureChecklist ?? false;
    _cooldown = e?.cooldownMinutes ?? 30;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = Provider.of<GeofenceProvider>(context);
    final places = provider.places;
    final scoutAccent = AppColors.scoutAdaptive(context);
    if (_selectedPlaceId == null && places.isNotEmpty) {
      _selectedPlaceId = places.first.id;
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.scrimHandle(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existing == null
                          ? l10n.tr('new_location_reminder')
                          : l10n.tr('edit_location_reminder'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                  ),
                  if (widget.existing != null)
                    TextButton.icon(
                      key: Key('loc_simulate_btn_${widget.existing!.id}'),
                      onPressed: () async {
                        final item = widget.existing!;
                        final placeName =
                            provider.findPlaceById(item.placeId)?.name ??
                                l10n.tr('unknown_place');
                        await provider.simulateTrigger(item.id);
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              l10n.tr('test_triggered_near', {
                                'item_title': item.title,
                                'placeName': placeName,
                              }),
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.notifications_active_outlined,
                        size: 15,
                      ),
                      label: Text(
                        l10n.tr('scout_loc_simulate_short'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: scoutAccent,
                        backgroundColor: scoutAccent.withValues(alpha: 0.12),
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
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _titleCtrl,
                autofocus: true,
                decoration: scoutSoftFilledInputDecoration(
                  context,
                  labelText: l10n.tr('remind_me_to'),
                  hintText: l10n.tr('e_g_take_gym_bag_buy'),
                  prefixIcon: Icons.notifications_active_outlined,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notesCtrl,
                decoration: scoutSoftFilledInputDecoration(
                  context,
                  labelText: l10n.tr('notes_optional'),
                  prefixIcon: Icons.notes_rounded,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      l10n.tr('designated_place'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final added = await showSavedPlaceEditorDialog(context);
                      if (added != null && mounted) {
                        setState(() => _selectedPlaceId = added.id);
                      }
                    },
                    icon: Icon(
                      Icons.add_location_outlined,
                      size: 16,
                      color: scoutAccent,
                    ),
                    label: Text(
                      l10n.tr('new_place'),
                      style: TextStyle(fontSize: 12, color: scoutAccent),
                    ),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
              if (places.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.twillAdaptive(context)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    l10n.tr('add_a_place_first_using_new'),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: places.any((p) => p.id == _selectedPlaceId)
                      ? _selectedPlaceId
                      : places.first.id,
                  isExpanded: true,
                  dropdownColor: AppColors.sheetSurface(context),
                  decoration: scoutSoftFilledInputDecoration(
                    context,
                    prefixIcon: Icons.place_outlined,
                    isDense: true,
                  ),
                  items: places
                      .map(
                        (p) => DropdownMenuItem(
                          value: p.id,
                          child: Row(
                            children: [
                              Icon(
                                scoutPlaceCategoryIcon(p.category),
                                size: 16,
                                color: scoutAccent,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${p.name} (${p.formattedRadius})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => _selectedPlaceId = val),
                ),
              const SizedBox(height: 14),
              Text(
                l10n.tr('geofence_trigger_event'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary(context),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < GeofenceTriggerType.values.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final t = GeofenceTriggerType.values[i];
                          final selected = _triggerType == t;
                          final isDark = AppColors.isDark(context);
                          return InkWell(
                            onTap: () => setState(() => _triggerType = t),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? scoutAccent
                                    : (isDark
                                        ? const Color(0xFF2A2927)
                                        : const Color(0xFFF2EFE9)),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    scoutTriggerTypeIcon(t),
                                    size: 14,
                                    color:
                                        selected ? Colors.white : scoutAccent,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      t.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: selected
                                            ? Colors.white
                                            : AppColors.textPrimary(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              InkWell(
                key: const Key('loc_rem_more_options_btn'),
                onTap: () =>
                    setState(() => _showMoreOptions = !_showMoreOptions),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        _showMoreOptions
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 19,
                        color: scoutAccent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        l10n.tr('scout_loc_more_options'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: scoutAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_showMoreOptions) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.tr('one_time_trigger'),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            l10n.tr('automatically_complete_after_firing_once'),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    scoutSwitch(
                      context: context,
                      value: _oneTimeOnly,
                      onChanged: (val) => setState(() => _oneTimeOnly = val),
                    ),
                  ],
                ),
                if (!_oneTimeOnly) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    initialValue: _cooldown,
                    isExpanded: true,
                    dropdownColor: AppColors.sheetSurface(context),
                    decoration: scoutSoftFilledInputDecoration(
                      context,
                      labelText: l10n.tr('re_trigger_cooldown'),
                      prefixIcon: Icons.hourglass_bottom_outlined,
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 0,
                        child: Text(l10n.tr('no_cooldown')),
                      ),
                      DropdownMenuItem(
                        value: 15,
                        child: Text(l10n.tr('k_15_minutes')),
                      ),
                      DropdownMenuItem(
                        value: 30,
                        child: Text(l10n.tr('k_30_minutes')),
                      ),
                      DropdownMenuItem(
                        value: 60,
                        child: Text(l10n.tr('k_1_hour')),
                      ),
                      DropdownMenuItem(
                        value: 240,
                        child: Text(l10n.tr('k_4_hours')),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _cooldown = val);
                    },
                  ),
                ],
                if (_triggerType != GeofenceTriggerType.arrive) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.tr('include_beforeyougo_check'),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              l10n.tr('remind_to_check_keys_wallet_essentials'),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      scoutSwitch(
                        context: context,
                        value: _checkDeparture,
                        onChanged: (val) =>
                            setState(() => _checkDeparture = val),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  l10n.tr('scout_loc_reminder_category'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  key: const Key('loc_rem_category_wrap'),
                  spacing: 8,
                  runSpacing: 8,
                  children: AlarmCategory.predefined.map((cat) {
                    final selected = _category.type == cat.type;
                    return ChoiceChip(
                      selected: selected,
                      label: Text(
                        cat.displayName,
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : AppColors.textPrimary(context),
                        ),
                      ),
                      selectedColor: scoutAccent,
                      side: BorderSide.none,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _category = cat),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      child: Text(l10n.tr('cancel')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: _selectedPlaceId == null
                          ? null
                          : () async {
                              final title = _titleCtrl.text.trim();
                              if (title.isEmpty) return;

                              final now = DateTime.now();
                              final e = widget.existing;
                              final item = LocationReminder(
                                id: e?.id ?? const Uuid().v4(),
                                title: title,
                                notes: _notesCtrl.text.trim(),
                                placeId: _selectedPlaceId!,
                                triggerType: _triggerType,
                                category: _category,
                                isEnabled: e?.isEnabled ?? true,
                                isCompleted: e?.isCompleted ?? false,
                                oneTimeOnly: _oneTimeOnly,
                                cooldownMinutes: _cooldown,
                                checkDepartureChecklist: _checkDeparture,
                                lastTriggeredAt: e?.lastTriggeredAt,
                                completedAt: e?.completedAt,
                                createdAt: e?.createdAt ?? now,
                              );

                              if (e == null) {
                                await provider.addReminder(item);
                              } else {
                                await provider.updateReminder(item);
                              }
                              if (context.mounted) Navigator.of(context).pop();
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: scoutAccent,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      child: Text(
                        widget.existing == null
                            ? l10n.tr('save_trigger')
                            : l10n.tr('update_trigger'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens a modal bottom sheet to create or edit a designated [SavedPlace].
Future<SavedPlace?> showSavedPlaceEditorDialog(
  BuildContext context, {
  SavedPlace? existing,
}) {
  return showModalBottomSheet<SavedPlace>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.sheetSurface(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _SavedPlaceEditorSheet(existing: existing),
  );
}

class _SavedPlaceEditorSheet extends StatefulWidget {
  final SavedPlace? existing;

  const _SavedPlaceEditorSheet({this.existing});

  @override
  State<_SavedPlaceEditorSheet> createState() => _SavedPlaceEditorSheetState();
}

class _SavedPlaceEditorSheetState extends State<_SavedPlaceEditorSheet> {
  late TextEditingController _nameCtrl;
  late TextEditingController _addrCtrl;
  late TextEditingController _latCtrl;
  late TextEditingController _lngCtrl;
  late PlaceCategory _category;
  late double _radiusMeters;
  late double _defaultLat;
  late double _defaultLng;
  bool _isFetchingGps = false;

  @override
  void initState() {
    super.initState();
    final provider = Provider.of<GeofenceProvider>(context, listen: false);
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _addrCtrl = TextEditingController(text: e?.address ?? '');
    _defaultLat = e?.latitude ??
        provider.lastKnownCoordinate?.latitude ??
        37.7749;
    _defaultLng = e?.longitude ??
        provider.lastKnownCoordinate?.longitude ??
        -122.4194;
    _latCtrl = TextEditingController(text: _defaultLat.toStringAsFixed(5));
    _lngCtrl = TextEditingController(text: _defaultLng.toStringAsFixed(5));
    _category = e?.category ?? PlaceCategory.home;
    _radiusMeters = e?.clampedRadiusMeters ?? _category.defaultRadiusMeters;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addrCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = Provider.of<GeofenceProvider>(context, listen: false);
    final scoutAccent = AppColors.scoutAdaptive(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.scrimHandle(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                widget.existing == null
                    ? l10n.tr('add_saved_place')
                    : l10n.tr('edit_saved_place'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary(context),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _nameCtrl,
                autofocus: true,
                decoration: scoutSoftFilledInputDecoration(
                  context,
                  labelText: l10n.tr('place_name'),
                  hintText: l10n.tr('e_g_home_supermarket_office'),
                  prefixIcon: Icons.label_outline_rounded,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _addrCtrl,
                decoration: scoutSoftFilledInputDecoration(
                  context,
                  labelText: l10n.tr('address_or_landmark_optional'),
                  prefixIcon: Icons.signpost_outlined,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.tr('scout_loc_place_category'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary(context),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                key: const Key('loc_place_category_wrap'),
                spacing: 8,
                runSpacing: 8,
                children: PlaceCategory.values.map((cat) {
                  final selected = _category == cat;
                  return ChoiceChip(
                    selected: selected,
                    avatar: Icon(
                      scoutPlaceCategoryIcon(cat),
                      size: 15,
                      color: selected ? Colors.white : scoutAccent,
                    ),
                    label: Text(
                      cat.displayName,
                      style: TextStyle(
                        color: selected
                            ? Colors.white
                            : AppColors.textPrimary(context),
                      ),
                    ),
                    selectedColor: scoutAccent,
                    side: BorderSide.none,
                    showCheckmark: false,
                    onSelected: (_) {
                      setState(() {
                        _category = cat;
                        if (widget.existing == null) {
                          _radiusMeters = cat.defaultRadiusMeters;
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextButton.icon(
                onPressed: _isFetchingGps
                    ? null
                    : () async {
                        setState(() => _isFetchingGps = true);
                        final coord = await provider.refreshCurrentLocation();
                        if (coord != null && mounted) {
                          _latCtrl.text = coord.latitude.toStringAsFixed(5);
                          _lngCtrl.text = coord.longitude.toStringAsFixed(5);
                        }
                        if (mounted) setState(() => _isFetchingGps = false);
                      },
                style: TextButton.styleFrom(
                  backgroundColor: scoutAccent.withValues(alpha: 0.12),
                  foregroundColor: scoutAccent,
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                icon: const Icon(Icons.my_location_rounded, size: 16),
                label: Text(
                  _isFetchingGps
                      ? l10n.tr('locating_gps')
                      : l10n.tr('use_current_gps_location'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _latCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.tr('latitude'),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _lngCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l10n.tr('longitude'),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.tr('geofence_radius'),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.tr('meters', {
                      'radiusMeters_round': _radiusMeters.round(),
                    }),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: scoutAccent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              Slider(
                value: _radiusMeters.clamp(50.0, 2000.0),
                min: 50.0,
                max: 2000.0,
                divisions: 39,
                activeColor: scoutAccent,
                label: '${_radiusMeters.round()} m',
                onChanged: (val) => setState(() => _radiusMeters = val),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      child: Text(l10n.tr('cancel')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () async {
                        final name = _nameCtrl.text.trim();
                        if (name.isEmpty) return;
                        final lat =
                            double.tryParse(_latCtrl.text.trim()) ??
                            _defaultLat;
                        final lng =
                            double.tryParse(_lngCtrl.text.trim()) ??
                            _defaultLng;
                        final e = widget.existing;
                        final place = SavedPlace(
                          id: e?.id ?? const Uuid().v4(),
                          name: name,
                          address: _addrCtrl.text.trim(),
                          latitude: lat,
                          longitude: lng,
                          radiusMeters: _radiusMeters,
                          category: _category,
                          createdAt: e?.createdAt ?? DateTime.now(),
                        );
                        if (e == null) {
                          await provider.addPlace(place);
                        } else {
                          await provider.updatePlace(place);
                        }
                        if (context.mounted) Navigator.of(context).pop(place);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: scoutAccent,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      child: Text(
                        l10n.tr('save_place'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
