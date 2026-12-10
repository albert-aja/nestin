import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/device_capability.dart';
import '../../../data/models/mental_wellness_models.dart';
import '../../../data/models/seren_relaxation_models.dart';
import '../../../data/services/storage_service.dart';
import '../../../providers/break_the_cycle_provider.dart';
import '../../../providers/bucket_list_provider.dart';
import '../../../providers/device_control_provider.dart';
import '../../../providers/health_wellness_provider.dart';
import '../../../providers/journal_provider.dart';
import '../../../providers/money_provider.dart';
import '../../../providers/routine_provider.dart';
import '../../../providers/seren_relaxation_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/task_provider.dart';
import '../../widgets/security_pin_gate_sheet.dart';
import 'seren_health_screen.dart';
import '../../widgets/seren/mindful_app_pause_dialog.dart';
import '../discipline/wellbeing_app_picker_sheet.dart';
import '../echo/gratitude_jar_screen.dart';
import '../explore/bucket_list_screen.dart';
import '../organize/money/money_hub_screen.dart';
import '../scout/phone_modes_screen.dart';
import '../time/routines_screen.dart';
import '../time/tasks_screen.dart';
import 'mental_wellness_level2_sheets.dart';
import 'mental_wellness_level3_4_sheets.dart';
import 'mental_wellness_sheets.dart';
import 'mental_wellness_support_sheets.dart';
import 'seren_relaxation_screen.dart';

/// Dedicated **Comfort & Habits** open-canvas screen (`EFA-07`, `BTC-01..11`,
/// `SU-02..09`, `GS-01..07`, `HL-03..07`).
///
/// Separates deeper comfort kits, trusted contacts, habit tools, and guides
/// cleanly from the immediate starry-sky `MentalWellnessScreen` sanctuary while
/// preserving every Level 1–4 feature and Diary PIN boundary.
class ComfortAndHabitsScreen extends StatefulWidget {
  /// `0 = Comfort & People`, `1 = Habits & Guides`.
  final int initialTabIndex;

  const ComfortAndHabitsScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<ComfortAndHabitsScreen> createState() => _ComfortAndHabitsScreenState();
}

