import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/seren_relaxation_models.dart';
import '../../../providers/journal_provider.dart';
import '../../../providers/seren_relaxation_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../widgets/seren_visual_canvas.dart';
import '../nest/bird_house_shared.dart';
import 'seren_body_care_shared.dart';
import 'seren_breathing_screen.dart';
import 'seren_story_reader_screen.dart';

class SerenRelaxationScreen extends StatefulWidget {
  final RelaxationTimeOfDayMode? initialTimeOfDayMode;
  final int initialTabIndex;

  const SerenRelaxationScreen({
    super.key,
    this.initialTimeOfDayMode,
    this.initialTabIndex = 0,
  });

  @override
  State<SerenRelaxationScreen> createState() => _SerenRelaxationScreenState();
}

class _SerenRelaxationScreenState extends State<SerenRelaxationScreen> {
  late int _roomIndex; // 0 = Sounds, 1 = Scenes, 2 = Read, 3 = Guided
  bool _mixerExpanded = false;
  AmbientSoundCategory? _selectedSoundCategory;
  bool _favoritesOnlySounds = false;
  final TextEditingController _soundSearchCtrl = TextEditingController();
  String _soundSearchQuery = '';
  final Set<String> _expandedSpatialTracks = <String>{};
  VisualEnvironmentCategory? _selectedVisualCategory;
  String _readingFilter = 'all';

