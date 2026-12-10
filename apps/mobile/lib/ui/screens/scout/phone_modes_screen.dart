import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/device_capability.dart';
import '../../../data/models/phone_mode.dart';
import '../../../providers/device_control_provider.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../../widgets/skeleton_shimmer.dart';
import '../nest/bird_house_shared.dart';
import '../settings/permission_center_screen.dart';
import 'scout_sanctuary_shared.dart';

/// Scout Everyday Assistance -> Phone Modes & Device Controls.
///
/// Manages Sleep/Work/Study/Relax/Custom Phone Modes, Do Not Disturb / brightness /
/// screen timeout orchestration, OS Focus/Modes links, and non-destructive state
/// restoration snapshots on Scout's Alive Open-Canvas Sanctuary.
class PhoneModesScreen extends StatelessWidget {
  const PhoneModesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.watch<DeviceControlProvider>();
    final activeMode = provider.activePhoneMode;
    final snapshot = provider.activeSnapshot;
    final lastSummary = provider.lastRestorationSummary;
    final modes = provider.phoneModes;
    final registry = provider.registry;
    final scoutAccent = AppColors.scoutAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);
    final isDark = AppColors.isDark(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final dndSupport =
        registry.supportFor(DeviceCapabilityRegistry.actionDndToggle);
    final brightSupport =
        registry.supportFor(DeviceCapabilityRegistry.actionBrightnessControl);
    final timeoutSupport =
        registry.supportFor(DeviceCapabilityRegistry.actionScreenTimeoutControl);

    final hasActiveHero =
        activeMode != null && snapshot != null && !snapshot.wasRestored;
    final listedModes = hasActiveHero
        ? modes.where((m) => m.id != activeMode.id).toList()
        : modes;

    return Scaffold(
      key: const Key('phone_modes_screen'),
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
                  backButtonKey: const Key('phone_modes_back_btn'),
                  title: l10n.tr('scout_phone_modes_utilities'),
                  subtitle: activeMode != null
                      ? l10n.tr('mode_active_label', {'name': activeMode.name})
                      : l10n.tr('phone_mode_orchestrator'),
                  actions: [
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: l10n.tr('permission_center'),
                      icon: Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.textPrimary(context),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PermissionCenterScreen(),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: l10n.tr('refresh_usage_device_check'),
                      icon: provider.isRefreshing
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scoutAccent,
                              ),
                            )
                          : Icon(
                              Icons.refresh_rounded,
                              color: AppColors.textPrimary(context),
                            ),
                      onPressed: provider.isRefreshing
                          ? null
                          : () => provider.refreshAll(),
                    ),
                  ],
                ),
                Expanded(
                  child: provider.isRefreshing
                      ? const SkeletonCardList(
                          itemCount: 4,
                          lineCount: 2,
                          showTrailingPill: true,
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
                          children: [
                            if (hasActiveHero) ...[
                              const SizedBox(height: 22),
                              _buildActiveModeHero(
                                context,
                                provider: provider,
                                mode: activeMode,
                                snapshot: snapshot,
                                l10n: l10n,
                                scoutAccent: scoutAccent,
                                sageAccent: sageAccent,
                                isDark: isDark,
                                disableAnimations: disableAnimations,
                              ),
                              const SizedBox(height: 16),
                            ] else if (lastSummary != null &&
                                lastSummary.restorationNotes.isNotEmpty) ...[
                              _buildRestorationSummaryCard(
                                context,
                                lastSummary,
                                l10n,
                                sageAccent,
                              ),
                              const SizedBox(height: 14),
                            ],

                            // OS Controls & Capabilities summary + OS Focus link
                            Container(
                              decoration: scoutSurfaceDecoration(
                                context,
                                radius: 20,
                              ),
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                12,
                                14,
                                6,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.tr('scout_os_capabilities_title'),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary(context),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      _capabilityPill(
                                        context,
                                        l10n: l10n,
                                        prefix: l10n.tr('scout_cap_dnd'),
                                        support: dndSupport,
                                      ),
                                      _capabilityPill(
                                        context,
                                        l10n: l10n,
                                        prefix:
                                            l10n.tr('scout_cap_brightness'),
                                        support: brightSupport,
                                      ),
                                      _capabilityPill(
                                        context,
                                        l10n: l10n,
                                        prefix: l10n.tr('scout_cap_timeout'),
                                        support: timeoutSupport,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Divider(
                                    height: 0.5,
                                    thickness: 0.5,
                                    color: AppColors.hairline(context),
                                  ),
                                  SanctuaryHairlineRow(
                                    icon: registry.isSamsungOneUi
                                        ? Icons.auto_awesome_outlined
                                        : Icons.tune_rounded,
                                    iconColor: scoutAccent,
                                    title: registry.isSamsungOneUi
                                        ? l10n.tr('open_samsung_modes_routines')
                                        : l10n.tr(
                                            'open_os_focus_digital_wellbeing_settings',
                                          ),
                                    subtitle: l10n.tr(
                                      'hardware_or_oem_only_toggles_can',
                                    ),
                                    showDivider: false,
                                    trailing: Icon(
                                      Icons.open_in_new_rounded,
                                      size: 17,
                                      color: AppColors.textSecondary(context),
                                    ),
                                    onTap: () =>
                                        provider.openSystemModesOrWellbeing(),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    hasActiveHero
                                        ? l10n.tr('scout_other_modes_section')
                                        : l10n.tr('phone_mode_orchestrator'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary(context),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
                                  key: const Key('phone_modes_add_custom_btn'),
                                  icon: Icon(
                                    Icons.add_rounded,
                                    size: 17,
                                    color: scoutAccent,
                                  ),
                                  label: Text(
                                    l10n.tr('custom_mode'),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: scoutAccent,
                                    ),
                                  ),
                                  onPressed: () =>
                                      _showEditPhoneModeSheet(context, provider),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            ...listedModes.map(
                              (mode) => _buildModeCard(
                                context,
                                provider: provider,
                                mode: mode,
                                isActive:
                                    provider.activePhoneModeId == mode.id,
                                dndSupport: dndSupport,
                                brightSupport: brightSupport,
                                timeoutSupport: timeoutSupport,
                                l10n: l10n,
                                scoutAccent: scoutAccent,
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

  Widget _buildActiveModeHero(
    BuildContext context, {
    required DeviceControlProvider provider,
    required PhoneModeProfile mode,
    required StateRestorationSnapshot snapshot,
    required AppLocalizations l10n,
    required Color scoutAccent,
    required Color sageAccent,
    required bool isDark,
    required bool disableAnimations,
  }) {
    final expiresLabel = snapshot.expiresAt != null
        ? DateFormat.Hm().format(snapshot.expiresAt!)
        : l10n.tr('manual_session');

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          key: const Key('phone_modes_active_hero'),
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
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 84),
                      child: BirdStatusPill(
                        label: l10n.tr('scout_active_mode_badge'),
                        dotColor: sageAccent,
                        onTintedHero: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.only(right: 82),
                      child: Row(
                        children: [
                          Icon(
                            _iconForMode(mode.iconKey),
                            color: scoutAccent,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              mode.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (mode.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.only(right: 72),
                        child: Text(
                          mode.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      l10n.tr('safe_restore_armed', {'expires': expiresLabel}),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary(context),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (mode.enableDnd)
                          _heroSettingPill(
                            context,
                            Icons.do_not_disturb_on_outlined,
                            l10n.tr('scout_cap_dnd'),
                            scoutAccent,
                          ),
                        if (mode.targetBrightnessPercent != null)
                          _heroSettingPill(
                            context,
                            Icons.brightness_6_outlined,
                            '${mode.targetBrightnessPercent}%',
                            scoutAccent,
                          ),
                        if (mode.targetScreenTimeoutSeconds != null)
                          _heroSettingPill(
                            context,
                            Icons.timer_outlined,
                            '${mode.targetScreenTimeoutSeconds}s',
                            scoutAccent,
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('phone_modes_restore_hero_btn'),
                        onPressed: () async {
                          HapticFeedback.mediumImpact();
                          final notes = await provider.endActivePhoneMode();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                notes.isEmpty ? mode.name : notes.join(' '),
                              ),
                            ),
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: scoutAccent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        icon: const Icon(Icons.restore_rounded, size: 18),
                        label: Text(
                          l10n.tr('scout_restore_previous_settings'),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SanctuaryPerchedBird(
          birdKey: const Key('phone_modes_perched_scout'),
          assetPath: 'assets/mascots/sprites/scout/phone_mode_sliders.png',
          fallbackIcon: Icons.shield_moon_outlined,
          fallbackColor: scoutAccent,
          top: -48,
          right: 12,
          size: 84,
        ),
      ],
    );
  }

  Widget _heroSettingPill(
    BuildContext context,
    IconData icon,
    String label,
    Color scoutAccent,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.tintedHeroSecondaryPillBg(context, scoutAccent),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: scoutAccent),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.tintedHeroSecondaryPillFg(context),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRestorationSummaryCard(
    BuildContext context,
    StateRestorationSnapshot summary,
    AppLocalizations l10n,
    Color sageAccent,
  ) {
    return Container(
      decoration: scoutSurfaceDecoration(context, radius: 18),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(Icons.restore_rounded, color: sageAccent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.tr('last_state_restoration', {
                'mode': summary.modeName,
                'notes': summary.restorationNotes.join(' '),
              }),
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textPrimary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeCard(
    BuildContext context, {
    required DeviceControlProvider provider,
    required PhoneModeProfile mode,
    required bool isActive,
    required ActionExecutionSupport dndSupport,
    required ActionExecutionSupport brightSupport,
    required ActionExecutionSupport timeoutSupport,
    required AppLocalizations l10n,
    required Color scoutAccent,
  }) {
    return Container(
      key: Key('phone_mode_card_${mode.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: scoutSurfaceDecoration(context, radius: 20),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _iconForMode(mode.iconKey),
                size: 21,
                color: scoutAccent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mode.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    if (mode.description.isNotEmpty)
                      Text(
                        mode.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                  ],
                ),
              ),
              if (mode.preset == PhoneModePreset.custom)
                IconButton(
                  tooltip: l10n.tr('edit_2'),
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: AppColors.textSecondary(context),
                  ),
                  onPressed: () => _showEditPhoneModeSheet(
                    context,
                    provider,
                    existing: mode,
                  ),
                ),
              scoutSwitch(
                context: context,
                switchKey: Key('phone_mode_switch_${mode.id}'),
                value: isActive,
                onChanged: (next) async {
                  HapticFeedback.selectionClick();
                  if (next) {
                    final outcomes = await provider.activatePhoneMode(mode.id);
                    if (!context.mounted) return;
                    final msg = outcomes
                        .map((o) => o.message)
                        .where((m) => m.isNotEmpty)
                        .join(' ');
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          msg.isEmpty
                              ? l10n.tr(
                                  'mode_active_label',
                                  {'name': mode.name},
                                )
                              : msg,
                        ),
                      ),
                    );
                  } else {
                    final notes = await provider.endActivePhoneMode();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(notes.join(' '))),
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (mode.enableDnd)
                _capabilityPill(
                  context,
                  l10n: l10n,
                  prefix: l10n.tr('scout_cap_dnd'),
                  support: dndSupport,
                ),
              if (mode.targetBrightnessPercent != null)
                _capabilityPill(
                  context,
                  l10n: l10n,
                  prefix: '${mode.targetBrightnessPercent}%',
                  support: brightSupport,
                ),
              if (mode.targetScreenTimeoutSeconds != null)
                _capabilityPill(
                  context,
                  l10n: l10n,
                  prefix: '${mode.targetScreenTimeoutSeconds}s',
                  support: timeoutSupport,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _capabilityPill(
    BuildContext context, {
    required AppLocalizations l10n,
    required String prefix,
    required ActionExecutionSupport support,
  }) {
    final Color dotColor;
    final String statusText;
    switch (support) {
      case ActionExecutionSupport.directlySupported:
        dotColor = AppColors.sageAdaptive(context);
        statusText = l10n.tr('scout_support_direct');
      case ActionExecutionSupport.permissionRequired:
        dotColor = AppColors.twillAdaptive(context);
        statusText = l10n.tr('scout_support_permission');
      case ActionExecutionSupport.delegatedToSystemSettings:
        dotColor = AppColors.scoutAdaptive(context);
        statusText = l10n.tr('scout_support_os_settings');
      case ActionExecutionSupport.unsupported:
        dotColor = AppColors.rooAdaptive(context);
        statusText = l10n.tr('scout_support_unsupported');
    }
    final text = prefix.isEmpty ? statusText : '$prefix · $statusText';
    return BirdStatusPill(
      label: text,
      dotColor: dotColor,
      tabular: true,
    );
  }

  IconData _iconForMode(String key) {
    switch (key) {
      case 'bedtime':
        return Icons.bedtime_outlined;
      case 'work':
        return Icons.work_outline;
      case 'menu_book':
        return Icons.menu_book_outlined;
      case 'self_improvement':
        return Icons.self_improvement_outlined;
      default:
        return Icons.tune_rounded;
    }
  }

  void _showEditPhoneModeSheet(
    BuildContext context,
    DeviceControlProvider provider, {
    PhoneModeProfile? existing,
  }) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    var enableDnd = existing?.enableDnd ?? true;
    var manageBrightness = existing?.targetBrightnessPercent != null;
    var brightness = (existing?.targetBrightnessPercent ?? 40).toDouble();
    var durationMinutes = existing?.durationMinutes ?? 60;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheetSurface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final l10n = ctx.l10n;
          final scoutAccent = AppColors.scoutAdaptive(ctx);
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 14,
                bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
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
                          color: AppColors.scrimHandle(ctx),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      existing == null
                          ? l10n.tr('create_custom_phone_mode')
                          : '${l10n.tr('edit')} ${existing.name}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary(ctx),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameCtrl,
                      decoration:
                          InputDecoration(labelText: l10n.tr('mode_name')),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.tr('mode_description_label'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.tr('enable_dnd'),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        scoutSwitch(
                          context: ctx,
                          value: enableDnd,
                          onChanged: (v) => setSheetState(() => enableDnd = v),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.tr('adjust_screen_brightness'),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        scoutSwitch(
                          context: ctx,
                          value: manageBrightness,
                          onChanged: (v) =>
                              setSheetState(() => manageBrightness = v),
                        ),
                      ],
                    ),
                    if (manageBrightness)
                      Slider(
                        value: brightness,
                        min: 5,
                        max: 100,
                        divisions: 19,
                        activeColor: scoutAccent,
                        label: '${brightness.round()}%',
                        onChanged: (v) => setSheetState(() => brightness = v),
                      ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int>(
                      initialValue: durationMinutes,
                      decoration: InputDecoration(
                        labelText: l10n.tr('auto_restore_duration'),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 30,
                          child: Text(l10n.tr('duration_30m')),
                        ),
                        DropdownMenuItem(
                          value: 60,
                          child: Text(l10n.tr('duration_1h')),
                        ),
                        DropdownMenuItem(
                          value: 120,
                          child: Text(l10n.tr('duration_2h')),
                        ),
                        DropdownMenuItem(
                          value: 480,
                          child: Text(l10n.tr('duration_8h_overnight')),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setSheetState(() => durationMinutes = v);
                      },
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(ctx),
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
                            style: FilledButton.styleFrom(
                              backgroundColor: scoutAccent,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            onPressed: () async {
                              final name = nameCtrl.text.trim();
                              if (name.isEmpty) return;
                              final profile = existing != null
                                  ? existing.copyWith(
                                      name: name,
                                      description: descCtrl.text.trim(),
                                      enableDnd: enableDnd,
                                      targetBrightnessPercent: manageBrightness
                                          ? brightness.round()
                                          : null,
                                      clearBrightness: !manageBrightness,
                                      durationMinutes: durationMinutes,
                                    )
                                  : PhoneModeProfile(
                                      name: name,
                                      preset: PhoneModePreset.custom,
                                      description: descCtrl.text.trim(),
                                      enableDnd: enableDnd,
                                      targetBrightnessPercent: manageBrightness
                                          ? brightness.round()
                                          : null,
                                      durationMinutes: durationMinutes,
                                    );
                              await provider.addOrUpdatePhoneMode(profile);
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                            child: Text(
                              l10n.tr('save_mode'),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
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
        },
      ),
    );
  }
}
