import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/oem_hardening_data.dart';
import '../../providers/oem_hardening_provider.dart';
import '../screens/nest/bird_house_shared.dart';
import '../screens/scout/scout_sanctuary_shared.dart';

class OemHardeningSheet extends StatelessWidget {
  const OemHardeningSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const OemHardeningSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<OemHardeningProvider>(
      builder: (context, provider, _) {
        final l10n = context.l10n;
        final status = provider.status;
        final config = provider.config;
        final isProtected = provider.isProtected;
        final scoutAccent = AppColors.scoutAdaptive(context);
        final sageAccent = AppColors.sageAdaptive(context);
        final terracottaAccent = AppColors.rooAdaptive(context);
        final ochreAccent = AppColors.twillAdaptive(context);

        return Container(
          decoration: BoxDecoration(
            color: AppColors.sheetSurface(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            top: 14,
            left: 20,
            right: 20,
            bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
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
                const SizedBox(height: 16),

                Row(
                  children: [
                    Icon(
                      isProtected
                          ? Icons.verified_user_outlined
                          : Icons.shield_outlined,
                      color: isProtected ? sageAccent : scoutAccent,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            status.brandDisplayName,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                          Text(
                            status.model.isNotEmpty
                                ? '${status.model} · Android ${status.sdkInt >= 34 ? '14+' : status.sdkInt}'
                                : l10n.tr('oem_bg_hardening_sub'),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary(context),
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        color: AppColors.textSecondary(context),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Calm borderless risk & status card (no harsh red/green box border)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.recessedSurface(context),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BirdStatusPill(
                        label: isProtected
                            ? l10n.tr('oem_protected_title')
                            : status.riskLabel,
                        dotColor: isProtected ? sageAccent : terracottaAccent,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isProtected
                            ? l10n.tr('oem_protected_sub')
                            : l10n.tr('oem_unprotected_sub'),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                Text(
                  l10n.tr('oem_recommended_steps'),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 10),

                ...status.guidanceSteps.map(
                  (step) => _buildStepCard(
                    context: context,
                    provider: provider,
                    step: step,
                    l10n: l10n,
                    isBatteryIgnored: status.isIgnoringBatteryOptimizations,
                    isKeepAliveEnabled: config.keepAliveEnabledByUser,
                    scoutAccent: scoutAccent,
                    sageAccent: sageAccent,
                    ochreAccent: ochreAccent,
                  ),
                ),

                const SizedBox(height: 4),

                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: scoutSurfaceDecoration(context, radius: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.tips_and_updates_outlined,
                            size: 16,
                            color: ochreAccent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.tr('oem_pro_tips_title', {
                                'brand': status.brandDisplayName,
                              }),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _getBrandProTips(l10n, status.oemBrand),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary(context),
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () {
                      provider.refreshStatus();
                      Navigator.of(context).pop();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: scoutAccent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: Text(
                      l10n.tr('oem_done_verify'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStepCard({
    required BuildContext context,
    required OemHardeningProvider provider,
    required OemInstructionStep step,
    required AppLocalizations l10n,
    required bool isBatteryIgnored,
    required bool isKeepAliveEnabled,
    required Color scoutAccent,
    required Color sageAccent,
    required Color ochreAccent,
  }) {
    final isBatteryStep = step.actionType == 'battery_opt';
    final isAutostartStep = step.actionType == 'autostart';
    final isKeepAliveStep = step.actionType == 'keep_alive';

    final isStepDone = (isBatteryStep && isBatteryIgnored) ||
        (isKeepAliveStep && isKeepAliveEnabled);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: scoutSurfaceDecoration(context, radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isStepDone
                      ? sageAccent.withValues(alpha: 0.16)
                      : scoutAccent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: isStepDone
                    ? Icon(Icons.check_rounded, size: 15, color: sageAccent)
                    : Text(
                        '${step.stepNumber}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: scoutAccent,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  step.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ),
              if (isStepDone)
                BirdStatusPill(
                  label: l10n.tr('oem_enabled_badge'),
                  dotColor: sageAccent,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: Text(
              step.description,
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary(context),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: isKeepAliveStep
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              step.actionLabel,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                          ),
                          scoutSwitch(
                            context: context,
                            value: isKeepAliveEnabled,
                            onChanged: (val) =>
                                provider.toggleKeepAliveService(val),
                          ),
                        ],
                      ),
                      if (provider.quickSettingsTileStatus.supported) ...[
                        const SizedBox(height: 6),
                        if (provider.quickSettingsTileStatus.canRequestAdd &&
                            !provider.quickSettingsTileStatus.isTileAdded)
                          TextButton.icon(
                            onPressed: () => provider.pinQuickSettingsTile(),
                            icon: const Icon(
                              Icons.dashboard_customize_outlined,
                              size: 15,
                            ),
                            label: Text(
                              l10n.tr('oem_pin_qs_tile'),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              backgroundColor:
                                  scoutAccent.withValues(alpha: 0.12),
                              foregroundColor: scoutAccent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              minimumSize: const Size(0, 34),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          )
                        else
                          Text(
                            provider.quickSettingsTileStatus.isTileAdded
                                ? l10n.tr('oem_qs_tile_active')
                                : l10n.tr('oem_qs_tile_tip'),
                            style: TextStyle(
                              fontSize: 11.5,
                              color:
                                  provider.quickSettingsTileStatus.isTileAdded
                                      ? sageAccent
                                      : AppColors.textSecondary(context),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ],
                  )
                : TextButton.icon(
                    onPressed: () {
                      if (isBatteryStep) {
                        provider.requestDisableBatteryOptimization();
                      } else if (isAutostartStep) {
                        provider.openAutostartSettings();
                      }
                    },
                    icon: Icon(
                      isBatteryStep
                          ? Icons.battery_saver_outlined
                          : Icons.open_in_new_rounded,
                      size: 15,
                    ),
                    label: Text(
                      step.actionLabel,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: scoutAccent.withValues(alpha: 0.12),
                      foregroundColor: scoutAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  String _getBrandProTips(AppLocalizations l10n, OemBrand brand) {
    switch (brand) {
      case OemBrand.xiaomi:
        return l10n.tr('oem_tips_xiaomi');
      case OemBrand.samsung:
        return l10n.tr('oem_tips_samsung');
      case OemBrand.huawei:
        return l10n.tr('oem_tips_huawei');
      case OemBrand.oppo:
        return l10n.tr('oem_tips_oppo');
      case OemBrand.vivo:
        return l10n.tr('oem_tips_vivo');
      default:
        return l10n.tr('oem_tips_default');
    }
  }
}