  @override
  void initState() {
    super.initState();
    _roomIndex = widget.initialTabIndex.clamp(0, 3);
    if (widget.initialTimeOfDayMode != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context
            .read<SerenRelaxationProvider>()
            .setTimeOfDayMode(widget.initialTimeOfDayMode!);
      });
    }
  }

  @override
  void dispose() {
    _soundSearchCtrl.dispose();
    super.dispose();
  }

  Widget _hairline(BuildContext context, {double vertical = 16}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: vertical),
      child: Divider(
        height: 1,
        thickness: 0.5,
        color: AppColors.divider(context),
      ),
    );
  }

  double _roomBottomPadding(BuildContext context, bool hasActivePlayback) {
    return 104.0 +
        MediaQuery.paddingOf(context).bottom +
        (hasActivePlayback ? 68.0 : 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final seren = context.watch<SerenRelaxationProvider>();
    final serenAccent = AppColors.serenAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);
    final hasActivePlayback = seren.isMixerPlaying ||
        seren.isTtsPlaying ||
        seren.isTtsPaused;

    return Scaffold(
      key: const Key('seren_relaxation_screen'),
      backgroundColor: AppColors.serenWarmCanvas(context),
      appBar: AppBar(
        backgroundColor: AppColors.serenWarmCanvas(context),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 4,
        title: Text(
          l10n.tr('seren_relax_title'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 21,
            letterSpacing: -0.3,
            color: AppColors.serenWarmTextPrimary(context),
          ),
        ),
        actions: [
          IconButton(
            key: const Key('seren_sleep_timer_btn'),
            tooltip: l10n.tr('seren_timer_title'),
            onPressed: () => _showSleepTimerSheet(context),
            icon: Badge(
              isLabelVisible: seren.isTimerActive,
              backgroundColor: serenAccent,
              textColor: Colors.white,
              label: Text(
                seren.formattedTimerRemaining,
                style: const TextStyle(
                  fontSize: 10,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              child: Icon(
                seren.isTimerActive
                    ? Icons.timer_rounded
                    : Icons.timer_outlined,
                color: seren.isTimerActive
                    ? serenAccent
                    : AppColors.serenWarmTextPrimary(context),
              ),
            ),
          ),
          IconButton(
            key: const Key('seren_reminders_btn'),
            tooltip: l10n.tr('seren_reminders_title'),
            onPressed: () => _showRemindersSheet(context),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.serenWarmTextPrimary(context),
                ),
                if (seren.isMediaSessionActive)
                  Positioned(
                    right: -1,
                    top: -1,
                    child: Container(
                      key: const Key('seren_media_session_active_dot'),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: sageAccent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _buildHeaderControls(context, seren, l10n),
              Expanded(
                child: IndexedStack(
                  index: _roomIndex,
                  children: [
                    _buildSoundsRoom(context, seren, l10n),
                    TickerMode(
                      enabled: _roomIndex == 1,
                      child: _buildScenesRoom(context, seren, l10n),
                    ),
                    _buildReadRoom(context, seren, l10n),
                    _buildGuidedRoom(context, seren, l10n),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasActivePlayback) ...[
                    _buildFloatingMiniPlayer(context, seren, l10n),
                    const SizedBox(height: 8),
                  ],
                  _buildBottomRoomSwitcher(context, l10n),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // HEADER TIME LENS + ROUTE GUARD NOTICES
  // ===========================================================================

  Widget _buildHeaderControls(
    BuildContext context,
    SerenRelaxationProvider seren,
    AppLocalizations l10n,
  ) {
    final serenAccent = AppColors.serenAdaptive(context);
    final orderedModes = const [
      RelaxationTimeOfDayMode.morning,
      RelaxationTimeOfDayMode.evening,
      RelaxationTimeOfDayMode.anytime,
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: orderedModes.map((mode) {
                final selected = seren.timeOfDayMode == mode;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    key: Key('seren_time_lens_${mode.name}'),
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => seren.setTimeOfDayMode(mode),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 38),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? serenAccent
                            : AppColors.serenWarmCard(context),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            mode.icon,
                            size: 14,
                            color: selected
                                ? Colors.white
                                : AppColors.serenWarmTextSecondary(context),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            mode.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : AppColors.serenWarmTextPrimary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          if (seren.pausedByHardwareDisconnect)
            _buildHardwareDisconnectBanner(context, seren, l10n),
        ],
      ),
    );
  }

  Widget _buildHardwareDisconnectBanner(
    BuildContext context,
    SerenRelaxationProvider seren,
    AppLocalizations l10n,
  ) {
    final event = seren.lastRouteDisconnectEvent;
    final message = l10n.tr(
      event?.noticeTranslationKey ?? 'seren_disconnect_notice_generic',
    );
    final deviceLabel = event?.deviceName;
    final iconData = (event?.isBluetooth ?? false)
        ? Icons.bluetooth_disabled_rounded
        : Icons.headset_off_rounded;
    final serenAccent = AppColors.serenAdaptive(context);

    return Container(
      key: const Key('seren_headphone_disconnect_banner'),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.heroWashForAccent(context, AppColors.seren),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(iconData, size: 18, color: serenAccent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              deviceLabel != null && deviceLabel.trim().isNotEmpty
                  ? '$message ($deviceLabel)'
                  : message,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary(context),
              ),
            ),
          ),
          TextButton(
            key: const Key('seren_dismiss_disconnect_banner'),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              foregroundColor: serenAccent,
            ),
            onPressed: seren.dismissHardwareDisconnectNotice,
            child: Text(l10n.tr('seren_action_dismiss')),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // FLOATING MINI-PLAYER PILL & 4-ROOM BOTTOM SWITCHER
  // ===========================================================================

  Widget _buildFloatingMiniPlayer(
    BuildContext context,
    SerenRelaxationProvider seren,
    AppLocalizations l10n,
  ) {
    final serenAccent = AppColors.serenAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);
    final isDark = AppColors.isDark(context);
    final isPlaying = seren.isMixerPlaying || seren.isTtsPlaying;
    final title = _miniPlayerTitle(seren, l10n);

    return Container(
      key: const Key('seren_floating_mini_player'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cardSurface(context),
        borderRadius: BorderRadius.circular(999),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: isPlaying ? sageAccent : serenAccent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(context),
              ),
            ),
          ),
          if (seren.isTimerActive)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Text(
                seren.formattedTimerRemaining,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: serenAccent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          SizedBox(
            width: 48,
            height: 48,
            child: IconButton(
              key: const Key('seren_mini_player_play_pause'),
              onPressed: () {
                if (isPlaying) {
                  if (seren.isMixerPlaying) seren.pauseMixerPlayback();
                  if (seren.isTtsPlaying) seren.pauseReadingTts();
                } else {
                  if (seren.isTtsPaused) {
                    seren.resumeReadingTts();
                  } else {
                    seren.startMixerPlayback();
                  }
                }
              },
              icon: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: serenAccent,
              ),
            ),
          ),
          SizedBox(
            width: 48,
            height: 48,
            child: IconButton(
              key: const Key('seren_mini_player_stop'),
              tooltip: l10n.tr('seren_mini_player_stop'),
              onPressed: seren.stopAllPlayback,
              icon: Icon(
                Icons.stop_rounded,
                color: AppColors.textSecondary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _miniPlayerTitle(
    SerenRelaxationProvider seren,
    AppLocalizations l10n,
  ) {
    if ((seren.isTtsPlaying || seren.isTtsPaused) &&
        seren.activeReading != null) {
      return seren.activeReading!.title;
    }
    if (seren.activeSoundscapeId != null) {
      final all = [...seren.curatedPresets, ...seren.customSoundscapes];
      final match = all.where((s) => s.id == seren.activeSoundscapeId).toList();
      if (match.isNotEmpty) return match.first.displayName;
    }
    if (seren.activeTracks.isNotEmpty) {
      return seren.activeTracks
          .map((t) => SerenRelaxationCatalog.soundById(t.soundId).title)
          .join(' + ');
    }
    return l10n.tr('seren_screen_title');
  }

  Widget _buildBottomRoomSwitcher(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final isDark = AppColors.isDark(context);
    final serenAccent = AppColors.serenAdaptive(context);
    final rooms = [
      (
        idx: 0,
        key: const Key('seren_room_tab_sounds'),
        icon: Icons.graphic_eq_rounded,
        label: l10n.tr('seren_room_sounds'),
      ),
      (
        idx: 1,
        key: const Key('seren_room_tab_scenes'),
        icon: Icons.landscape_rounded,
        label: l10n.tr('seren_room_scenes'),
      ),
      (
        idx: 2,
        key: const Key('seren_room_tab_read'),
        icon: Icons.menu_book_rounded,
        label: l10n.tr('seren_room_read'),
      ),
      (
        idx: 3,
        key: const Key('seren_room_tab_guided'),
        icon: Icons.air_rounded,
        label: l10n.tr('seren_room_guided'),
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.cardSurface(context),
        borderRadius: BorderRadius.circular(999),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.40),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        children: rooms.map((room) {
          final selected = _roomIndex == room.idx;
          return Expanded(
            child: InkWell(
              key: room.key,
              borderRadius: BorderRadius.circular(999),
              onTap: () => setState(() => _roomIndex = room.idx),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? serenAccent : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      room.icon,
                      size: 16,
                      color: selected
                          ? Colors.white
                          : AppColors.textSecondary(context),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        room.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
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
            ),
          );
        }).toList(),
      ),
    );
  }

  // ===========================================================================
  // ROOM 1: SOUNDS (25 PROCEDURAL + 4 PACKS + 6-TRACK MIXER WITH PROGRESSIVE EQ)
  // ===========================================================================

  Widget _buildSoundsRoom(
    BuildContext context,
    SerenRelaxationProvider seren,
    AppLocalizations l10n,
  ) {
    final serenAccent = AppColors.serenAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);
    final hasActivePlayback = seren.isMixerPlaying ||
        seren.isTtsPlaying ||
        seren.isTtsPaused;
    final query = _soundSearchQuery.trim().toLowerCase();
    final pool = _favoritesOnlySounds
        ? seren.favoriteSounds
        : seren.soundsForCategory(_selectedSoundCategory);
    final filteredSounds = query.isEmpty
        ? pool
        : pool
            .where(
              (s) =>
                  s.title.toLowerCase().contains(query) ||
                  s.description.toLowerCase().contains(query),
            )
            .toList();
    final installedPacksCount = seren.seasonalSoundPacks
        .where((p) => seren.isSoundPackInstalled(p.id))
        .length;

    return ListView(
      key: const Key('seren_sounds_room_list'),
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        _roomBottomPadding(context, hasActivePlayback),
      ),
      children: [
        // Collapsible Active Mix Bar + Mixer
        _buildMultiTrackMixerHero(context, seren, l10n),
        const SizedBox(height: 18),

        // Curated Presets & Saved Soundscapes
        _buildPresetsAndSavedMixesSection(context, seren, l10n),

        const SizedBox(height: 14),

        // Compact Seasonal & Regional Packs Row
        InkWell(
          key: const Key('seren_packs_row'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showSeasonalPacksSheet(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: serenWarmCardDecoration(context, radius: 16),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: serenAccent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.forest_rounded,
                    size: 18,
                    color: serenAccent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.tr('seren_packs_row_title', {
                      'count': seren.seasonalSoundPacks.length,
                    }),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.serenWarmTextPrimary(context),
                    ),
                  ),
                ),
                if (installedPacksCount > 0) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: sageAccent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      l10n.tr('seren_packs_installed_count', {
                        'count': installedPacksCount,
                      }),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: sageAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.serenWarmTextSecondary(context),
                ),
              ],
            ),
          ),
        ),

        _hairline(context),

        // Sound Library Header + Search + Category Chips
        Text(
          l10n.tr('seren_section_sound_library'),
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: AppColors.serenWarmTextPrimary(context),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key('seren_sound_search_input'),
          controller: _soundSearchCtrl,
          onChanged: (v) => setState(() => _soundSearchQuery = v),
          decoration: serenWarmInputDecoration(
            context,
            hintText: l10n.tr('seren_search_sounds_hint'),
            prefixIcon: const Icon(Icons.search_rounded, size: 19),
            suffixIcon: _soundSearchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      _soundSearchCtrl.clear();
                      setState(() => _soundSearchQuery = '');
                    },
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 11,
            ),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _soundFilterChip(
                context,
                selected: !_favoritesOnlySounds && _selectedSoundCategory == null,
                label: l10n.tr('seren_filter_all'),
                onTap: () => setState(() {
                  _favoritesOnlySounds = false;
                  _selectedSoundCategory = null;
                }),
              ),
              ...AmbientSoundCategory.values.map((cat) {
                return _soundFilterChip(
                  context,
                  selected:
                      !_favoritesOnlySounds && _selectedSoundCategory == cat,
                  icon: cat.icon,
                  label: cat.label,
                  onTap: () => setState(() {
                    _favoritesOnlySounds = false;
                    _selectedSoundCategory = cat;
                  }),
                );
              }),
              _soundFilterChip(
                context,
                selected: _favoritesOnlySounds,
                icon: Icons.favorite_border_rounded,
                label: l10n.tr('seren_section_favorites'),
                onTap: () => setState(() {
                  _favoritesOnlySounds = true;
                  _selectedSoundCategory = null;
                }),
              ),
              _soundFilterChip(
                context,
                chipKey: const Key('seren_filter_packs_chip'),
                selected: false,
                icon: Icons.download_for_offline_outlined,
                label: l10n.tr('seren_filter_packs'),
                onTap: () => _showSeasonalPacksSheet(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 1-Tap 2-Column Sound Grid (Muted Periwinkle & Sage Tints)
        for (int i = 0; i < filteredSounds.length; i += 2) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _buildSoundGridTile(
                    context,
                    seren,
                    l10n,
                    filteredSounds[i],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: i + 1 < filteredSounds.length
                      ? _buildSoundGridTile(
                          context,
                          seren,
                          l10n,
                          filteredSounds[i + 1],
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          if (i + 2 < filteredSounds.length) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildSoundGridTile(
    BuildContext context,
    SerenRelaxationProvider seren,
    AppLocalizations l10n,
    AmbientSoundItem sound,
  ) {
    final serenAccent = AppColors.serenAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);
    final inMix = seren.isSoundInMix(sound.id);
    final isFav = seren.isSoundFavorite(sound.id);
    final tileTint = sound.category == AmbientSoundCategory.nature ||
            sound.category == AmbientSoundCategory.sleep
        ? sageAccent
        : serenAccent;

    return InkWell(
      key: Key('seren_mix_toggle_${sound.id}'),
      borderRadius: BorderRadius.circular(16),
      onTap: () => seren.toggleTrackInMix(sound.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        decoration: BoxDecoration(
          color: inMix
              ? AppColors.serenHeroSurface(context)
              : AppColors.serenWarmCard(context),
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppColors.isDark(context)
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: (inMix ? serenAccent : tileTint)
                        .withValues(alpha: inMix ? 0.18 : 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    sound.icon,
                    size: 19,
                    color: inMix ? serenAccent : tileTint,
                  ),
                ),
                const Spacer(),
                if (inMix)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, right: 2),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: serenAccent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Icon(
                        Icons.graphic_eq_rounded,
                        size: 13,
                        color: serenAccent,
                      ),
                    ),
                  ),
                IconButton(
                  key: Key('seren_fav_sound_${sound.id}'),
                  tooltip: l10n.tr('seren_action_favorite'),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  onPressed: () => seren.toggleFavoriteSound(sound.id),
                  icon: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 17,
                    color: isFav
                        ? AppColors.roo
                        : AppColors.serenWarmTextSecondary(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              sound.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.serenWarmTextPrimary(context),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              sound.subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.3,
                color: AppColors.serenWarmTextSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _soundFilterChip(
    BuildContext context, {
    Key? chipKey,
    required bool selected,
    IconData? icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final serenAccent = AppColors.serenAdaptive(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        key: chipKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? serenAccent
                : AppColors.serenWarmCard(context),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 15,
                  color: selected
                      ? Colors.white
                      : AppColors.serenWarmTextSecondary(context),
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? Colors.white
                      : AppColors.serenWarmTextPrimary(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _activeMixTitle(
    SerenRelaxationProvider seren,
    AppLocalizations l10n,
  ) {
    if (seren.activeSoundscapeId != null) {
      final all = [...seren.curatedPresets, ...seren.customSoundscapes];
      final match = all.where((s) => s.id == seren.activeSoundscapeId).toList();
      if (match.isNotEmpty) return match.first.displayName;
    }
    if (seren.activeTracks.isNotEmpty) {
      return seren.activeTracks
          .take(2)
          .map((t) => SerenRelaxationCatalog.soundById(t.soundId).title)
          .join(' + ');
    }
    return l10n.tr('seren_mixer_title');
  }

  Widget _buildMultiTrackMixerHero(
    BuildContext context,
    SerenRelaxationProvider seren,
    AppLocalizations l10n,
  ) {
    final serenAccent = AppColors.serenAdaptive(context);
    final trackCount = seren.activeTracks.length;
    final trackCountLabel = trackCount == 1
        ? l10n.tr('seren_mixer_track_count_one')
        : l10n.tr('seren_mixer_track_count', {'count': trackCount});
    final mixTitle = _activeMixTitle(seren, l10n);

    return Container(
      key: const Key('seren_active_mix_bar'),
      padding: const EdgeInsets.all(14),
      decoration: serenWarmCardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                key: const Key('seren_hero_play_toggle'),
                onPressed: seren.toggleMixerPlayback,
                style: IconButton.styleFrom(
                  backgroundColor: serenAccent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(44, 44),
                ),
                icon: Icon(
                  seren.isMixerPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mixTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                        color: AppColors.serenWarmTextPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      trackCount == 0
                          ? l10n.tr('seren_mixer_empty_hint')
                          : trackCountLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.serenWarmTextSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                key: const Key('seren_mixer_expand_toggle'),
                borderRadius: BorderRadius.circular(999),
                onTap: () => setState(() => _mixerExpanded = !_mixerExpanded),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _mixerExpanded
                        ? serenAccent
                        : AppColors.serenHeroSurface(context),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.tr('seren_mixer_toggle_label'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _mixerExpanded
                              ? Colors.white
                              : serenAccent,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(
                        _mixerExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: _mixerExpanded ? Colors.white : serenAccent,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_mixerExpanded) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.volume_up_rounded,
                  size: 17,
                  color: AppColors.serenWarmTextSecondary(context),
                ),
                const SizedBox(width: 6),
                Text(
                  l10n.tr('seren_master_volume'),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.serenWarmTextSecondary(context),
                  ),
                ),
                Expanded(
                  child: Slider(
                    key: const Key('seren_master_volume_slider'),
                    value: seren.masterVolume,
                    activeColor: serenAccent,
                    onChanged: seren.setMasterVolume,
                  ),
                ),
                Text(
                  '${(seren.masterVolume * 100).round()}%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.serenWarmTextPrimary(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  key: const Key('seren_save_mix_button'),
                  onPressed: seren.activeTracks.isEmpty
                      ? null
                      : () => _showSaveSoundscapeDialog(context),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 40),
                    foregroundColor: serenAccent,
                  ),
                  icon: const Icon(Icons.bookmark_add_outlined, size: 17),
                  label: Text(
                    l10n.tr('seren_action_save_mix'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            Divider(
              height: 1,
              thickness: 0.5,
              color: AppColors.divider(context),
            ),
            const SizedBox(height: 10),
            if (seren.activeTracks.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  l10n.tr('seren_mixer_empty_hint'),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.serenWarmTextSecondary(context),
                  ),
                ),
              )
            else
              ...seren.activeTracks.asMap().entries.map((entry) {
                final idx = entry.key;
                final track = entry.value;
                final sound = SerenRelaxationCatalog.soundById(track.soundId);
                final isExpanded =
                    _expandedSpatialTracks.contains(track.soundId);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(sound.icon, color: serenAccent, size: 19),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            sound.title,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.serenWarmTextPrimary(context),
                            ),
                          ),
                        ),
                        InkWell(
                          key: Key('seren_spatial_eq_toggle_${track.soundId}'),
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            setState(() {
                              if (isExpanded) {
                                _expandedSpatialTracks.remove(track.soundId);
                              } else {
                                _expandedSpatialTracks.add(track.soundId);
                              }
                            });
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 36),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isExpanded
                                  ? serenAccent
                                  : AppColors.recessedSurface(context),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  size: 13,
                                  color: isExpanded
                                      ? Colors.white
                                      : serenAccent,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  l10n.tr('seren_spatial_eq_pill'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: isExpanded
                                        ? Colors.white
                                        : AppColors.serenWarmTextPrimary(
                                            context,
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          key: Key('seren_mute_${track.soundId}'),
                          tooltip: l10n.tr('seren_action_mute_track'),
                          onPressed: () => seren.toggleTrackMute(track.soundId),
                          icon: Icon(
                            track.isMuted
                                ? Icons.volume_off_rounded
                                : Icons.volume_up_rounded,
                            size: 19,
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.tr('seren_action_remove_from_mix'),
                          onPressed: () =>
                              seren.toggleTrackInMix(track.soundId),
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                      ],
                    ),
                    Slider(
                      key: Key('seren_track_volume_${track.soundId}'),
                      activeColor: serenAccent,
                      value: track.isMuted ? 0.0 : track.volume,
                      onChanged: (v) => seren.setTrackVolume(track.soundId, v),
                    ),
                    if (isExpanded) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  l10n.tr('seren_label_distance'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.serenWarmTextSecondary(
                                      context,
                                    ),
                                  ),
                                ),
                                ...SoundDistance.values.map((dist) {
                                  final sel = track.distance == dist;
                                  return ChoiceChip(
                                    key: Key(
                                      'seren_distance_${track.soundId}_${dist.name}',
                                    ),
                                    selected: sel,
                                    selectedColor: serenAccent,
                                    side: BorderSide.none,
                                    showCheckmark: false,
                                    label: Text(
                                      dist.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: sel
                                            ? Colors.white
                                            : AppColors.serenWarmTextPrimary(
                                                context,
                                              ),
                                      ),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    onSelected: (_) => seren.setTrackDistance(
                                      track.soundId,
                                      dist,
                                    ),
                                  );
                                }),
                                const SizedBox(width: 4),
                                Text(
                                  l10n.tr('seren_label_stereo'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.serenWarmTextSecondary(
                                      context,
                                    ),
                                  ),
                                ),
                                ...StereoPosition.values.map((pos) {
                                  final sel = track.stereoPosition == pos;
                                  return ChoiceChip(
                                    key: Key(
                                      'seren_stereo_${track.soundId}_${pos.name}',
                                    ),
                                    selected: sel,
                                    selectedColor: serenAccent,
                                    side: BorderSide.none,
                                    showCheckmark: false,
                                    label: Text(
                                      pos.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: sel
                                            ? Colors.white
                                            : AppColors.serenWarmTextPrimary(
                                                context,
                                              ),
                                      ),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    onSelected: (_) =>
                                        seren.setTrackStereoPosition(
                                      track.soundId,
                                      pos,
                                    ),
                                  );
                                }),
                              ],
                            ),
                            const SizedBox(height: 6),
                            _buildTrackWarmthEqRow(context, seren, track, l10n),
                          ],
                        ),
                      ),
                    ],
                    if (idx < seren.activeTracks.length - 1)
                      Divider(
                        height: 1,
                        thickness: 0.5,
                        color: AppColors.divider(context),
                      ),
                  ],
                );
              }),
          ],
        ],
      ),
    );
  }

  Widget _buildTrackWarmthEqRow(
    BuildContext context,
    SerenRelaxationProvider seren,
    SoundMixerTrackConfig track,
    AppLocalizations l10n,
  ) {
    final serenAccent = AppColors.serenAdaptive(context);
    final badgeColor = track.toneWarmth <= -0.18
        ? AppColors.twillAdaptive(context)
        : (track.toneWarmth >= 0.18
            ? AppColors.scoutAdaptive(context)
            : serenAccent);

    return Row(
      children: [
        Icon(
          track.toneWarmth <= -0.18
              ? Icons.nights_stay_rounded
              : (track.toneWarmth >= 0.18
                  ? Icons.wb_sunny_outlined
                  : Icons.tune_rounded),
          size: 15,
          color: badgeColor,
        ),
        const SizedBox(width: 4),
        Text(
          l10n.tr('seren_label_tone_warmth'),
          style: TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary(context),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              key: Key('seren_track_warmth_${track.soundId}'),
              min: -1.0,
              max: 1.0,
              divisions: 20,
              activeColor: badgeColor,
              value: track.toneWarmth,
              onChanged: (v) =>
                  seren.setTrackToneWarmth(track.soundId, v, commitAudio: false),
              onChangeEnd: (v) =>
                  seren.setTrackToneWarmth(track.soundId, v, commitAudio: true),
            ),
          ),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: track.toneWarmth.abs() >= 0.05
              ? () => seren.setTrackToneWarmth(track.soundId, 0.0)
              : null,
          child: Container(
            key: Key('seren_track_warmth_badge_${track.soundId}'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              track.toneLabel,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: badgeColor,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPresetsAndSavedMixesSection(
    BuildContext context,
    SerenRelaxationProvider seren,
    AppLocalizations l10n,
  ) {
    final serenAccent = AppColors.serenAdaptive(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.tr('seren_section_curated_presets'),
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: AppColors.textPrimary(context),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 118,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: seren.curatedPresets.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final preset = seren.curatedPresets[index];
              final isSelected = seren.activeSoundscapeId == preset.id;
              return SizedBox(
                width: 224,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => seren.loadSoundscape(preset),
                  child: Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.serenHeroSurface(context)
                          : AppColors.serenWarmCard(context),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                preset.recommendedFor.icon,
                                size: 15,
                                color: serenAccent,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                preset.displayName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  height: 1.25,
                                  color: AppColors.serenWarmTextPrimary(context),
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              tooltip: l10n.tr('seren_action_duplicate_mix'),
                              onPressed: () =>
                                  seren.duplicateSoundscape(preset),
                              icon: Icon(
                                Icons.copy_rounded,
                                size: 14,
                                color: AppColors.serenWarmTextSecondary(
                                  context,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          preset.tracks
                              .map(
                                (t) => SerenRelaxationCatalog.soundById(
                                  t.soundId,
                                ).title,
                              )
                              .join(' • '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.serenWarmTextSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (seren.customSoundscapes.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            l10n.tr('seren_section_saved_soundscapes'),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: AppColors.textPrimary(context),
            ),
          ),
          const SizedBox(height: 6),
          ...seren.customSoundscapes.asMap().entries.map((entry) {
            final idx = entry.key;
            final custom = entry.value;
            return Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () => seren.loadSoundscape(custom),
                  leading: Icon(
                    Icons.auto_awesome_rounded,
                    size: 20,
                    color: serenAccent,
                  ),
                  title: Text(
                    custom.displayName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    custom.tracks
                        .map(
                          (t) => SerenRelaxationCatalog.soundById(
                            t.soundId,
                          ).title,
                        )
                        .join(' + '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'rename') {
                        _showRenameSoundscapeDialog(context, custom);
                      } else if (action == 'update') {
                        seren.updateCustomSoundscapeFromCurrentMix(custom.id);
                      } else if (action == 'duplicate') {
                        seren.duplicateSoundscape(custom);
                      } else if (action == 'delete') {
                        seren.deleteCustomSoundscape(custom.id);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'rename',
                        child: Text(l10n.tr('seren_action_rename_mix')),
                      ),
                      PopupMenuItem(
                        value: 'update',
                        child: Text(l10n.tr('seren_action_update_mix')),
                      ),
                      PopupMenuItem(
                        value: 'duplicate',
                        child: Text(l10n.tr('seren_action_duplicate_mix')),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(l10n.tr('seren_action_delete_mix')),
                      ),
                    ],
                  ),
                ),
                if (idx < seren.customSoundscapes.length - 1)
                  Divider(
                    height: 1,
                    thickness: 0.5,
                    color: AppColors.divider(context),
                  ),
              ],
            );
          }),
        ],
      ],
    );
  }

  Future<void> _showSeasonalPacksSheet(BuildContext context) async {
    final l10n = context.l10n;
    final serenAccent = AppColors.serenAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.serenWarmCard(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Consumer<SerenRelaxationProvider>(
          builder: (context, seren, _) {
            final packs = seren.seasonalSoundPacks;
            return SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.78,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.scrimHandle(context),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        l10n.tr('seren_section_seasonal_packs'),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 18,
                          color: AppColors.serenWarmTextPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.tr('seren_seasonal_packs_subtitle'),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.serenWarmTextSecondary(context),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: packs.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final pack = packs[index];
                            final installed =
                                seren.isSoundPackInstalled(pack.id);
                            final downloading =
                                seren.isSoundPackDownloading(pack.id);
                            final progress =
                                seren.soundPackDownloadProgress(pack.id);

                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: installed
                                    ? sageAccent.withValues(alpha: 0.11)
                                    : AppColors.serenWarmCanvas(context),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: serenAccent.withValues(
                                            alpha: 0.14,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Icon(
                                          pack.icon,
                                          size: 19,
                                          color: serenAccent,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              pack.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13.5,
                                                color:
                                                    AppColors.serenWarmTextPrimary(
                                                  context,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${pack.region} · ${pack.season}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color:
                                                    AppColors.serenWarmTextSecondary(
                                                  context,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    pack.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.serenWarmTextSecondary(
                                        context,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  if (downloading) ...[
                                    LinearProgressIndicator(
                                      value: progress > 0 ? progress : null,
                                      minHeight: 4,
                                      color: serenAccent,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      l10n.tr('seren_pack_downloading'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color:
                                            AppColors.serenWarmTextSecondary(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ] else
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            l10n.tr('seren_pack_stems_size', {
                                              'count': pack.sounds.length,
                                              'size_kb': pack.estimatedSizeKb,
                                            }),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color:
                                                  AppColors.serenWarmTextSecondary(
                                                context,
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (installed)
                                          TextButton.icon(
                                            key: Key(
                                              'seren_pack_remove_${pack.id}',
                                            ),
                                            style:
                                                serenSecondaryTextButtonStyle(
                                              context,
                                            ),
                                            onPressed: () =>
                                                seren.removeSoundPack(pack.id),
                                            icon: const Icon(
                                              Icons.delete_outline_rounded,
                                              size: 16,
                                            ),
                                            label: Text(
                                              l10n.tr('seren_pack_remove'),
                                              style: const TextStyle(
                                                fontSize: 12,
                                              ),
                                            ),
                                          )
                                        else
                                          FilledButton.tonalIcon(
                                            key: Key(
                                              'seren_pack_download_${pack.id}',
                                            ),
                                            onPressed: () =>
                                                seren.installSoundPack(pack.id),
                                            style: FilledButton.styleFrom(
                                              backgroundColor: serenAccent
                                                  .withValues(alpha: 0.16),
                                              foregroundColor:
                                                  AppColors.serenWarmTextPrimary(
                                                context,
                                              ),
                                              shape: const StadiumBorder(),
                                            ),
                                            icon: Icon(
                                              Icons.download_rounded,
                                              size: 16,
                                              color: serenAccent,
                                            ),
                                            label: Text(
                                              l10n.tr('seren_pack_download'),
                                              style: const TextStyle(
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ===========================================================================
  // ROOM 2: SCENES (10 VISUAL ENVIRONMENTS + MODE PILLS + FULLSCREEN LAUNCH)
  // ===========================================================================

  Widget _buildScenesRoom(
    BuildContext context,
    SerenRelaxationProvider seren,
    AppLocalizations l10n,
  ) {
    final serenAccent = AppColors.serenAdaptive(context);
    final hasActivePlayback = seren.isMixerPlaying ||
        seren.isTtsPlaying ||
        seren.isTtsPaused;
    final scene = seren.activeVisualScene;
    final scenes = _selectedVisualCategory == null
        ? SerenRelaxationCatalog.visuals
        : SerenRelaxationCatalog.visuals
            .where((v) => v.category == _selectedVisualCategory)
            .toList();

    return ListView(
      key: const Key('seren_scenes_room_list'),
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        _roomBottomPadding(context, hasActivePlayback),
      ),
      children: [
        // Active Visual Preview + 1-Tap Fullscreen Launch
        SerenVisualCanvas(
          scene: scene,
          lowMotion: seren.lowMotionVisuals,
          height: 156,
          borderRadius: BorderRadius.circular(20),
          overlayChild: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.12),
                  Colors.black.withValues(alpha: 0.56),
                ],
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        scene.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        scene.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 4,
                  child: FilledButton.icon(
                    key: const Key('seren_fullscreen_visual_btn'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SerenFullscreenVisualPlayer(),
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.52),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 42),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    icon: const Icon(Icons.fullscreen_rounded, size: 17),
                    label: Text(
                      l10n.tr('seren_scenes_fullscreen_btn'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Audio Only / Visual Only / Audio + Visual Mode Pills
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: RelaxationPlaybackMode.values.map((mode) {
              final selected = seren.playbackMode == mode;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  key: Key('seren_playback_mode_${mode.name}'),
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => seren.setPlaybackMode(mode),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? serenAccent
                          : AppColors.recessedSurface(context),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          mode.icon,
                          size: 15,
                          color: selected
                              ? Colors.white
                              : AppColors.textSecondary(context),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          mode.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppColors.textPrimary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 6),

        // Low-Motion Accessibility Toggle (white-thumb periwinkle switch)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeThumbColor: Colors.white,
          activeTrackColor: serenAccent,
          secondary: Icon(
            Icons.motion_photos_paused_rounded,
            color: serenAccent,
          ),
          title: Text(
            l10n.tr('seren_low_motion_mode'),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            l10n.tr('seren_low_motion_subtitle'),
            style: const TextStyle(fontSize: 12),
          ),
          value: seren.lowMotionVisuals,
          onChanged: seren.setLowMotionVisuals,
        ),

        _hairline(context, vertical: 10),

        // Category Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _soundFilterChip(
                context,
                selected: _selectedVisualCategory == null,
                label: l10n.tr('seren_filter_all'),
                onTap: () => setState(() => _selectedVisualCategory = null),
              ),
              ...VisualEnvironmentCategory.values.map((cat) {
                return _soundFilterChip(
                  context,
                  selected: _selectedVisualCategory == cat,
                  label: cat.label,
                  onTap: () => setState(() => _selectedVisualCategory = cat),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2-Column Responsive Scenes Gallery (1-tap card activation & pairing)
        LayoutBuilder(
          builder: (context, constraints) {
            final colWidth = (constraints.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 12,
              children: scenes.map((item) {
                final isSelected = seren.activeVisualId == item.id;
                return SizedBox(
                  width: colWidth,
                  child: InkWell(
                    key: Key('seren_pair_visual_${item.id}'),
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => seren.selectVisualScene(
                      item.id,
                      pairSuggestedAudio: true,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.serenHeroSurface(context)
                            : AppColors.serenWarmCard(context),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Stack(
                            children: [
                              SerenVisualCanvas(
                                scene: item,
                                lowMotion: seren.lowMotionVisuals,
                                height: 96,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(18),
                                ),
                              ),
                              if (isSelected)
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: serenAccent,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.check_rounded,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.all(11),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: AppColors.serenWarmTextPrimary(
                                      context,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.serenWarmTextSecondary(
                                      context,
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
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  // ===========================================================================
  // ROOM 3: READ (FILTERABLE LIBRARY + CONTINUE READING + MINDFUL PROMPTS)
  // ===========================================================================

  Future<void> _openStoryReader(
    BuildContext context,
    SerenRelaxationProvider seren,
    String readingId, {
    bool startTts = false,
  }) async {
    await seren.openReadingItem(readingId, startTts: startTts);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const SerenStoryReaderScreen(),
      ),
    );
  }

  Widget _buildReadRoom(
    BuildContext context,
    SerenRelaxationProvider seren,
    AppLocalizations l10n,
  ) {
    final hasActivePlayback = seren.isMixerPlaying ||
        seren.isTtsPlaying ||
        seren.isTtsPaused;
    final filteredReadings = _filterReadings(seren);
    final serenAccent = AppColors.serenAdaptive(context);
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    final secondaryInk = AppColors.serenWarmTextSecondary(context);
    final journalProvider = tryWatchProvider<JournalProvider>(context);
    final visiblePrompts = SerenRelaxationCatalog.mindfulPrompts
        .where((p) => !seren.skippedMindfulPromptIds.contains(p.id))
        .toList();
    final serenEntries = journalProvider?.journalEntries
            .where((e) => e.tags.contains('Seren'))
            .take(5)
            .toList() ??
        const [];

    RelaxationReadingItem? inProgressReading = seren.activeReading;
    if (inProgressReading == null && seren.prefs.readingHistoryIds.isNotEmpty) {
      inProgressReading = SerenRelaxationCatalog.readingById(
        seren.prefs.readingHistoryIds.first,
      );
    }

    return ListView(
      key: const Key('seren_read_room_list'),
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        _roomBottomPadding(context, hasActivePlayback),
      ),
      children: [
        if (inProgressReading != null) ...[
          InkWell(
            key: const Key('seren_continue_reading_card'),
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SerenStoryReaderScreen(),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.serenHeroSurface(context),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: serenAccent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: serenAccent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tr('seren_continue_reading'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: serenAccent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          inProgressReading.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: primaryInk,
                          ),
                        ),
                        if (inProgressReading.isMultiChapter)
                          Text(
                            l10n.tr('seren_reading_chapter_badge', {
                              'current': seren.activeReadingChapterIndex + 1,
                              'total': inProgressReading.chapterCount,
                            }),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: secondaryInk,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: serenAccent,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Reading Catalog Filter Chips & Clean Hairline List
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildReadingFilterChip('all', l10n.tr('seren_filter_all')),
              _buildReadingFilterChip(
                'morning',
                l10n.tr('seren_mode_morning_peace'),
              ),
              _buildReadingFilterChip(
                'evening',
                l10n.tr('seren_mode_evening_unwind'),
              ),
              _buildReadingFilterChip(
                'travelogues',
                l10n.tr('seren_filter_travelogues'),
              ),
              _buildReadingFilterChip(
                'seasonal',
                l10n.tr('seren_filter_seasonal'),
              ),
              _buildReadingFilterChip(
                'bookmarked',
                l10n.tr('seren_filter_bookmarked'),
              ),
              _buildReadingFilterChip(
                'favorites',
                l10n.tr('seren_section_favorites'),
              ),
              _buildReadingFilterChip(
                'history',
                l10n.tr('seren_filter_reading_history'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ...List.generate(filteredReadings.length, (idx) {
          final item = filteredReadings[idx];
          final isSelected = seren.activeReading?.id == item.id;
          final isBookmarked = seren.isReadingBookmarked(item.id);
          final isFav = seren.isReadingFavorite(item.id);
          final captionParts = <String>[
            l10n.tr('seren_reading_minutes_read', {
              'minutes': item.estimatedMinutes,
            }),
            if (item.isMultiChapter)
              '${item.chapterCount} ${l10n.tr('seren_reading_chapters_label')}',
            if (item.seasonTag != null) item.seasonTag!.label,
          ];

          return Column(
            children: [
              ListTile(
                key: Key('seren_reading_tile_${item.id}'),
                contentPadding: const EdgeInsets.symmetric(vertical: 6),
                onTap: () => _openStoryReader(context, seren, item.id),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? serenAccent.withValues(alpha: 0.16)
                        : AppColors.serenWarmCard(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    item.category.icon,
                    size: 20,
                    color: isSelected ? serenAccent : secondaryInk,
                  ),
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: isSelected ? serenAccent : primaryInk,
                        ),
                      ),
                    ),
                    if (isBookmarked)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Icon(
                          Icons.bookmark_rounded,
                          size: 15,
                          color: serenAccent,
                        ),
                      ),
                    if (isFav)
                      const Padding(
                        padding: EdgeInsets.only(left: 4),
                        child: Icon(
                          Icons.favorite_rounded,
                          size: 15,
                          color: AppColors.roo,
                        ),
                      ),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: secondaryInk),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      captionParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: item.isMultiChapter ? serenAccent : secondaryInk,
                      ),
                    ),
                  ],
                ),
                trailing: IconButton(
                  tooltip: l10n.tr('seren_tts_read_aloud'),
                  onPressed: () => _openStoryReader(
                    context,
                    seren,
                    item.id,
                    startTts: true,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: serenAccent.withValues(alpha: 0.12),
                    minimumSize: const Size(44, 44),
                  ),
                  icon: Icon(
                    Icons.volume_up_rounded,
                    size: 18,
                    color: serenAccent,
                  ),
                ),
              ),
              if (idx < filteredReadings.length - 1)
                Divider(
                  height: 1,
                  thickness: 0.5,
                  color: AppColors.divider(context),
                ),
            ],
          );
        }),

        _hairline(context),

        // Mindful Prompts -> Echo's Diary
        Row(
          children: [
            Icon(Icons.self_improvement_rounded, size: 18, color: serenAccent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.tr('seren_mindful_prompts_title'),
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: primaryInk,
                ),
              ),
            ),
            if (seren.skippedMindfulPromptIds.isNotEmpty)
              TextButton(
                style: serenSecondaryTextButtonStyle(context),
                onPressed: seren.resetSkippedMindfulPrompts,
                child: Text(l10n.tr('seren_action_restore_prompts')),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          l10n.tr('seren_mindful_zero_pressure_note'),
          style: TextStyle(
            fontSize: 12,
            color: secondaryInk,
          ),
        ),
        const SizedBox(height: 10),
        ...visiblePrompts.asMap().entries.map((entry) {
          final idx = entry.key;
          final prompt = entry.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(prompt.icon, size: 18, color: serenAccent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            prompt.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                              color: primaryInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      prompt.promptText,
                      style: TextStyle(
                        fontSize: 13,
                        color: secondaryInk,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          key: Key('seren_skip_prompt_${prompt.id}'),
                          style: serenSecondaryTextButtonStyle(context),
                          onPressed: () => seren.skipMindfulPrompt(prompt.id),
                          child: Text(l10n.tr('seren_action_skip_prompt')),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonalIcon(
                          key: Key('seren_reflect_prompt_${prompt.id}'),
                          onPressed: () =>
                              _showMindfulReflectionDialog(context, prompt),
                          style: FilledButton.styleFrom(
                            backgroundColor: serenAccent.withValues(alpha: 0.14),
                            foregroundColor: primaryInk,
                            shape: const StadiumBorder(),
                          ),
                          icon: Icon(
                            Icons.edit_note_rounded,
                            size: 17,
                            color: serenAccent,
                          ),
                          label: Text(l10n.tr('seren_action_save_to_echo')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (idx < visiblePrompts.length - 1)
                Divider(
                  height: 1,
                  thickness: 0.5,
                  color: AppColors.divider(context),
                ),
            ],
          );
        }),
        if (serenEntries.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            l10n.tr('seren_section_recent_echo_reflections'),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14.5,
              color: primaryInk,
            ),
          ),
          const SizedBox(height: 6),
          ...serenEntries.map(
            (entry) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.book_outlined, color: serenAccent),
              title: Text(entry.title, style: const TextStyle(fontSize: 13.5)),
              subtitle: Text(
                entry.content,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildReadingFilterChip(String key, String label) {
    final selected = _readingFilter == key;
    final serenAccent = AppColors.serenAdaptive(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        key: Key('seren_reading_filter_$key'),
        selected: selected,
        selectedColor: serenAccent,
        backgroundColor: AppColors.serenWarmCard(context),
        side: BorderSide.none,
        showCheckmark: false,
        label: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: selected
                ? Colors.white
                : AppColors.serenWarmTextPrimary(context),
          ),
        ),
        onSelected: (_) => setState(() => _readingFilter = key),
      ),
    );
  }

  List<RelaxationReadingItem> _filterReadings(SerenRelaxationProvider seren) {
    final all = SerenRelaxationCatalog.readings;
    switch (_readingFilter) {
      case 'morning':
        return all
            .where((r) => r.recommendedFor == RelaxationTimeOfDayMode.morning)
            .toList();
      case 'evening':
        return all
            .where((r) => r.recommendedFor == RelaxationTimeOfDayMode.evening)
            .toList();
      case 'travelogues':
        return all
            .where(
              (r) =>
                  r.category == RelaxationReadingCategory.slowTravelogues ||
                  r.category == RelaxationReadingCategory.fictionalJourneys,
            )
            .toList();
      case 'seasonal':
        return all
            .where(
              (r) =>
                  r.category == RelaxationReadingCategory.seasonalEssays ||
                  r.category == RelaxationReadingCategory.natureFacts ||
                  r.seasonTag != null,
            )
            .toList();
      case 'bookmarked':
        return all
            .where((r) => seren.isReadingBookmarked(r.id))
            .toList();
      case 'favorites':
        return all
            .where((r) => seren.isReadingFavorite(r.id))
            .toList();
      case 'history':
        return seren.prefs.readingHistoryIds
            .map(SerenRelaxationCatalog.readingById)
            .toList();
      default:
        return all;
    }
  }

  // ===========================================================================
  // ROOM 4: GUIDED (8 GUIDED SESSIONS -> UNIFIED FULL-CANVAS BREATHING STUDIO)
  // ===========================================================================

  Widget _buildGuidedRoom(
    BuildContext context,
    SerenRelaxationProvider seren,
    AppLocalizations l10n,
  ) {
    final serenAccent = AppColors.serenAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);
    final hasActivePlayback = seren.isMixerPlaying ||
        seren.isTtsPlaying ||
        seren.isTtsPaused;

    return ListView(
      key: const Key('seren_guided_room_list'),
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        _roomBottomPadding(context, hasActivePlayback),
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.heroWashForAccent(context, AppColors.seren),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Icon(Icons.favorite_outline_rounded, size: 18, color: sageAccent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.tr('seren_prompt_stop_if_uncomfortable'),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          l10n.tr('seren_section_guided_catalog'),
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: AppColors.textPrimary(context),
          ),
        ),
        const SizedBox(height: 8),
        ...List.generate(SerenRelaxationCatalog.guidedSessions.length, (idx) {
          final session = SerenRelaxationCatalog.guidedSessions[idx];
          return Column(
            children: [
              InkWell(
                key: Key('seren_guided_session_${session.id}'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => SerenBreathingScreen.open(
                  context,
                  initialSessionId: session.id,
                  initialDurationMinutes: session.defaultDurationMinutes,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 60),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: serenAccent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            session.icon,
                            color: serenAccent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                session.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14.5,
                                  color: AppColors.textPrimary(context),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                session.subtitle,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.recessedSurface(context),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${session.defaultDurationMinutes} ${l10n.tr('seren_unit_min')}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(context),
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.textSecondary(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (idx < SerenRelaxationCatalog.guidedSessions.length - 1)
                Divider(
                  height: 1,
                  thickness: 0.5,
                  color: AppColors.divider(context),
                ),
            ],
          );
        }),
      ],
    );
  }

  // ===========================================================================
  // DIALOGS & BOTTOM SHEETS
  // ===========================================================================

  Future<void> _showSleepTimerSheet(BuildContext context) async {
    final serenAccent = AppColors.serenAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.serenWarmCard(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Consumer<SerenRelaxationProvider>(
          builder: (context, seren, _) {
            tryWatchProvider<SettingsProvider>(context);
            final l10n = context.l10n;
            return SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.scrimHandle(context),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.tr('seren_timer_title'),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 18,
                        color: AppColors.serenWarmTextPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.tr('seren_timer_subtitle'),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.serenWarmTextSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Container(
                          key: const Key('seren_loop_seamless_badge'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: sageAccent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.all_inclusive_rounded,
                                size: 13,
                                color: sageAccent,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                l10n.tr('seren_loop_seamless_badge'),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: sageAccent,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (seren.isMediaSessionActive)
                          Container(
                            key: const Key('seren_media_session_active_badge'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.serenHeroSurface(context),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.lock_clock_rounded,
                                  size: 13,
                                  color: serenAccent,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  l10n.tr('seren_media_session_active_badge'),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: serenAccent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [15, 30, 45, 60, 90].map((mins) {
                        return ActionChip(
                          key: Key('seren_timer_preset_$mins'),
                          backgroundColor: AppColors.recessedSurface(context),
                          side: BorderSide.none,
                          label: Text('$mins ${l10n.tr('seren_unit_min')}'),
                          onPressed: () {
                            seren.startPlaybackTimer(mins);
                            Navigator.of(ctx).pop();
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: Colors.white,
                      activeTrackColor: serenAccent,
                      title: Text(l10n.tr('seren_timer_auto_fade_out')),
                      subtitle: Text(l10n.tr('seren_timer_auto_fade_subtitle')),
                      value: seren.autoFadeOut,
                      onChanged: seren.setAutoFadeOut,
                    ),
                    SwitchListTile(
                      key: const Key('seren_pause_on_disconnect_switch'),
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: Colors.white,
                      activeTrackColor: serenAccent,
                      title: Text(l10n.tr('seren_pause_on_disconnect_title')),
                      subtitle: Text(
                        l10n.tr('seren_pause_on_disconnect_subtitle'),
                      ),
                      value: seren.pauseOnHeadphoneDisconnect,
                      onChanged: seren.setPauseOnHeadphoneDisconnect,
                    ),
                    SwitchListTile(
                      key: const Key('seren_lock_screen_controls_switch'),
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: Colors.white,
                      activeTrackColor: serenAccent,
                      title: Text(l10n.tr('seren_lock_screen_controls_title')),
                      subtitle: Text(
                        l10n.tr('seren_lock_screen_controls_subtitle'),
                      ),
                      value: seren.lockScreenControlsEnabled,
                      onChanged: seren.setLockScreenControlsEnabled,
                    ),
                    if (seren.isTimerActive)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          key: const Key('seren_cancel_timer_btn'),
                          style: serenSecondaryTextButtonStyle(context),
                          onPressed: () {
                            seren.cancelPlaybackTimer();
                            Navigator.of(ctx).pop();
                          },
                          icon: const Icon(Icons.timer_off_outlined),
                          label: Text(l10n.tr('seren_action_cancel_timer')),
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

  Future<void> _showRemindersSheet(BuildContext context) async {
    final l10n = context.l10n;
    final serenAccent = AppColors.serenAdaptive(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.serenWarmCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Consumer<SerenRelaxationProvider>(
          builder: (context, seren, _) {
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.tr('seren_reminders_title'),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 18,
                        color: AppColors.serenWarmTextPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: Colors.white,
                      activeTrackColor: serenAccent,
                      title: Text(l10n.tr('seren_reminder_morning_label')),
                      subtitle: Text(l10n.tr('seren_reminder_morning_sub')),
                      value: seren.prefs.morningGentleReminderEnabled,
                      onChanged: seren.setMorningGentleReminder,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: Colors.white,
                      activeTrackColor: serenAccent,
                      title: Text(l10n.tr('seren_reminder_evening_label')),
                      subtitle: Text(l10n.tr('seren_reminder_evening_sub')),
                      value: seren.prefs.eveningUnwindReminderEnabled,
                      onChanged: seren.setEveningUnwindReminder,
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

  Future<void> _showSaveSoundscapeDialog(BuildContext context) async {
    final l10n = context.l10n;
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.serenWarmCard(ctx),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(l10n.tr('seren_dialog_save_mix_title')),
          content: TextField(
            key: const Key('seren_save_mix_name_input'),
            controller: controller,
            decoration: serenWarmInputDecoration(
              ctx,
              hintText: l10n.tr('seren_dialog_save_mix_hint'),
            ),
          ),
          actions: [
            TextButton(
              style: serenSecondaryTextButtonStyle(ctx),
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.tr('common_cancel')),
            ),
            FilledButton(
              key: const Key('seren_confirm_save_mix_btn'),
              style: serenPrimaryPillButtonStyle(ctx),
              onPressed: () {
                context
                    .read<SerenRelaxationProvider>()
                    .saveCurrentMixAsSoundscape(controller.text);
                Navigator.of(ctx).pop();
              },
              child: Text(l10n.tr('common_save')),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showRenameSoundscapeDialog(
    BuildContext context,
    SavedSoundscape soundscape,
  ) async {
    final l10n = context.l10n;
    final controller = TextEditingController(text: soundscape.displayName);
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.serenWarmCard(ctx),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(l10n.tr('seren_action_rename_mix')),
          content: TextField(
            controller: controller,
            decoration: serenWarmInputDecoration(
              ctx,
              hintText: l10n.tr('seren_dialog_save_mix_hint'),
            ),
          ),
          actions: [
            TextButton(
              style: serenSecondaryTextButtonStyle(ctx),
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.tr('common_cancel')),
            ),
            FilledButton(
              style: serenPrimaryPillButtonStyle(ctx),
              onPressed: () {
                context
                    .read<SerenRelaxationProvider>()
                    .renameCustomSoundscape(soundscape.id, controller.text);
                Navigator.of(ctx).pop();
              },
              child: Text(l10n.tr('common_save')),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showMindfulReflectionDialog(
    BuildContext context,
    MindfulActivityPrompt prompt,
  ) async {
    final l10n = context.l10n;
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.serenWarmCard(ctx),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(prompt.title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                prompt.promptText,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.serenWarmTextSecondary(ctx),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('seren_mindful_reflection_input'),
                controller: controller,
                maxLines: 3,
                decoration: serenWarmInputDecoration(
                  ctx,
                  hintText: l10n.tr('seren_mindful_input_hint'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              style: serenSecondaryTextButtonStyle(ctx),
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.tr('common_cancel')),
            ),
            FilledButton(
              key: const Key('seren_confirm_save_reflection_btn'),
              style: serenPrimaryPillButtonStyle(ctx),
              onPressed: () {
                final text = controller.text.trim();
                if (text.isNotEmpty) {
                  final journalProvider =
                      tryReadProvider<JournalProvider>(context);
                  if (journalProvider != null) {
                    context
                        .read<SerenRelaxationProvider>()
                        .saveMindfulReflectionToJournal(
                          prompt: prompt,
                          responseText: text,
                          journalProvider: journalProvider,
                        );
                  }
                }
                Navigator.of(ctx).pop();
              },
              child: Text(l10n.tr('common_save')),
            ),
          ],
        );
      },
    );
  }
}
