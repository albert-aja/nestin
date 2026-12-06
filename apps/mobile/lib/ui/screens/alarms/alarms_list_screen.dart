import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/alarm.dart';
import '../../../data/models/device_capability.dart';
import '../../../providers/alarm_provider.dart';
import '../../../providers/device_control_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../widgets/alarm_next_ring_snackbar.dart';
import '../../widgets/sanctuary_roo_controls.dart';
import '../../widgets/swipe_action_card.dart';
import '../nest/bird_house_shared.dart';
import 'alarm_edit_screen.dart';

class AlarmsListScreen extends StatelessWidget {
  const AlarmsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final alarmProvider = Provider.of<AlarmProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final deviceControl = tryWatchProvider<DeviceControlProvider>(context);
    final alarms = alarmProvider.alarms;
    final nextAlarm = alarmProvider.nextUpcomingAlarm;
    final now = DateTime.now();
    final isEmbeddedInTab = DefaultTabController.maybeOf(context) != null;
    final canvasBg = AppColors.openCanvas(context);
    final coral = AppColors.rooAdaptive(context);

    final fsiEntry = deviceControl?.registry
        .permissionFor(NestinPermissionKind.fullScreenIntent);
    final showFsiWarning = fsiEntry != null && !fsiEntry.isGranted;

