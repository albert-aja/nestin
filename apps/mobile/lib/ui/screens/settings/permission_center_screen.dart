import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/device_capability.dart';
import '../../../data/services/storage_service.dart';
import '../../../providers/device_control_provider.dart';
import '../../../providers/oem_hardening_provider.dart';
import '../../widgets/oem_hardening_sheet.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../../widgets/skeleton_shimmer.dart';
import '../nest/bird_house_shared.dart';
import '../scout/scout_sanctuary_shared.dart';

/// Dock-free Alive Open-Canvas Sanctuary screen for Scout's OS Permission &
/// Capability Center, OEM Battery Guard, and Offline JSON Backup / Pre-Restore Preview.
class PermissionCenterScreen extends StatelessWidget {
  const PermissionCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.watch<DeviceControlProvider>();
    final oemProvider = tryWatchProvider<OemHardeningProvider>(context);
    final storage = tryReadProvider<StorageService>(context);
    final registry = provider.registry;
    final revoked = registry.revokedPermissions;
    final scoutAccent = AppColors.scoutAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);
    final terracottaAccent = AppColors.rooAdaptive(context);

    final requiredPerms = registry.permissions
        .where((p) => p.tier == PermissionRequirementTier.required)
        .toList();
    final recommendedPerms = registry.permissions
        .where((p) => p.tier == PermissionRequirementTier.recommended)
        .toList();
    final optionalPerms = registry.permissions
        .where((p) => p.tier == PermissionRequirementTier.optional)
        .toList();

    return Scaffold(
      key: const Key('permission_center_screen'),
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
                  backButtonKey: const Key('perm_center_back_btn'),
                  title: l10n.tr('permission_capability_center'),
                  subtitle: l10n.tr('scout_perm_platform_os', {
                    'platform': registry.platform.toUpperCase(),
                    'os': registry.osVersion,
                  }),
                  actions: [
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: l10n.tr('re_check_os_permissions'),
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
                          : () => provider.refreshCapabilities(),
                    ),
                  ],
                ),
                Expanded(
                  child: provider.isRefreshing
                      ? SkeletonShimmer(
                          child: ListView(
                            padding: const EdgeInsets.all(16),
                            children: const [
                              SkeletonPlaceholderCard(
                                leadingSize: 44,
                                lineCount: 3,
                                showTrailingPill: false,
                              ),
                              SizedBox(height: 8),
                              SkeletonBox(width: 150, height: 12),
                              SizedBox(height: 10),
                              SkeletonPlaceholderCard(
                                lineCount: 2,
                                showTrailingPill: true,
                              ),
                              SkeletonPlaceholderCard(
                                lineCount: 2,
                                showTrailingPill: true,
                              ),
                              SkeletonPlaceholderCard(
                                lineCount: 2,
                                showTrailingPill: true,
                              ),
                            ],
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                          children: [
                            _buildDeviceOverviewCard(
                              context,
                              registry: registry,
                              l10n: l10n,
                              scoutAccent: scoutAccent,
                              sageAccent: sageAccent,
                            ),
                            const SizedBox(height: 12),
                            if (revoked.isNotEmpty) ...[
                              Container(
                                decoration: scoutSurfaceDecoration(
                                  context,
                                  radius: 18,
                                ),
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: terracottaAccent,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        l10n.tr(
                                          'previously_granted_permission_s_were_revoked',
                                          {
                                            'revoked_length': revoked.length,
                                            'revoked_join': revoked
                                                .map((e) => e.title)
                                                .join(', '),
                                          },
                                        ),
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
                              const SizedBox(height: 14),
                            ],
                            if (requiredPerms.isNotEmpty) ...[
                              _sectionHeader(
                                context,
                                l10n.tr('required_core_permissions'),
                              ),
                              _buildTierCard(
                                context,
                                provider: provider,
                                entries: requiredPerms,
                                l10n: l10n,
                                scoutAccent: scoutAccent,
                                sageAccent: sageAccent,
                              ),
                              const SizedBox(height: 16),
                            ],
                            if (recommendedPerms.isNotEmpty) ...[
                              _sectionHeader(
                                context,
                                l10n.tr('recommended_reliability_telemetry'),
                              ),
                              _buildTierCard(
                                context,
                                provider: provider,
                                entries: recommendedPerms,
                                l10n: l10n,
                                scoutAccent: scoutAccent,
                                sageAccent: sageAccent,
                              ),
                              const SizedBox(height: 16),
                            ],
                            if (optionalPerms.isNotEmpty) ...[
                              _sectionHeader(
                                context,
                                l10n.tr('optional_device_control_context'),
                              ),
                              _buildTierCard(
                                context,
                                provider: provider,
                                entries: optionalPerms,
                                l10n: l10n,
                                scoutAccent: scoutAccent,
                                sageAccent: sageAccent,
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Reliability (OEM Battery Guard) & Offline JSON Backup
                            if (oemProvider != null || storage != null) ...[
                              _sectionHeader(
                                context,
                                l10n.tr(
                                  'scout_perm_reliability_backup_section',
                                ),
                              ),
                              if (oemProvider != null) ...[
                                _buildOemGuardCard(
                                  context,
                                  oemProvider: oemProvider,
                                  l10n: l10n,
                                  scoutAccent: scoutAccent,
                                  sageAccent: sageAccent,
                                ),
                                const SizedBox(height: 10),
                              ],
                              if (storage != null)
                                _buildBackupCard(
                                  context,
                                  storage: storage,
                                  l10n: l10n,
                                  scoutAccent: scoutAccent,
                                ),
                            ],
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

  Widget _buildDeviceOverviewCard(
    BuildContext context, {
    required DeviceCapabilityRegistry registry,
    required AppLocalizations l10n,
    required Color scoutAccent,
    required Color sageAccent,
  }) {
    final grantedCount = registry.permissions.where((p) => p.isGranted).length;
    final totalCount = registry.permissions.length;
    final allGranted = totalCount > 0 && grantedCount == totalCount;

    return Container(
      key: const Key('perm_center_overview_card'),
      decoration: scoutSurfaceDecoration(context, radius: 20),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(
            Icons.phonelink_setup_outlined,
            color: scoutAccent,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${registry.manufacturer} · ${registry.model}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${l10n.tr('scout_perm_platform_os', {
                        'platform': registry.platform.toUpperCase(),
                        'os': registry.osVersion,
                      })}${registry.isSamsungOneUi ? ' · Samsung One UI' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          BirdStatusPill(
            label: l10n.tr('scout_perm_ready_ratio', {
              'granted': grantedCount,
              'total': totalCount,
            }),
            dotColor: allGranted ? sageAccent : scoutAccent,
            tabular: true,
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 8, top: 2),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary(context),
        ),
      ),
    );
  }

  Widget _buildTierCard(
    BuildContext context, {
    required DeviceControlProvider provider,
    required List<PermissionEntry> entries,
    required AppLocalizations l10n,
    required Color scoutAccent,
    required Color sageAccent,
  }) {
    return Container(
      decoration: scoutSurfaceDecoration(context, radius: 20),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            _permissionRow(
              context,
              provider: provider,
              entry: entries[i],
              l10n: l10n,
              scoutAccent: scoutAccent,
              sageAccent: sageAccent,
            ),
            if (i < entries.length - 1)
              Divider(
                height: 0.5,
                thickness: 0.5,
                color: AppColors.hairline(context),
              ),
          ],
        ],
      ),
    );
  }

  Widget _permissionRow(
    BuildContext context, {
    required DeviceControlProvider provider,
    required PermissionEntry entry,
    required AppLocalizations l10n,
    required Color scoutAccent,
    required Color sageAccent,
  }) {
    final Color dotColor;
    final String statusLabel;
    switch (entry.status) {
      case PermissionStatus.granted:
        dotColor = sageAccent;
        statusLabel = l10n.tr('scout_perm_granted');
      case PermissionStatus.revoked:
        dotColor = AppColors.rooAdaptive(context);
        statusLabel = l10n.tr('scout_perm_revoked');
      case PermissionStatus.denied:
        dotColor = AppColors.twillAdaptive(context);
        statusLabel = l10n.tr('scout_perm_not_granted');
      case PermissionStatus.restricted:
        dotColor = AppColors.rooAdaptive(context);
        statusLabel = l10n.tr('scout_perm_restricted');
      case PermissionStatus.unavailable:
        dotColor = AppColors.textMuted(context);
        statusLabel = l10n.tr('scout_perm_unavailable');
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                scoutPermissionIcon(entry.kind),
                size: 20,
                color: entry.isGranted
                    ? sageAccent
                    : AppColors.textSecondary(context),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  entry.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              BirdStatusPill(
                label: statusLabel,
                dotColor: dotColor,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.rationale,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  l10n.tr('scout_perm_how_to_enable', {
                    'instructions': entry.enableInstructions,
                  }),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                if (entry.affectsFeatures.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: entry.affectsFeatures
                        .map(
                          (f) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.subtleFill(context),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              f,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: AppColors.textSecondary(context),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
                if (!entry.isGranted && entry.canOpenSettings) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      icon: const Icon(Icons.settings_outlined, size: 15),
                      label: Text(
                        l10n.tr('scout_perm_open_os_settings'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        backgroundColor: scoutAccent.withValues(alpha: 0.12),
                        foregroundColor: scoutAccent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      onPressed: () async {
                        await provider.openPermissionSettings(entry.kind);
                        await provider.refreshCapabilities();
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOemGuardCard(
    BuildContext context, {
    required OemHardeningProvider oemProvider,
    required AppLocalizations l10n,
    required Color scoutAccent,
    required Color sageAccent,
  }) {
    final isProtected = oemProvider.isProtected;
    final status = oemProvider.status;
    return Container(
      decoration: scoutSurfaceDecoration(context, radius: 20),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: SanctuaryHairlineRow(
        rowKey: const Key('perm_center_oem_guard_row'),
        icon: Icons.battery_saver_outlined,
        iconColor: scoutAccent,
        title: l10n.tr('scout_perm_battery_guard_title', {
          'brand': status.brandDisplayName,
        }),
        subtitle: l10n.tr('house_scout_oem_guard_sub'),
        showDivider: false,
        trailing: BirdStatusPill(
          label: isProtected
              ? l10n.tr('scout_perm_battery_guard_protected')
              : l10n.tr('scout_perm_battery_guard_needed'),
          dotColor: isProtected
              ? sageAccent
              : AppColors.twillAdaptive(context),
        ),
        onTap: () => OemHardeningSheet.show(context),
      ),
    );
  }

  Widget _buildBackupCard(
    BuildContext context, {
    required StorageService storage,
    required AppLocalizations l10n,
    required Color scoutAccent,
  }) {
    final counts = storage.collectLocalRecordCounts();
    final total = counts.values.fold<int>(0, (sum, v) => sum + v);

    return Container(
      key: const Key('perm_center_backup_card'),
      decoration: scoutSurfaceDecoration(context, radius: 20),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 20,
                color: scoutAccent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.tr('scout_backup_card_title'),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ),
              BirdStatusPill(
                label: l10n.tr('scout_backup_record_count', {'count': total}),
                dotColor: scoutAccent,
                tabular: true,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.tr('scout_backup_card_sub'),
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary(context),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  key: const Key('perm_center_export_json_btn'),
                  onPressed: () =>
                      showOfflineBackupExportSheet(context, storage),
                  style: TextButton.styleFrom(
                    backgroundColor: scoutAccent.withValues(alpha: 0.12),
                    foregroundColor: scoutAccent,
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(Icons.file_download_outlined, size: 16),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.tr('scout_backup_export_btn'),
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextButton.icon(
                  key: const Key('perm_center_restore_json_btn'),
                  onPressed: () =>
                      showOfflineBackupRestorePreviewSheet(context, storage),
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.subtleFill(context),
                    foregroundColor: AppColors.textPrimary(context),
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(Icons.restore_page_outlined, size: 16),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.tr('scout_backup_restore_btn'),
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
