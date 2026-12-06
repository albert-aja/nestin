import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_restriction.dart';
import '../../../providers/device_control_provider.dart';

/// Calm, borderless neutral charcoal sanctuary modal (`#1C1C1F` on `#101012` backdrop)
/// displaying Roo Digital Discipline's resolved intervention with Roo companion sprite,
/// crisp live context, a single Roo Clean Coral `Back to Focus` primary pill, and
/// quiet borderless ghost actions (`Go to Home Screen` / `Pause 5 min`).
class WellbeingInterventionDialog {
  static Future<void> show(
    BuildContext context,
    DeviceControlProvider provider,
    RestrictionDecision decision,
  ) {
    final l10n = context.l10n;
    final winner = decision.winningRule;
    final isStrict = decision.effectiveStrength == RestrictionStrength.strict;
    final hasAppFast = decision.activeRules.any(
      (r) => r.sourceType == RestrictionSourceType.appFast,
    );

    return showDialog<void>(
      context: context,
      barrierColor: AppColors.bedsideBg.withValues(alpha: 0.86),
      barrierDismissible: !isStrict,
      builder: (ctx) {
        return Dialog(
          backgroundColor: AppColors.darkSheet,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/mascots/sprites/roo/planning.png',
                    width: 68,
                    height: 68,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.shield_moon_rounded,
                      color: AppColors.rooLight,
                      size: 44,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.tr('roo_shield_app_paused', {
                      'app': decision.appName,
                    }),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    winner?.title ?? l10n.tr('roo_intervention_active'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.rooLight,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    decision.explanation,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.darkTextSecondary,
                    ),
                  ),
                  if (winner?.motivation != null &&
                      winner!.motivation!.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.darkHairline,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '“${winner.motivation!}”',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontStyle: FontStyle.italic,
                          color: AppColors.darkTextPrimary,
                        ),
                      ),
                    ),
                  ],
                  if (decision.canProceedAnyway && hasAppFast) ...[
                    const SizedBox(height: 12),
                    Text(
                      l10n.tr('roo_shield_app_fast_fail_warn'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.rooLight,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton(
                      key: const Key('shield_back_to_focus_btn'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.rooLight,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(
                        l10n.tr('roo_shield_back_to_focus'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    height: 40,
                    child: TextButton(
                      key: const Key('shield_go_home_btn'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.darkTextPrimary,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(
                        l10n.tr('roo_shield_go_home'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  if (decision.canProceedAnyway)
                    SizedBox(
                      width: double.infinity,
                      height: 38,
                      child: TextButton(
                        key: const Key('shield_pause_5m_btn'),
                        style: TextButton.styleFrom(
                          foregroundColor: hasAppFast
                              ? AppColors.rooLight
                              : AppColors.darkTextMuted,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () {
                          provider.recordReminderContinueAnyway(
                            decision.packageName,
                          );
                          Navigator.of(ctx).pop();
                        },
                        child: Text(
                          l10n.tr('roo_shield_pause_5_min'),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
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
}
