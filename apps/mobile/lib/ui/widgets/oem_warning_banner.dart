import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/oem_hardening_provider.dart';
import '../screens/scout/scout_sanctuary_shared.dart';
import 'oem_hardening_sheet.dart';

class OemWarningBanner extends StatelessWidget {
  const OemWarningBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<OemHardeningProvider>(
      builder: (context, provider, _) {
        if (!provider.shouldShowWarningBanner) {
          return const SizedBox.shrink();
        }

        final l10n = context.l10n;
        final status = provider.status;
        final terracotta = AppColors.rooAdaptive(context);
        final scoutAccent = AppColors.scoutAdaptive(context);

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: scoutSurfaceDecoration(context, radius: 18),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: terracotta,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.tr('oem_battery_alert_title', {
                        'brand': status.brandDisplayName,
                      }),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      l10n.tr('oem_battery_alert_sub'),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => OemHardeningSheet.show(context),
                style: TextButton.styleFrom(
                  backgroundColor: scoutAccent.withValues(alpha: 0.14),
                  foregroundColor: scoutAccent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: Text(
                  l10n.tr('oem_protect_btn'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: AppColors.textSecondary(context),
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: () => provider.dismissWarningBanner(),
              ),
            ],
          ),
        );
      },
    );
  }
}
