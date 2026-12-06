import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/wearable_source.dart';
import '../../providers/health_wellness_provider.dart';
import '../../providers/wearable_provider.dart';

class WearableSyncSheet extends StatelessWidget {
  const WearableSyncSheet({super.key});

  void _forwardRecordToHealth(BuildContext context, WearableProvider provider) {
    final rec = provider.latestRecord;
    if (rec == null || !context.mounted) return;
    try {
      Provider.of<HealthWellnessProvider>(context, listen: false)
          .ingestWearableRecord(rec);
    } catch (_) {}
  }

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const WearableSyncSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<WearableProvider>(
      builder: (context, provider, _) {
        final l10n = context.l10n;
        final config = provider.config;
        final record = provider.latestRecord;
        final isDark = AppColors.isDark(context);
        final canvasBg = AppColors.serenWarmCanvas(context);
        final cardBg = AppColors.serenWarmCard(context);
        final primaryInk = AppColors.serenWarmTextPrimary(context);
        final secondaryInk = AppColors.serenWarmTextSecondary(context);
        final serenAccent = AppColors.adaptive(
          context,
          dark: AppColors.serenLight,
          light: AppColors.seren,
        );
        final sage = AppColors.adaptive(
          context,
          dark: AppColors.semanticSageLight,
          light: AppColors.semanticSage,
        );
        final terracotta = AppColors.serenTerracottaAdaptive(context);

        return Container(
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          decoration: BoxDecoration(
            color: canvasBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: serenAccent.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.watch_rounded,
                          color: serenAccent,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.tr('sb_wearable_title'),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: primaryInk,
                              ),
                            ),
                            Text(
                              l10n.tr('sb_wearable_sub'),
                              style: TextStyle(
                                fontSize: 12,
                                color: secondaryInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: secondaryInk),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Connection status card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: isDark
                          ? null
                          : [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                    ),
                    child: Row(
                      children: [
                        Icon(
                          config.isConnected
                              ? Icons.check_circle_rounded
                              : Icons.link_off_rounded,
                          color: config.isConnected ? sage : secondaryInk,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                config.isConnected
                                    ? '${l10n.tr('sb_wearable_connected_badge')} · ${config.selectedPlatform.shortName}'
                                    : l10n.tr('sb_wearable_never_synced'),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: primaryInk,
                                ),
                              ),
                              Text(
                                config.isConnected && record != null
                                    ? l10n.tr('sb_wearable_last_sync', {
                                        'time':
                                            '${record.syncedAt.hour.toString().padLeft(2, '0')}:${record.syncedAt.minute.toString().padLeft(2, '0')}',
                                      })
                                    : l10n.tr('sb_wearable_sub'),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: secondaryInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (config.isConnected)
                          provider.isSyncing
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : TextButton.icon(
                                  icon: Icon(
                                    Icons.sync_rounded,
                                    size: 18,
                                    color: serenAccent,
                                  ),
                                  label: Text(
                                    l10n.tr('sb_wearable_sync_now'),
                                    style: TextStyle(
                                      color: serenAccent,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  onPressed: () async {
                                    await provider.syncNow();
                                    if (context.mounted) {
                                      _forwardRecordToHealth(context, provider);
                                    }
                                  },
                                ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Platform selection
                  Text(
                    l10n.tr('sb_wearable_select_platform'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...WearablePlatform.values.map((plat) {
                    final isSelected =
                        config.isConnected && config.selectedPlatform == plat;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: isSelected
                            ? Color.alphaBlend(
                                serenAccent.withValues(alpha: 0.14),
                                cardBg,
                              )
                            : cardBg,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                        dense: true,
                        leading: Icon(
                          plat == WearablePlatform.appleHealth
                              ? Icons.health_and_safety_rounded
                              : plat == WearablePlatform.googleFit
                                  ? Icons.directions_run_rounded
                                  : plat == WearablePlatform.healthConnect
                                      ? Icons.favorite_rounded
                                      : Icons.developer_mode_rounded,
                          color: isSelected ? serenAccent : secondaryInk,
                        ),
                        title: Text(
                          plat.displayName,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: primaryInk,
                          ),
                        ),
                        subtitle: Text(
                          plat.description,
                          style: TextStyle(
                            fontSize: 11,
                            color: secondaryInk,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(
                                Icons.radio_button_checked_rounded,
                                color: serenAccent,
                                size: 20,
                              )
                            : Icon(
                                Icons.radio_button_unchecked_rounded,
                                color: secondaryInk,
                                size: 20,
                              ),
                        onTap: () async {
                          final ok = await provider.connect(plat);
                          if (ok && context.mounted) {
                            _forwardRecordToHealth(context, provider);
                          }
                        },
                      ),
                      ),
                    );
                  }),
                  const SizedBox(height: 12),

                  // Synced Metrics Display (if connected and record exists)
                  if (config.isConnected && record != null) ...[
                    Text(
                      l10n.tr('sb_wearable_latest_metrics'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.2,
                      children: [
                        _metricTile(
                          context: context,
                          icon: Icons.bedtime_rounded,
                          color: serenAccent,
                          label: 'Sleep Duration',
                          value: record.sleepDurationFormatted,
                          subtext: record.sleepMinutes != null
                              ? '${record.sleepCyclesCount} REM cycles'
                              : '--',
                        ),
                        _metricTile(
                          context: context,
                          icon: Icons.water_drop_rounded,
                          color: sage,
                          label: 'Hydration',
                          value: record.waterIntakeMl != null
                              ? '${record.waterIntakeMl} ml'
                              : '--',
                          subtext: 'Synced with intake',
                        ),
                        _metricTile(
                          context: context,
                          icon: Icons.directions_walk_rounded,
                          color: sage,
                          label: 'Daily Steps',
                          value: record.stepCount != null
                              ? '${record.stepCount}'
                              : '--',
                          subtext: 'Activity log',
                        ),
                        _metricTile(
                          context: context,
                          icon: Icons.favorite_rounded,
                          color: terracotta,
                          label: 'Resting HR',
                          value: record.restingHeartRate != null
                              ? '${record.restingHeartRate} bpm'
                              : '--',
                          subtext: 'Morning wake baseline',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Sync Granular Toggles
                  Text(
                    l10n.tr('sb_wearable_permissions'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Material(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        SwitchListTile(
                          dense: true,
                          thumbColor: WidgetStateProperty.all(Colors.white),
                          activeTrackColor: serenAccent,
                          title: Text(
                            l10n.tr('sb_wearable_perm_sleep'),
                            style: const TextStyle(fontSize: 13),
                          ),
                          subtitle: Text(
                            l10n.tr('sb_wearable_perm_sleep_sub'),
                            style: TextStyle(fontSize: 11, color: secondaryInk),
                          ),
                          value: config.syncSleep,
                          onChanged: (val) => provider.updateConfig(
                            config.copyWith(syncSleep: val),
                          ),
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        SwitchListTile(
                          dense: true,
                          thumbColor: WidgetStateProperty.all(Colors.white),
                          activeTrackColor: serenAccent,
                          title: Text(
                            l10n.tr('sb_wearable_perm_hydration'),
                            style: const TextStyle(fontSize: 13),
                          ),
                          subtitle: Text(
                            l10n.tr('sb_wearable_perm_hydration_sub'),
                            style: TextStyle(fontSize: 11, color: secondaryInk),
                          ),
                          value: config.syncHydration,
                          onChanged: (val) => provider.updateConfig(
                            config.copyWith(syncHydration: val),
                          ),
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        SwitchListTile(
                          dense: true,
                          thumbColor: WidgetStateProperty.all(Colors.white),
                          activeTrackColor: serenAccent,
                          title: Text(
                            l10n.tr('sb_wearable_perm_steps'),
                            style: const TextStyle(fontSize: 13),
                          ),
                          value: config.syncSteps,
                          onChanged: (val) => provider.updateConfig(
                            config.copyWith(syncSteps: val),
                          ),
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        SwitchListTile(
                          dense: true,
                          thumbColor: WidgetStateProperty.all(Colors.white),
                          activeTrackColor: serenAccent,
                          title: Text(
                            l10n.tr('sb_wearable_perm_hr'),
                            style: const TextStyle(fontSize: 13),
                          ),
                          value: config.syncHeartRate,
                          onChanged: (val) => provider.updateConfig(
                            config.copyWith(syncHeartRate: val),
                          ),
                        ),
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        SwitchListTile(
                          dense: true,
                          thumbColor: WidgetStateProperty.all(Colors.white),
                          activeTrackColor: serenAccent,
                          title: Text(
                            l10n.tr('sb_wearable_perm_autosync'),
                            style: const TextStyle(fontSize: 13),
                          ),
                          value: config.autoSyncOnLaunch,
                          onChanged: (val) => provider.updateConfig(
                            config.copyWith(autoSyncOnLaunch: val),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (config.isConnected)
                    OutlinedButton.icon(
                      onPressed: () => provider.disconnect(),
                      icon: const Icon(Icons.link_off_rounded, size: 18),
                      label: Text(l10n.tr('sb_wearable_disconnect')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: terracotta,
                        side: BorderSide(color: AppColors.divider(context)),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _metricTile({
    required BuildContext context,
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    required String subtext,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.elevatedSurface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border(context)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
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
}