class _ComfortAndHabitsScreenState extends State<ComfortAndHabitsScreen> {
  late int _selectedTab;
  final ScrollController _scrollController = ScrollController();
  BreakTheCycleProvider? _ownedBtcProvider;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTabIndex == 1 ? 1 : 0;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _ownedBtcProvider?.dispose();
    super.dispose();
  }

  T? _tryRead<T>(BuildContext context, {bool listen = false}) {
    try {
      return Provider.of<T>(context, listen: listen);
    } catch (_) {
      return null;
    }
  }

  BreakTheCycleProvider? _resolveBtc(BuildContext context) {
    final fromTree = _tryRead<BreakTheCycleProvider>(context, listen: true);
    if (fromTree != null) return fromTree;
    if (_ownedBtcProvider != null) return _ownedBtcProvider;

    final storage = _tryRead<StorageService>(context, listen: false);
    if (storage != null) {
      _ownedBtcProvider = BreakTheCycleProvider(storage);
      return _ownedBtcProvider;
    }
    return null;
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        backgroundColor: AppColors.adaptive(
          context,
          dark: AppColors.darkCardElevated,
          light: AppColors.lightTextPrimary,
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<bool> _ensureUnlockedIfPrivate(SettingsProvider? settings) async {
    if (settings != null &&
        settings.isDiaryLockEnabled &&
        !settings.isDiaryUnlocked) {
      final ok = await SecurityPinGateSheet.verifyOrPrompt(context);
      return ok && mounted;
    }
    return true;
  }

  Widget _hairline(BuildContext context, {double vertical = 18}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: vertical),
      child: Divider(
        height: 1,
        thickness: 0.5,
        color: AppColors.divider(context),
      ),
    );
  }

  Widget _rowDivider(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 0.5,
      color: AppColors.divider(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final btc = _resolveBtc(context);
    if (btc == null) {
      return Scaffold(
        backgroundColor: AppColors.openCanvas(context),
        appBar: AppBar(title: Text(context.l10n.tr('mw_comfort_habits_title'))),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return ChangeNotifierProvider<BreakTheCycleProvider>.value(
      value: btc,
      child: Consumer<BreakTheCycleProvider>(
        builder: (context, provider, _) => _buildScaffold(context, provider),
      ),
    );
  }

  Widget _buildScaffold(BuildContext context, BreakTheCycleProvider btc) {
    final l10n = context.l10n;
    final settings = _tryRead<SettingsProvider>(context, listen: true);
    final isLockedPrivate = settings != null &&
        settings.isDiaryLockEnabled &&
        !settings.isDiaryUnlocked;
    final serenAccent = AppColors.serenAdaptive(context);
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Scaffold(
      key: const Key('comfort_and_habits_screen'),
      backgroundColor: AppColors.openCanvas(context),
      appBar: AppBar(
        backgroundColor: AppColors.openCanvas(context),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 4,
        title: Text(
          l10n.tr('mw_comfort_habits_title'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary(context),
          ),
        ),
        actions: [
          IconButton(
            key: const Key('mw_l3_open_privacy_controls_btn'),
            tooltip: l10n.tr('mw_l3_privacy_btn'),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () async {
              final ok = await _ensureUnlockedIfPrivate(settings);
              if (!ok || !context.mounted) return;
              await SensitiveDataPrivacySheet.show(context, btc: btc);
            },
            icon: Icon(
              Icons.enhanced_encryption_outlined,
              color: isLockedPrivate
                  ? serenAccent
                  : AppColors.textPrimary(context),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: _buildTwoSegmentSwitcher(context, l10n, serenAccent),
          ),
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                108 + MediaQuery.paddingOf(context).bottom,
              ),
              child: AnimatedSwitcher(
                duration: disableAnim
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeOutCubic,
                child: KeyedSubtree(
                  key: ValueKey<int>(_selectedTab),
                  child: _selectedTab == 0
                      ? _buildComfortAndPeopleTab(
                          context,
                          btc,
                          isLockedPrivate: isLockedPrivate,
                        )
                      : _buildHabitsAndGuidesTab(
                          context,
                          btc,
                          isLockedPrivate: isLockedPrivate,
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTwoSegmentSwitcher(
    BuildContext context,
    AppLocalizations l10n,
    Color serenAccent,
  ) {
    final segments = [
      (
        index: 0,
        keyName: 'ch_tab_comfort_people',
        labelKey: 'mw_tab_comfort_people',
      ),
      (
        index: 1,
        keyName: 'ch_tab_habits_guides',
        labelKey: 'mw_tab_habits_guides',
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.recessedSurface(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: segments.map((seg) {
          final selected = _selectedTab == seg.index;
          return Expanded(
            child: InkWell(
              key: Key(seg.keyName),
              borderRadius: BorderRadius.circular(999),
              onTap: () {
                if (_selectedTab == seg.index) return;
                setState(() => _selectedTab = seg.index);
                if (_scrollController.hasClients) {
                  _scrollController.jumpTo(0);
                }
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                alignment: Alignment.center,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? serenAccent : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l10n.tr(seg.labelKey),
                    maxLines: 1,
                    softWrap: false,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected
                          ? Colors.white
                          : AppColors.textSecondary(context),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ===========================================================================
  // TAB 1: Comfort & People
  // ===========================================================================

  Widget _buildComfortAndPeopleTab(
    BuildContext context,
    BreakTheCycleProvider btc, {
    required bool isLockedPrivate,
  }) {
    final l10n = context.l10n;
    final seren = _tryRead<SerenRelaxationProvider>(context);
    final journal = _tryRead<JournalProvider>(context);
    final settings = _tryRead<SettingsProvider>(context);
    final serenAccent = AppColors.serenAdaptive(context);

    return Column(
      key: const Key('ch_view_comfort_people'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. My Comfort Kit (`EFA-07`)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr('mw_comfort_kit_title'),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  Text(
                    l10n.tr('mw_comfort_kit_subtitle'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              key: const Key('mw_comfort_kit_add_item_btn'),
              onPressed: () => showComfortKitAddSheet(
                context,
                btc,
                journal: journal,
              ),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: serenAccent,
              ),
              child: Text(
                l10n.tr('ch_add_pill'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...btc.pinnedComfortKitItems.asMap().entries.map((entry) {
          final idx = entry.key;
          final item = entry.value;
          final titleText =
              item.isCustomNote ? item.title : l10n.tr(item.title);
          final subText =
              item.isCustomNote ? item.subtitle : l10n.tr(item.subtitle);
          return Column(
            children: [
              InkWell(
                onTap: () => handleComfortKitItemTap(
                  context,
                  btc: btc,
                  item: item,
                  titleText: titleText,
                  seren: seren,
                  onToast: _showSnack,
                ),
                borderRadius: BorderRadius.circular(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Icon(
                          comfortKitIconForKind(item.kind),
                          color: serenAccent,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                titleText,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary(context),
                                ),
                              ),
                              if (subText.isNotEmpty)
                                Text(
                                  subText,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (idx > 0)
                          IconButton(
                            key: Key('mw_kit_pin_top_${item.id}'),
                            tooltip: l10n.tr('mw_l2_pin_top_tooltip'),
                            icon: const Icon(Icons.push_pin_outlined, size: 18),
                            onPressed: () =>
                                btc.promoteComfortKitItemToTop(item.id),
                          ),
                        if (item.isCustomNote || item.id.startsWith('kit_'))
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () => btc.deleteComfortKitItem(item.id),
                          )
                        else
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
              if (idx < btc.pinnedComfortKitItems.length - 1)
                _rowDivider(context),
            ],
          );
        }),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _pillButton(
              context,
              buttonKey: const Key('mw_add_encouragement_note_btn'),
              icon: Icons.favorite_border_rounded,
              label: l10n.tr('ch_future_note_pill'),
              onTap: () => showAddEncouragementNoteDialog(context, btc),
            ),
            _pillButton(
              context,
              buttonKey: const Key('mw_draw_gratitude_pebble_btn'),
              icon: Icons.auto_awesome_rounded,
              label: l10n.tr('mw_draw_gratitude_pebble_btn'),
              onTap: () => GratitudeJarScreen.push(context, autoShake: true),
            ),
          ],
        ),

        _hairline(context),

        // 2. Write & Let It Out (`SU-02`, `SU-04`, `SU-05`) — single horizontal row of 3 clean pills
        Text(
          l10n.tr('mw_ephemeral_section_title'),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary(context),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          l10n.tr('mw_ephemeral_section_subtitle'),
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary(context),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _compactRowPill(
                context,
                buttonKey: const Key('mw_open_let_it_out_btn'),
                icon: Icons.edit_note_rounded,
                label: l10n.tr('ch_write_free_pill'),
                onTap: () => EphemeralWritingSheet.show(
                  context,
                  btc: btc,
                  initialMode: EphemeralWritingMode.letItOut,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _compactRowPill(
                context,
                buttonKey: const Key('mw_open_unsent_letter_btn'),
                icon: Icons.mail_outline_rounded,
                label: l10n.tr('ch_write_letter_pill'),
                onTap: () => EphemeralWritingSheet.show(
                  context,
                  btc: btc,
                  initialMode: EphemeralWritingMode.unsentLetter,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _compactRowPill(
                context,
                buttonKey: const Key('mw_open_voice_journal_btn'),
                icon: Icons.mic_none_rounded,
                label: l10n.tr('ch_write_voice_pill'),
                onTap: () => VoiceJournalSessionSheet.show(
                  context,
                  btc: btc,
                  journal: journal,
                ),
              ),
            ),
          ],
        ),

        _hairline(context),

        // 3. Trusted People & Support (`GS-01..07`) — clean hairline rows
        Text(
          l10n.tr('gs_section_title'),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary(context),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          l10n.tr('gs_section_subtitle'),
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary(context),
          ),
        ),
        const SizedBox(height: 8),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('ch_row_trusted_contacts'),
          icon: Icons.people_outline_rounded,
          title: l10n.tr('ch_row_trusted_contacts'),
          subtitle: l10n.tr('ch_row_trusted_contacts_count', {
            'count': btc.trustedContacts.length,
          }),
          onTap: () => _showTrustedContactsSheet(context, btc),
        ),
        _rowDivider(context),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('ch_row_message_templates'),
          icon: Icons.chat_bubble_outline_rounded,
          title: l10n.tr('ch_row_message_templates'),
          subtitle: l10n.tr('ch_row_message_templates_count', {
            'count': btc.messageTemplates.length,
          }),
          onTap: () => _showMessageTemplatesSheet(context, btc),
        ),
        _rowDivider(context),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('mw_gs_support_plan_btn'),
          icon: Icons.shield_outlined,
          title: l10n.tr('ch_row_support_plan_pin'),
          subtitle: isLockedPrivate ? l10n.tr('ch_private_locked_hint') : null,
          isLocked: isLockedPrivate,
          onTap: () async {
            final ok = await _ensureUnlockedIfPrivate(settings);
            if (!ok || !context.mounted) return;
            await showPersonalSupportPlanDialog(context, btc);
          },
        ),
        _rowDivider(context),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('mw_gs_prof_guidance_btn'),
          icon: Icons.info_outline_rounded,
          title: l10n.tr('ch_row_prof_guidance'),
          onTap: () => showProfessionalHelpGuidanceSheet(context),
        ),
        _rowDivider(context),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('mw_l4_gs_crisis_btn'),
          icon: Icons.health_and_safety_outlined,
          iconColor: AppColors.roo,
          title: l10n.tr('ch_row_crisis_directory'),
          onTap: () => CrisisSupportBridgeSheet.show(context, btc: btc),
        ),
      ],
    );
  }

  // ===========================================================================
  // TAB 2: Habits & Guides
  // ===========================================================================

  Widget _buildHabitsAndGuidesTab(
    BuildContext context,
    BreakTheCycleProvider btc, {
    required bool isLockedPrivate,
  }) {
    final l10n = context.l10n;
    final seren = _tryRead<SerenRelaxationProvider>(context);
    final journal = _tryRead<JournalProvider>(context);
    final settings = _tryRead<SettingsProvider>(context);
    final health = _tryRead<HealthWellnessProvider>(context);
    final routines = _tryRead<RoutineProvider>(context);
    final money = _tryRead<MoneyProvider>(context);
    final bucket = _tryRead<BucketListProvider>(context);
    final tasks = _tryRead<TaskProvider>(context);
    final devices = _tryRead<DeviceControlProvider>(context, listen: true);
    final cfg = btc.mindfulAppPauseConfig;
    final snoozedNow = cfg.isSnoozedAt(DateTime.now());
    final serenAccent = AppColors.serenAdaptive(context);

    final activeIntentionsCount =
        btc.wellbeingGoals.where((g) => g.isActive).length;

    return Column(
      key: const Key('ch_view_habits_guides'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Break the Cycle (`BTC-01..11`)
        Text(
          l10n.tr('btc_section_title'),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary(context),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          l10n.tr('btc_section_subtitle'),
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary(context),
          ),
        ),
        const SizedBox(height: 12),

        // Quiet anti-guilt banner
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.recessedSurface(context),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            l10n.tr('btc_anti_guilt_banner'),
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary(context),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Compact Active Urge Support Launch Card
        InkWell(
          key: const Key('ch_active_urge_support_card'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => UrgeSurfingSheet.show(context, btc: btc),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.heroWashForAccent(context, AppColors.seren),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(Icons.waves_rounded, color: serenAccent, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.tr('mw_immediate_urge_support_btn'),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.tr('ch_active_urge_card_sub'),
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
        const SizedBox(height: 18),

        // Inline Mindful App Pause (`BTC-02`)
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr('btc_mindful_pause_title'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  Text(
                    l10n.tr('btc_mindful_pause_subtitle'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              key: const Key('mw_btc_mindful_pause_switch'),
              value: cfg.isEnabled,
              activeThumbColor: Colors.white,
              activeTrackColor: serenAccent,
              onChanged: (v) async {
                await btc.updateMindfulAppPauseConfig(
                  cfg.copyWith(isEnabled: v),
                );
                if (v && devices != null) {
                  await devices.refreshCapabilities();
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 6),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('mw_btc_select_apps_btn'),
          icon: Icons.apps_rounded,
          title: l10n.tr('ch_choose_apps_row'),
          subtitle: cfg.monitoredPackages.isEmpty
              ? l10n.tr('btc_mindful_pause_select_apps')
              : l10n.tr('ch_choose_apps_count', {
                  'count': cfg.monitoredPackages.length,
                }),
          onTap: () => _pickAppsForMindfulPause(btc),
        ),
        if (cfg.monitoredPackages.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: cfg.monitoredPackages.map((pkg) {
              final label = cfg.monitoredAppNames[pkg] ??
                  devices?.displayNameForPackage(pkg) ??
                  pkg;
              return Chip(
                backgroundColor: AppColors.recessedSurface(context),
                side: BorderSide.none,
                visualDensity: VisualDensity.compact,
                avatar: Icon(
                  Icons.pause_circle_outline_rounded,
                  size: 15,
                  color: serenAccent,
                ),
                label: Text(label, style: const TextStyle(fontSize: 11.5)),
                onDeleted: () {
                  final nextPkgs =
                      cfg.monitoredPackages.where((p) => p != pkg).toList();
                  final nextNames =
                      Map<String, String>.from(cfg.monitoredAppNames)
                        ..remove(pkg);
                  btc.updateMindfulAppPauseConfig(
                    cfg.copyWith(
                      monitoredPackages: nextPkgs,
                      monitoredAppNames: nextNames,
                    ),
                  );
                },
              );
            }).toList(),
          ),
        ] else if (cfg.isEnabled) ...[
          const SizedBox(height: 6),
          Text(
            l10n.tr('btc_mindful_pause_no_apps_warning'),
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.warning,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (!cfg.strictBlockMode)
              _pillButton(
                context,
                buttonKey: const Key('mw_btc_snooze_1h_btn'),
                icon: Icons.snooze_rounded,
                label: snoozedNow
                    ? l10n.tr('btc_mindful_pause_clear_snooze')
                    : l10n.tr('btc_mindful_pause_snooze_1h'),
                onTap: () async {
                  if (snoozedNow) {
                    await btc.clearMindfulAppPauseSnooze();
                  } else {
                    await btc.snoozeMindfulAppPause(const Duration(hours: 1));
                  }
                },
              ),
            _pillButton(
              context,
              buttonKey: const Key('mw_btc_preview_mindful_pause_btn'),
              icon: Icons.door_front_door_outlined,
              tintFill: serenAccent.withValues(alpha: 0.12),
              label: l10n.tr('btc_mindful_pause_preview_btn'),
              onTap: () {
                final pkg = cfg.monitoredPackages.isNotEmpty
                    ? cfg.monitoredPackages.first
                    : 'com.android.chrome';
                MindfulAppPauseDialog.show(
                  context,
                  packageName: pkg,
                  onStepBackToUrgeSupport: () =>
                      UrgeSurfingSheet.show(context, btc: btc),
                );
              },
            ),
          ],
        ),
        if (cfg.isEnabled) ...[
          const SizedBox(height: 8),
          SwitchListTile(
            key: const Key('mw_btc_strict_block_switch'),
            dense: true,
            contentPadding: EdgeInsets.zero,
            activeThumbColor: Colors.white,
            activeTrackColor: serenAccent,
            value: cfg.strictBlockMode,
            title: Text(
              l10n.tr('btc_mindful_pause_strict_toggle'),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              l10n.tr('btc_mindful_pause_strict_sub'),
              style: const TextStyle(fontSize: 11.5),
            ),
            onChanged: (v) => btc.updateMindfulAppPauseConfig(
              cfg.copyWith(strictBlockMode: v),
            ),
          ),
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            activeThumbColor: Colors.white,
            activeTrackColor: serenAccent,
            value: cfg.vulnerableHoursOnly,
            title: Text(
              l10n.tr('btc_mindful_pause_vulnerable_toggle'),
              style: const TextStyle(fontSize: 13),
            ),
            subtitle: Text(
              l10n.tr('btc_mindful_pause_vulnerable_window', {
                'start': cfg.vulnerableStartHour.toString().padLeft(2, '0'),
                'end': cfg.vulnerableEndHour.toString().padLeft(2, '0'),
              }),
              style: const TextStyle(fontSize: 11.5),
            ),
            onChanged: (v) => btc.updateMindfulAppPauseConfig(
              cfg.copyWith(vulnerableHoursOnly: v),
            ),
          ),
          if (devices != null && devices.registry.platform == 'android') ...[
            const SizedBox(height: 8),
            _buildMindfulPauseAndroidPermissionBanner(context, devices),
          ],
        ],

        _hairline(context),

        // 4 Clean Hairline-Separated Break-the-Cycle Drill-Down Rows
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('ch_row_btc_commitments'),
          icon: Icons.favorite_border_rounded,
          title: l10n.tr('ch_row_btc_commitments'),
          subtitle: isLockedPrivate
              ? l10n.tr('ch_private_locked_hint')
              : null,
          isLocked: isLockedPrivate,
          onTap: () async {
            final ok = await _ensureUnlockedIfPrivate(settings);
            if (!ok || !context.mounted) return;
            await _showCommitmentsSheet(context, btc);
          },
        ),
        _rowDivider(context),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('ch_row_btc_triggers'),
          icon: Icons.track_changes_outlined,
          title: l10n.tr('ch_row_btc_triggers'),
          subtitle: isLockedPrivate
              ? l10n.tr('ch_private_locked_hint')
              : null,
          isLocked: isLockedPrivate,
          onTap: () async {
            final ok = await _ensureUnlockedIfPrivate(settings);
            if (!ok || !context.mounted) return;
            await _showTriggersSheet(context, btc, journal);
          },
        ),
        _rowDivider(context),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('ch_row_btc_alternatives_boundaries'),
          icon: Icons.tune_rounded,
          title: l10n.tr('ch_row_btc_alternatives_boundaries'),
          onTap: () => _showAlternativesAndBoundariesSheet(
            context,
            btc,
            health: health,
            bucket: bucket,
            tasks: tasks,
          ),
        ),
        _rowDivider(context),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('ch_row_btc_setback_plan'),
          icon: Icons.refresh_rounded,
          title: l10n.tr('ch_row_btc_setback_plan'),
          subtitle: isLockedPrivate
              ? l10n.tr('ch_private_locked_hint')
              : null,
          isLocked: isLockedPrivate,
          onTap: () async {
            final ok = await _ensureUnlockedIfPrivate(settings);
            if (!ok || !context.mounted) return;
            await _showSetbackAndPlanSheet(context, btc, journal);
          },
        ),

        _hairline(context),

        // 2. Guides & Insights (`SU-08`, `SU-09`) — 7 guides collapsed to ONE clean row
        Text(
          l10n.tr('mw_l3_edu_section_title'),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary(context),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          l10n.tr('mw_l3_edu_section_sub'),
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary(context),
          ),
        ),
        const SizedBox(height: 8),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('mw_l3_open_edu_library_btn'),
          icon: Icons.menu_book_rounded,
          title: l10n.tr('ch_edu_library_row', {
            'count': EducationalGuideSpec.catalog.length,
          }),
          onTap: () => EducationalLibrarySheet.show(
            context,
            btc: btc,
            journal: journal,
          ),
        ),
        _rowDivider(context),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('mw_l3_open_insights_btn'),
          icon: Icons.lightbulb_outline_rounded,
          title: l10n.tr('ch_insights_history_row'),
          onTap: () => PersonalInsightsAndHistorySheet.show(
            context,
            btc: btc,
            journal: journal,
            settings: settings,
          ),
        ),

        _hairline(context),

        // 3. Healthy Living (`HL-03`, `HL-07`) + Cross-Bird Bridges
        Text(
          l10n.tr('ch_healthy_living_title'),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary(context),
          ),
        ),
        const SizedBox(height: 8),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('ch_row_roo_rituals'),
          icon: Icons.wb_twilight_rounded,
          title: l10n.tr('ch_row_roo_rituals'),
          subtitle: l10n.tr('ch_row_roo_rituals_sub'),
          onTap: () => _showRooCalmRitualsSheet(
            context,
            btc,
            seren: seren,
            routines: routines,
          ),
        ),
        _rowDivider(context),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('ch_row_wellbeing_intentions'),
          icon: Icons.checklist_rounded,
          title: l10n.tr('ch_row_wellbeing_intentions'),
          subtitle: l10n.tr('ch_row_wellbeing_intentions_sub', {
            'active': activeIntentionsCount,
          }),
          onTap: () => _showWellbeingIntentionsSheet(context, btc),
        ),
        _rowDivider(context),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('mw_hl_open_sleep_hydration_btn'),
          icon: Icons.bedtime_outlined,
          title: l10n.tr('ch_row_sleep_vitals'),
          onTap: () {
            if (health != null) {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SerenHealthScreen(initialTabIndex: 1),
                ),
              );
            } else {
              _showSnack(
                l10n.tr('mw_hl_provider_missing_toast', {
                  'tool': l10n.tr('ch_row_sleep_vitals'),
                }),
              );
            }
          },
        ),
        _rowDivider(context),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('mw_hl_open_twill_budget_btn'),
          icon: Icons.savings_outlined,
          title: l10n.tr('ch_row_twill_spending'),
          onTap: () {
            if (money != null) {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const MoneyHubScreen(standalone: true),
                ),
              );
            } else {
              _showSnack(
                l10n.tr('mw_hl_provider_missing_toast', {
                  'tool': l10n.tr('ch_row_twill_spending'),
                }),
              );
            }
          },
        ),
        _rowDivider(context),
        _hairlineDrillDownRow(
          context,
          rowKey: const Key('mw_hl_open_scout_modes_btn'),
          icon: Icons.phone_android_rounded,
          title: l10n.tr('ch_row_scout_modes'),
          onTap: () {
            if (devices != null) {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PhoneModesScreen(),
                ),
              );
            } else {
              _showSnack(
                l10n.tr('mw_hl_provider_missing_toast', {
                  'tool': l10n.tr('ch_row_scout_modes'),
                }),
              );
            }
          },
        ),
      ],
    );
  }

  // ===========================================================================
  // Drill-down Sheets (Tab 1 & Tab 2)
  // ===========================================================================

  Future<void> _showTrustedContactsSheet(
    BuildContext context,
    BreakTheCycleProvider btc,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => AnimatedBuilder(
        animation: btc,
        builder: (ctx, _) {
          final l10n = ctx.l10n;
          final serenAccent = AppColors.serenAdaptive(ctx);
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.82,
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).padding.bottom + 20,
            ),
            decoration: BoxDecoration(
              color: AppColors.sheetSurface(ctx),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.people_outline_rounded,
                        color: serenAccent, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('ch_row_trusted_contacts'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(ctx),
                        ),
                      ),
                    ),
                    TextButton(
                      key: const Key('mw_gs_add_contact_btn'),
                      onPressed: () => showTrustedContactEditorDialog(ctx, btc),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        foregroundColor: serenAccent,
                      ),
                      child: Text(
                        l10n.tr('gs_add_contact_btn'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (btc.trustedContacts.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      l10n.tr('gs_contacts_empty'),
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary(ctx),
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: btc.trustedContacts.length,
                      separatorBuilder: (_, _) => _rowDivider(ctx),
                      itemBuilder: (_, idx) {
                        final contact = btc.trustedContacts[idx];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor:
                                    serenAccent.withValues(alpha: 0.14),
                                radius: 17,
                                child: Icon(
                                  Icons.person_outline_rounded,
                                  size: 17,
                                  color: serenAccent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      contact.relationshipLabel.isNotEmpty
                                          ? '${contact.name} (${contact.relationshipLabel})'
                                          : contact.name,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary(ctx),
                                      ),
                                    ),
                                    Text(
                                      '${l10n.tr(contact.preferredChannel.translationKey)} • ${contact.phoneOrHandle}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary(ctx),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                key: Key('mw_gs_reach_out_${contact.id}'),
                                onPressed: () => QuickReachOutSheet.show(
                                  ctx,
                                  btc: btc,
                                  contact: contact,
                                ),
                                style: TextButton.styleFrom(
                                  backgroundColor:
                                      serenAccent.withValues(alpha: 0.14),
                                  foregroundColor: AppColors.textPrimary(ctx),
                                  minimumSize: const Size(48, 40),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                                child: Text(
                                  l10n.tr('gs_reach_out_btn'),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 18),
                                onPressed: () =>
                                    btc.deleteTrustedContact(contact.id),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showMessageTemplatesSheet(
    BuildContext context,
    BreakTheCycleProvider btc,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => AnimatedBuilder(
        animation: btc,
        builder: (ctx, _) {
          final l10n = ctx.l10n;
          final serenAccent = AppColors.serenAdaptive(ctx);
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.82,
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).padding.bottom + 20,
            ),
            decoration: BoxDecoration(
              color: AppColors.sheetSurface(ctx),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.chat_bubble_outline_rounded,
                        color: serenAccent, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('ch_row_message_templates'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(ctx),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: btc.messageTemplates.length,
                    separatorBuilder: (_, _) => _rowDivider(ctx),
                    itemBuilder: (_, idx) {
                      final tpl = btc.messageTemplates[idx];
                      final title =
                          tpl.isCustom ? tpl.title : l10n.tr(tpl.title);
                      final body = tpl.isCustom
                          ? tpl.messageBody
                          : l10n.tr(tpl.messageBody);
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary(ctx),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    body,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary(ctx),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (tpl.isCustom)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 18),
                                onPressed: () =>
                                    btc.deleteMessageTemplate(tpl.id),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('mw_gs_add_template_btn'),
                  onPressed: () => showMessageTemplateEditorDialog(ctx, btc),
                  style: FilledButton.styleFrom(
                    backgroundColor: serenAccent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(l10n.tr('gs_add_template_btn')),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showCommitmentsSheet(
    BuildContext context,
    BreakTheCycleProvider btc,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => AnimatedBuilder(
        animation: btc,
        builder: (ctx, _) {
          final l10n = ctx.l10n;
          final serenAccent = AppColors.serenAdaptive(ctx);
          final progress = btc.qualitativeProgress;
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.84,
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).padding.bottom + 20,
            ),
            decoration: BoxDecoration(
              color: AppColors.sheetSurface(ctx),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.favorite_border_rounded,
                        color: serenAccent, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('btc_commitments_title'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(ctx),
                        ),
                      ),
                    ),
                    TextButton(
                      key: const Key('mw_btc_add_commitment_btn'),
                      onPressed: () => showCommitmentEditorDialog(ctx, btc),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        foregroundColor: serenAccent,
                      ),
                      child: Text(
                        l10n.tr('btc_add_commitment_btn'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (btc.commitments.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              l10n.tr('btc_commitments_empty'),
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary(ctx),
                              ),
                            ),
                          )
                        else
                          ...btc.commitments.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final goal = entry.value;
                            return Column(
                              children: [
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${l10n.tr(goal.intention.translationKey)} • ${goal.behaviorTitle}',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color:
                                                    AppColors.textPrimary(ctx),
                                              ),
                                            ),
                                            if (goal.myWhy.isNotEmpty)
                                              Text(
                                                goal.myWhy,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  color: AppColors
                                                      .textSecondary(ctx),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined,
                                            size: 18),
                                        onPressed: () =>
                                            showCommitmentEditorDialog(
                                          ctx,
                                          btc,
                                          existing: goal,
                                        ),
                                      ),
                                      IconButton(
                                        key: Key(
                                            'mw_btc_del_commitment_${goal.id}'),
                                        icon: const Icon(Icons.delete_outline,
                                            size: 18),
                                        onPressed: () =>
                                            btc.deleteCommitment(goal.id),
                                      ),
                                    ],
                                  ),
                                ),
                                if (idx < btc.commitments.length - 1)
                                  _rowDivider(ctx),
                              ],
                            );
                          }),
                        _hairline(ctx, vertical: 14),
                        Text(
                          l10n.tr('btc_progress_title'),
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary(ctx),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.tr('btc_progress_subtitle'),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary(ctx),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _qualitativePill(
                              ctx,
                              l10n.tr('btc_progress_reflections'),
                              progress.reflectionsCompletedCount,
                            ),
                            _qualitativePill(
                              ctx,
                              l10n.tr('btc_progress_strategies'),
                              progress.strategiesTriedCount,
                            ),
                            _qualitativePill(
                              ctx,
                              l10n.tr('btc_progress_goals'),
                              progress.goalsShapedCount,
                            ),
                            _qualitativePill(
                              ctx,
                              l10n.tr('btc_progress_alternatives'),
                              progress.alternativesExploredCount,
                            ),
                            _qualitativePill(
                              ctx,
                              l10n.tr('btc_progress_grounding'),
                              progress.groundingSessionsCompletedCount,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showTriggersSheet(
    BuildContext context,
    BreakTheCycleProvider btc,
    JournalProvider? journal,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => AnimatedBuilder(
        animation: btc,
        builder: (ctx, _) {
          final l10n = ctx.l10n;
          final serenAccent = AppColors.serenAdaptive(ctx);
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.80,
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).padding.bottom + 20,
            ),
            decoration: BoxDecoration(
              color: AppColors.sheetSurface(ctx),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.track_changes_outlined,
                        color: serenAccent, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('ch_row_btc_triggers'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(ctx),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Text(
                  l10n.tr('btc_trigger_journal_sub'),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary(ctx),
                  ),
                ),
                const SizedBox(height: 10),
                if (btc.triggerReflections.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      l10n.tr('btc_trigger_journal_title'),
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary(ctx),
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: btc.triggerReflections.length,
                      separatorBuilder: (_, _) => _rowDivider(ctx),
                      itemBuilder: (_, idx) {
                        final item = btc.triggerReflections[idx];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.emotionalState.isNotEmpty
                                          ? item.emotionalState
                                          : item.locationLabel,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary(ctx),
                                      ),
                                    ),
                                    if (item.whatINeeded.isNotEmpty)
                                      Text(
                                        item.whatINeeded,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary(ctx),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon:
                                    const Icon(Icons.delete_outline, size: 18),
                                onPressed: () =>
                                    btc.deleteTriggerReflection(item.id),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('mw_btc_add_trigger_btn'),
                  onPressed: () => showTriggerReflectionDialog(
                    ctx,
                    btc,
                    journal: journal,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: serenAccent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(l10n.tr('btc_add_trigger_btn')),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showAlternativesAndBoundariesSheet(
    BuildContext context,
    BreakTheCycleProvider btc, {
    required HealthWellnessProvider? health,
    required BucketListProvider? bucket,
    required TaskProvider? tasks,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => AnimatedBuilder(
        animation: btc,
        builder: (ctx, _) {
          final l10n = ctx.l10n;
          final serenAccent = AppColors.serenAdaptive(ctx);
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.86,
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).padding.bottom + 20,
            ),
            decoration: BoxDecoration(
              color: AppColors.sheetSurface(ctx),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.tune_rounded, color: serenAccent, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('ch_row_btc_alternatives_boundaries'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(ctx),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Environment Reset (`BTC-07`)
                        Text(
                          l10n.tr('btc_env_reset_title'),
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary(ctx),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: EnvironmentResetSpec.catalog.map((env) {
                            return _pillButton(
                              ctx,
                              buttonKey: Key('btc_env_${env.id}'),
                              icon: env.icon,
                              label: l10n.tr(env.titleKey),
                              onTap: () async {
                                await btc.recordEnvironmentResetTried(env.id);
                                if (!ctx.mounted) return;
                                _showSnack(
                                  l10n.tr('btc_action_tried_toast', {
                                    'item': l10n.tr(env.titleKey),
                                  }),
                                );
                              },
                            );
                          }).toList(),
                        ),
                        _hairline(ctx, vertical: 14),

                        // Healthy Alternatives (`BTC-06`)
                        Text(
                          l10n.tr('btc_healthy_alt_title'),
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary(ctx),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children:
                              HealthyAlternativeSpec.catalog.map((alt) {
                            return _pillButton(
                              ctx,
                              buttonKey: Key('btc_alt_${alt.id}'),
                              icon: alt.icon,
                              label:
                                  '${alt.companionBird} • ${l10n.tr(alt.titleKey)}',
                              onTap: () => _handleHealthyAltTap(
                                ctx,
                                btc: btc,
                                alt: alt,
                                health: health,
                                bucket: bucket,
                                tasks: tasks,
                              ),
                            );
                          }).toList(),
                        ),
                        _hairline(ctx, vertical: 14),

                        // Personal Boundaries (`BTC-08`)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                l10n.tr('btc_boundaries_title'),
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary(ctx),
                                ),
                              ),
                            ),
                            TextButton(
                              key: const Key('mw_btc_add_boundary_btn'),
                              onPressed: () =>
                                  showAddBoundaryDialog(ctx, btc),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                foregroundColor: serenAccent,
                              ),
                              child: Text(
                                l10n.tr('btc_add_boundary_btn'),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                        ...btc.personalBoundaries.map((b) {
                          final titleText = b.title.startsWith('btc_')
                              ? l10n.tr(b.title)
                              : b.title;
                          return Row(
                            children: [
                              Expanded(
                                child: SwitchListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  activeThumbColor: Colors.white,
                                  activeTrackColor: serenAccent,
                                  value: b.isActive,
                                  title: Text(titleText,
                                      style: const TextStyle(fontSize: 13)),
                                  subtitle: Text(
                                    l10n.tr(b.categoryKey),
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  onChanged: (_) =>
                                      btc.togglePersonalBoundary(b.id),
                                ),
                              ),
                              if (!b.id.startsWith('bound_'))
                                IconButton(
                                  key: Key('mw_btc_del_boundary_${b.id}'),
                                  icon: const Icon(Icons.delete_outline,
                                      size: 17),
                                  onPressed: () =>
                                      btc.deletePersonalBoundary(b.id),
                                ),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleHealthyAltTap(
    BuildContext context, {
    required BreakTheCycleProvider btc,
    required HealthyAlternativeSpec alt,
    required HealthWellnessProvider? health,
    required BucketListProvider? bucket,
    required TaskProvider? tasks,
  }) async {
    final l10n = context.l10n;
    await btc.recordHealthyAlternativeExplored(alt.id);
    if (!context.mounted) return;
    switch (alt.id) {
      case 'alt_soundscape':
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const SerenRelaxationScreen(),
          ),
        );
        return;
      case 'alt_short_walk':
      case 'alt_stretch':
        if (health != null) {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const SerenHealthScreen(initialTabIndex: 0),
            ),
          );
        } else {
          _showSnack(l10n.tr('mw_hl_alt_movement'));
        }
        return;
      case 'alt_read_pages':
      case 'alt_sketch_hobby':
      case 'alt_puzzle_spark':
        if (bucket != null) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const BucketListScreen(),
            ),
          );
        } else {
          _showSnack(l10n.tr('mw_hl_alt_pippin_books'));
        }
        return;
      case 'alt_small_task':
        if (tasks != null) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const TasksScreen(),
            ),
          );
        } else {
          _showSnack(l10n.tr('mw_hl_alt_roo_task'));
        }
        return;
      case 'alt_message_friend':
        if (btc.trustedContacts.isNotEmpty) {
          await QuickReachOutSheet.show(
            context,
            btc: btc,
            contact: btc.trustedContacts.first,
          );
        } else {
          await CrisisSupportBridgeSheet.show(context, btc: btc);
        }
        return;
    }
    _showSnack(
      l10n.tr('btc_action_tried_toast', {'item': l10n.tr(alt.titleKey)}),
    );
  }

  Future<void> _showSetbackAndPlanSheet(
    BuildContext context,
    BreakTheCycleProvider btc,
    JournalProvider? journal,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => AnimatedBuilder(
        animation: btc,
        builder: (ctx, _) {
          final l10n = ctx.l10n;
          final serenAccent = AppColors.serenAdaptive(ctx);
          final plan = btc.relapsePreventionPlan;
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.82,
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).padding.bottom + 20,
            ),
            decoration: BoxDecoration(
              color: AppColors.sheetSurface(ctx),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.refresh_rounded, color: serenAccent, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('ch_row_btc_setback_plan'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(ctx),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.tr('btc_anti_guilt_banner'),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary(ctx),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (plan.hasContent) ...[
                          if (plan.knownTriggers.isNotEmpty)
                            Text(
                              plan.knownTriggers,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textPrimary(ctx),
                              ),
                            ),
                          if (plan.goToAlternatives.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              plan.goToAlternatives,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary(ctx),
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                        ],
                        if (btc.recoveryReflections.isNotEmpty) ...[
                          ...btc.recoveryReflections.map(
                            (r) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      r.whatHappened,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textPrimary(ctx),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        size: 18),
                                    onPressed: () =>
                                        btc.deleteRecoveryReflection(r.id),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _pillButton(
                              ctx,
                              buttonKey: const Key('mw_btc_add_recovery_btn'),
                              label: l10n.tr('btc_add_recovery_btn'),
                              onTap: () => showRecoveryReflectionDialog(
                                ctx,
                                btc,
                                journal: journal,
                              ),
                            ),
                            _pillButton(
                              ctx,
                              buttonKey: const Key('mw_btc_edit_plan_btn'),
                              tintFill: serenAccent.withValues(alpha: 0.12),
                              label: l10n.tr('btc_plan_edit_btn'),
                              onTap: () =>
                                  showRelapsePreventionPlanDialog(ctx, btc),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showRooCalmRitualsSheet(
    BuildContext context,
    BreakTheCycleProvider btc, {
    required SerenRelaxationProvider? seren,
    required RoutineProvider? routines,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final l10n = sheetCtx.l10n;
        final serenAccent = AppColors.serenAdaptive(sheetCtx);
        return Container(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(sheetCtx).padding.bottom + 20,
          ),
          decoration: BoxDecoration(
            color: AppColors.sheetSurface(sheetCtx),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.wb_twilight_rounded, color: serenAccent, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.tr('mw_l2_rituals_title'),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary(sheetCtx),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Text(
                l10n.tr('mw_l2_ritual_quip'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary(sheetCtx),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _pillButton(
                    sheetCtx,
                    buttonKey: const Key('mw_start_morning_ritual_btn'),
                    icon: Icons.wb_sunny_outlined,
                    tintFill: serenAccent.withValues(alpha: 0.12),
                    label: l10n.tr('mw_l2_morning_ritual_btn'),
                    onTap: () async {
                      if (seren != null) {
                        seren.setTimeOfDayMode(
                          RelaxationTimeOfDayMode.morning,
                        );
                        await seren.playSingleSound('morning_melody');
                      }
                      if (mounted) {
                        _showSnack(l10n.tr('mw_l2_ritual_morning_started'));
                      }
                    },
                  ),
                  _pillButton(
                    sheetCtx,
                    buttonKey: const Key('mw_start_evening_ritual_btn'),
                    icon: Icons.nightlight_outlined,
                    tintFill: serenAccent.withValues(alpha: 0.12),
                    label: l10n.tr('mw_l2_evening_ritual_btn'),
                    onTap: () async {
                      if (seren != null) {
                        seren.setTimeOfDayMode(
                          RelaxationTimeOfDayMode.evening,
                        );
                        await seren.playSingleSound('rain');
                      }
                      if (mounted) {
                        _showSnack(l10n.tr('mw_l2_ritual_evening_started'));
                      }
                    },
                  ),
                  if (routines != null)
                    _pillButton(
                      sheetCtx,
                      buttonKey: const Key('mw_add_seren_routine_to_roo_btn'),
                      icon: Icons.playlist_add_check_rounded,
                      label: l10n.tr('mw_l2_link_roo_btn'),
                      onTap: () async {
                        final isEvening = DateTime.now().hour >= 17;
                        final title = l10n.tr(
                          isEvening
                              ? 'mw_l2_roo_evening_title'
                              : 'mw_l2_roo_morning_title',
                        );
                        await btc.linkCalmRitualToRoo(
                          routineProvider: routines,
                          isMorning: !isEvening,
                          title: title,
                          description: l10n.tr(
                            isEvening
                                ? 'mw_l2_roo_evening_desc'
                                : 'mw_l2_roo_morning_desc',
                          ),
                          steps: isEvening
                              ? [
                                  l10n.tr('mw_l2_roo_step_sound'),
                                  l10n.tr('mw_l2_roo_step_dim'),
                                  l10n.tr('mw_l2_roo_step_let_out'),
                                ]
                              : [
                                  l10n.tr('mw_l2_roo_step_water'),
                                  l10n.tr('mw_l2_roo_step_breath'),
                                  l10n.tr('mw_l2_roo_step_intention'),
                                ],
                        );
                        if (mounted) {
                          _showSnack(
                            l10n.tr('mw_l2_ritual_linked_toast', {
                              'title': title,
                            }),
                          );
                        }
                      },
                    ),
                  _pillButton(
                    sheetCtx,
                    buttonKey: const Key('mw_hl_open_roo_routines_btn'),
                    icon: Icons.view_agenda_outlined,
                    label: l10n.tr('mw_hl_open_roo_routines_btn'),
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      if (routines != null) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const RoutinesScreen(),
                          ),
                        );
                      } else {
                        _showSnack(
                          l10n.tr('mw_hl_provider_missing_toast', {
                            'tool': l10n.tr('mw_hl_open_roo_routines_btn'),
                          }),
                        );
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showWellbeingIntentionsSheet(
    BuildContext context,
    BreakTheCycleProvider btc,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => AnimatedBuilder(
        animation: btc,
        builder: (ctx, _) {
          final l10n = ctx.l10n;
          final serenAccent = AppColors.serenAdaptive(ctx);
          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.82,
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).padding.bottom + 20,
            ),
            decoration: BoxDecoration(
              color: AppColors.sheetSurface(ctx),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.checklist_rounded,
                          color: serenAccent, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('mw_l3_goals_title'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(ctx),
                        ),
                      ),
                    ),
                    TextButton(
                      key: const Key('mw_hl_add_wellbeing_goal_btn'),
                      onPressed: () => showAddWellbeingGoalDialog(ctx, btc),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        foregroundColor: serenAccent,
                      ),
                      child: Text(
                        l10n.tr('mw_l3_add_goal_btn'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Text(
                  l10n.tr('mw_l3_goals_sub'),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary(ctx),
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: btc.wellbeingGoals.map((goal) {
                      final titleText = goal.title.startsWith('mw_')
                          ? l10n.tr(goal.title)
                          : goal.title;
                      return CheckboxListTile(
                        key: Key('mw_hl_goal_${goal.id}'),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        activeColor: serenAccent,
                        value: goal.isActive,
                        title: Text(titleText,
                            style: const TextStyle(fontSize: 13.5)),
                        subtitle: Text(
                          l10n.tr(goal.categoryKey),
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        secondary: goal.id.startsWith('hl_goal_')
                            ? null
                            : IconButton(
                                key: Key('mw_hl_del_goal_${goal.id}'),
                                icon:
                                    const Icon(Icons.delete_outline, size: 17),
                                onPressed: () =>
                                    btc.deleteWellbeingGoal(goal.id),
                              ),
                        onChanged: (_) => btc.toggleWellbeingGoal(goal.id),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
            ),
          );
        },
      ),
    );
  }

  // ===========================================================================
  // App Picker & Android Permissions (Mindful App Pause `BTC-02`)
  // ===========================================================================

  Future<void> _pickAppsForMindfulPause(BreakTheCycleProvider btc) async {
    final cfg = btc.mindfulAppPauseConfig;
    final deviceControl = _tryRead<DeviceControlProvider>(context);
    Map<String, String>? picked;

    if (deviceControl != null) {
      picked = await WellbeingAppPickerSheet.pickApps(
        context,
        initialSelected: cfg.monitoredPackages.toSet(),
        initialNames: cfg.monitoredAppNames,
        title: context.l10n.tr('btc_mindful_pause_select_apps'),
      );
    } else {
      picked = await _showFallbackAppPickerDialog(cfg);
    }

    if (picked == null) return;
    await btc.updateMindfulAppPauseConfig(
      cfg.copyWith(
        monitoredPackages: picked.keys.toList(),
        monitoredAppNames: picked,
      ),
    );
  }

  Future<Map<String, String>?> _showFallbackAppPickerDialog(
    MindfulAppPauseConfig cfg,
  ) async {
    const fallbackApps = {
      'com.android.chrome': 'Chrome Browser',
      'com.instagram.android': 'Instagram',
      'com.zhiliaoapp.musically': 'TikTok',
      'com.google.android.youtube': 'YouTube',
    };
    final selected = Map<String, String>.from(cfg.monitoredAppNames);
    return showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.sheetSurface(ctx),
          title: Text(ctx.l10n.tr('btc_mindful_pause_select_apps')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: fallbackApps.entries.map((entry) {
              final checked = selected.containsKey(entry.key);
              return CheckboxListTile(
                value: checked,
                title: Text(entry.value),
                subtitle: Text(entry.key, style: const TextStyle(fontSize: 11)),
                onChanged: (v) {
                  setDialogState(() {
                    if (v == true) {
                      selected[entry.key] = entry.value;
                    } else {
                      selected.remove(entry.key);
                    }
                  });
                },
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(ctx.l10n.tr('btc_common_cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(selected),
              child: Text(ctx.l10n.tr('btc_common_save')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMindfulPauseAndroidPermissionBanner(
    BuildContext context,
    DeviceControlProvider devices,
  ) {
    final l10n = context.l10n;
    final reg = devices.registry;
    final hasAccessibility = reg.supportFor(
          DeviceCapabilityRegistry.actionAppBlockingShield,
        ) ==
        ActionExecutionSupport.directlySupported;
    final hasUsage = reg.isGranted(NestinPermissionKind.usageStats);
    final hasOverlay = reg.supportFor(
          DeviceCapabilityRegistry.actionAppOverlayBanner,
        ) ==
        ActionExecutionSupport.directlySupported;

    final isReady = hasAccessibility || (hasUsage && hasOverlay);
    if (isReady) {
      return Container(
        key: const Key('mw_btc_shield_ready_banner'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.sageAdaptive(context).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              Icons.verified_user_rounded,
              size: 20,
              color: AppColors.sageAdaptive(context),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr('btc_mindful_pause_shield_ready_title'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  Text(
                    l10n.tr('btc_mindful_pause_shield_ready_sub'),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      key: const Key('mw_btc_permission_needed_banner'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.privacy_tip_outlined,
                size: 18,
                color: AppColors.warning,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.tr('btc_mindful_pause_perm_needed_title'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.tr('btc_mindful_pause_perm_needed_sub'),
            style: TextStyle(
              fontSize: 11.5,
              height: 1.35,
              color: AppColors.textSecondary(context),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (!hasAccessibility)
                _pillButton(
                  context,
                  buttonKey: const Key('mw_btc_enable_accessibility_btn'),
                  icon: Icons.shield_outlined,
                  label: l10n.tr('btc_mindful_pause_enable_accessibility_btn'),
                  onTap: () async {
                    await devices.openPermissionSettings(
                      NestinPermissionKind.accessibilityService,
                    );
                    await devices.refreshCapabilities();
                  },
                ),
              if (!hasUsage)
                _pillButton(
                  context,
                  buttonKey: const Key('mw_btc_enable_usage_btn'),
                  icon: Icons.query_stats_rounded,
                  label: l10n.tr('btc_mindful_pause_enable_usage_btn'),
                  onTap: () async {
                    await devices.openPermissionSettings(
                      NestinPermissionKind.usageStats,
                    );
                    await devices.refreshCapabilities();
                  },
                ),
              if (!hasOverlay)
                _pillButton(
                  context,
                  buttonKey: const Key('mw_btc_enable_overlay_btn'),
                  icon: Icons.layers_outlined,
                  label: l10n.tr('btc_mindful_pause_enable_overlay_btn'),
                  onTap: () async {
                    await devices.openPermissionSettings(
                      NestinPermissionKind.systemAlertWindow,
                    );
                    await devices.refreshCapabilities();
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // Shared Open-Canvas Primitives
  // ===========================================================================

  Widget _hairlineDrillDownRow(
    BuildContext context, {
    required Key rowKey,
    required IconData icon,
    Color? iconColor,
    required String title,
    String? subtitle,
    bool isLocked = false,
    required VoidCallback onTap,
  }) {
    final serenAccent = AppColors.serenAdaptive(context);
    return InkWell(
      key: rowKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
          child: Row(
            children: [
              Icon(icon, size: 20, color: iconColor ?? serenAccent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    if (subtitle != null && subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (isLocked) ...[
                Icon(
                  Icons.lock_outline_rounded,
                  size: 16,
                  color: serenAccent,
                ),
                const SizedBox(width: 6),
              ],
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textSecondary(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _compactRowPill(
    BuildContext context, {
    required Key buttonKey,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final serenAccent = AppColors.serenAdaptive(context);
    return InkWell(
      key: buttonKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.recessedSurface(context),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: serenAccent),
            const SizedBox(width: 5),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pillButton(
    BuildContext context, {
    Key? buttonKey,
    IconData? icon,
    Color? iconColor,
    Color? tintFill,
    required String label,
    required VoidCallback onTap,
  }) {
    final serenAccent = AppColors.serenAdaptive(context);
    return InkWell(
      key: buttonKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: tintFill ?? AppColors.recessedSurface(context),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: iconColor ?? serenAccent),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _qualitativePill(BuildContext context, String label, int value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.recessedSurface(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary(context),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