    return Scaffold(
      key: const Key('alarms_list_screen'),
      backgroundColor: canvasBg,
      appBar: isEmbeddedInTab
          ? null
          : AppBar(
              backgroundColor: canvasBg,
              title: Text(l10n.tr('metric_alarms')),
              actions: [
                OpenCanvasTopAddButton(
                  buttonKey: const Key('alarms_top_add_btn'),
                  tooltip: l10n.tr('new_alarm'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AlarmEditScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 6),
              ],
            ),
      body: alarms.isEmpty
          ? _buildEmptyState(context, l10n, coral)
          : ListView(
              padding: const EdgeInsets.only(bottom: 36),
              children: [
                if (showFsiWarning) ...[
                  InkWell(
                    key: const Key('alarms_fsi_permission_row'),
                    onTap: () async {
                      await deviceControl?.openPermissionSettings(
                        NestinPermissionKind.fullScreenIntent,
                      );
                      await deviceControl?.refreshCapabilities();
                    },
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 10, 18, 10),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lock_clock_outlined,
                            size: 16,
                            color: coral,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.tr('roo_fsi_revoked_inline'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.tr('allow'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: coral,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 17,
                            color: coral,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const OpenCanvasHairline(indent: 22, endIndent: 22),
                ],
                _buildNextAlarmStrip(
                  context,
                  l10n: l10n,
                  nextAlarm: nextAlarm,
                  provider: alarmProvider,
                  now: now,
                  coral: coral,
                ),
                const OpenCanvasHairline(),
                for (var i = 0; i < alarms.length; i++) ...[
                  _buildOpenAlarmRow(
                    context,
                    l10n: l10n,
                    alarm: alarms[i],
                    provider: alarmProvider,
                    settingsProvider: settingsProvider,
                    now: now,
                    coral: coral,
                  ),
                  const OpenCanvasHairline(indent: 22),
                ],
              ],
            ),
    );
  }

  Widget _buildNextAlarmStrip(
    BuildContext context, {
    required AppLocalizations l10n,
    required Alarm? nextAlarm,
    required AlarmProvider provider,
    required DateTime now,
    required Color coral,
  }) {
    if (nextAlarm == null) {
      return Padding(
        key: const Key('alarms_next_summary_hero'),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 16),
        child: Row(
          children: [
            SizedBox(
              width: 36,
              height: 36,
              child: Image.asset(
                'assets/mascots/sprites/roo/quiet_day.png',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  Icons.alarm_off_rounded,
                  size: 22,
                  color: AppColors.textMuted(context),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr('roo_p5_all_alarms_paused'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.tr('roo_p5_all_alarms_paused_sub'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final ringsIn = nextAlarm.formatRingsIn(
      now,
      isIndonesian: l10n.isIndonesian,
    );

    return Padding(
      key: const Key('alarms_next_summary_hero'),
      padding: const EdgeInsets.fromLTRB(22, 10, 14, 12),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            height: 34,
            child: Image.asset(
              'assets/mascots/sprites/roo/alarm.png',
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Icon(
                Icons.alarm_rounded,
                size: 20,
                color: coral,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ringsIn,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  nextAlarm.title,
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
          TextButton.icon(
            key: const Key('alarms_hero_test_ring_btn'),
            onPressed: () {
              HapticFeedback.lightImpact();
              provider.triggerAlarm(nextAlarm);
            },
            style: TextButton.styleFrom(
              foregroundColor: coral,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            icon: Icon(Icons.notifications_active_outlined, size: 15, color: coral),
            label: Text(
              l10n.tr('test_ring'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: coral,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOpenAlarmRow(
    BuildContext context, {
    required AppLocalizations l10n,
    required Alarm alarm,
    required AlarmProvider provider,
    required SettingsProvider settingsProvider,
    required DateTime now,
    required Color coral,
  }) {
    final challenge =
        alarm.effectiveChallenge(settingsProvider.globalChallengeProfile);
    final hasSerenHandoff =
        alarm.serenAwakeningHandoff != SerenAwakeningHandoffMode.none;

    final use24 = settingsProvider.use24Hour;
    final clockText = use24
        ? '${alarm.hour.toString().padLeft(2, '0')}:${alarm.minute.toString().padLeft(2, '0')}'
        : '${(alarm.hour % 12 == 0 ? 12 : alarm.hour % 12).toString().padLeft(2, '0')}:${alarm.minute.toString().padLeft(2, '0')}';
    final ampmText = use24 ? null : (alarm.hour >= 12 ? 'PM' : 'AM');

    final metaParts = <String>[
      alarm.title,
      alarm.schedule.getDisplayText(),
      if (challenge.isEnabled) challenge.typeLabel,
      if (hasSerenHandoff) 'Seren',
    ];

    return SwipeActionCard.deleteOnly(
      key: ValueKey('alarm_swipe_${alarm.id}'),
      dismissKey: ValueKey('alarm_dismiss_${alarm.id}'),
      swipeLeftStyle: SwipeActionStyle(
        label: l10n.tr('delete'),
        icon: Icons.delete_outline_rounded,
        color: coral,
      ),
      onSwipeLeft: () async {
        final snapshot = alarm;
        final idx = provider.indexOfAlarm(alarm.id);
        await provider.deleteAlarm(alarm.id);
        if (!context.mounted) return;
        showUndoSnackBar(
          context: context,
          message: l10n.tr('deleted_item_toast', {'title': snapshot.title}),
          color: coral,
          icon: Icons.delete_outline_rounded,
          onUndo: () => provider.restoreAlarm(snapshot, index: idx),
        );
      },
      child: InkWell(
        key: Key('alarm_card_${alarm.id}'),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AlarmEditScreen(initialAlarm: alarm),
            ),
          );
        },
        onLongPress: () => _showAlarmRowSheet(context, l10n, alarm, provider),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 16, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          clockText,
                          style: TextStyle(
                            fontSize: 29,
                            height: 1.05,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.8,
                            color: alarm.isEnabled
                                ? AppColors.textPrimary(context)
                                : AppColors.textMuted(context),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (ampmText != null) ...[
                          const SizedBox(width: 5),
                          Text(
                            ampmText,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: alarm.isEnabled
                                  ? AppColors.textSecondary(context)
                                  : AppColors.textMuted(context),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      metaParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: alarm.isEnabled
                            ? AppColors.textSecondary(context)
                            : AppColors.textMuted(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              OpenCanvasRooSwitch(
                switchKey: Key('alarm_switch_${alarm.id}'),
                value: alarm.isEnabled,
                semanticLabel: alarm.title,
                onChanged: (val) {
                  provider.toggleAlarm(alarm.id, val);
                  if (val) {
                    showAlarmNextRingSnackBar(
                      context,
                      alarm.copyWith(isEnabled: true),
                    );
                  } else {
                    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAlarmRowSheet(
    BuildContext context,
    AppLocalizations l10n,
    Alarm alarm,
    AlarmProvider provider,
  ) {
    HapticFeedback.mediumImpact();
    final coral = AppColors.rooAdaptive(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.sheetSurface(context),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.notifications_active_outlined, color: coral),
                title: Text(l10n.tr('test_ring')),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  provider.triggerAlarm(alarm);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.copy_rounded,
                  color: AppColors.textSecondary(context),
                ),
                title: Text(l10n.tr('duplicate')),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  provider.duplicateAlarm(alarm.id);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete_outline_rounded, color: coral),
                title: Text(
                  l10n.tr('delete'),
                  style: TextStyle(color: coral),
                ),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  final idx = provider.indexOfAlarm(alarm.id);
                  await provider.deleteAlarm(alarm.id);
                  if (!context.mounted) return;
                  showUndoSnackBar(
                    context: context,
                    message: l10n.tr('deleted_item_toast', {'title': alarm.title}),
                    color: coral,
                    icon: Icons.delete_outline_rounded,
                    onUndo: () => provider.restoreAlarm(alarm, index: idx),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    AppLocalizations l10n,
    Color coral,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 80,
              height: 80,
              child: Image.asset(
                'assets/mascots/sprites/roo/quiet_day.png',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  Icons.alarm_add_rounded,
                  size: 40,
                  color: coral,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.tr('roo_p5_no_alarms_title'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.tr('roo_p5_no_alarms_sub'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
