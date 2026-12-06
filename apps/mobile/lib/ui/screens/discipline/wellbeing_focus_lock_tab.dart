import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_restriction.dart';
import '../../../providers/device_control_provider.dart';
import '../../../providers/timer_provider.dart';
import '../../widgets/sanctuary_roo_controls.dart';
import 'wellbeing_app_picker_sheet.dart';
import 'wellbeing_intervention_dialog.dart';

/// Roo Digital Discipline -> Open-Canvas Focus Lock view owning distraction locks
/// for Roo's Pomodoro timer and standalone focus sessions.
class WellbeingFocusLockTab extends StatelessWidget {
  const WellbeingFocusLockTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.watch<DeviceControlProvider>();
    TimerProvider? timerProvider;
    try {
      timerProvider = Provider.of<TimerProvider>(context);
    } catch (_) {
      timerProvider = null;
    }

    final session = provider.activeFocusSession;
    final config = provider.focusLockConfig;
    final now = DateTime.now();
    final coral = AppColors.rooAdaptive(context);

    return ColoredBox(
      color: AppColors.openCanvas(context),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          if (session != null) ...[
            _buildActiveSessionStrip(context, provider, session, now),
            const OpenCanvasHairline(),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.tr('focus_lock_roo_pomodoro_sync'),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            l10n.tr('roo_evaluates_and_enforces_focus_lock'),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (timerProvider != null)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: coral,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                        onPressed: () {
                          if (!timerProvider!.isPomodoroRunning) {
                            timerProvider.startPomodoro();
                          } else {
                            timerProvider.resetPomodoro();
                          }
                        },
                        child: Text(
                          timerProvider.isPomodoroRunning
                              ? l10n.tr('stop')
                              : l10n.tr('start_focus'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    else if (session == null)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: coral,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                        onPressed: () => provider.activateFocusLockSession(
                          source: 'roo_manual',
                          taskLabel: l10n.tr('focus_lock'),
                          duration: const Duration(minutes: 25),
                        ),
                        child: Text(
                          l10n.tr('start_25m_focus_lock'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                if (timerProvider != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${timerProvider.pomodoroTaskLabel} · ${timerProvider.formattedPomodoroRemaining()}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: timerProvider.isPomodoroRunning
                          ? coral
                          : AppColors.textMuted(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const OpenCanvasHairline(),
          _buildSwitchRow(
            context,
            title: l10n.tr('auto_activate_on_roo_pomodoro'),
            subtitle: l10n.tr('automatically_locks_distracting_apps_during_work'),
            value: config.enabled,
            onChanged: (v) => provider.updateFocusLockConfig(
              config.copyWith(enabled: v),
            ),
          ),
          const OpenCanvasHairline(),
          _buildSwitchRow(
            context,
            title: l10n.tr('keep_restrictions_during_breaks'),
            subtitle: l10n.tr('when_off_focus_lock_relaxes_during'),
            value: config.restrictDuringBreaks,
            onChanged: (v) => provider.updateFocusLockConfig(
              config.copyWith(restrictDuringBreaks: v),
            ),
          ),
          const OpenCanvasHairline(),
          _buildSwitchRow(
            context,
            title: l10n.tr('allow_manual_early_end'),
            subtitle: l10n.tr('emergency_calls_and_essential_os_apps'),
            value: config.allowManualEnd,
            onChanged: (v) => provider.updateFocusLockConfig(
              config.copyWith(allowManualEnd: v),
            ),
          ),
          const OpenCanvasHairline(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.tr('enforcement_level'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ),
                _buildInlineModeOption(
                  context,
                  label: l10n.tr('reminder'),
                  selected:
                      config.enforcementMode == RestrictionEnforcementMode.reminder,
                  onTap: () => provider.updateFocusLockConfig(
                    config.copyWith(
                      enforcementMode: RestrictionEnforcementMode.reminder,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _buildInlineModeOption(
                  context,
                  label: l10n.tr('strict'),
                  selected:
                      config.enforcementMode == RestrictionEnforcementMode.strict,
                  onTap: () => provider.updateFocusLockConfig(
                    config.copyWith(
                      enforcementMode: RestrictionEnforcementMode.strict,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const OpenCanvasHairline(),
          InkWell(
            onTap: () async {
              final picked = await WellbeingAppPickerSheet.pickApps(
                context,
                initialSelected: config.restrictedPackages.toSet(),
                initialNames: config.restrictedAppNames,
                title: l10n.tr('apps_to_restrict_in_focus_lock'),
              );
              if (picked != null) {
                await provider.updateFocusLockConfig(
                  config.copyWith(
                    restrictedPackages: picked.keys.toList(),
                    restrictedAppNames: picked,
                  ),
                );
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tr('distracting_apps', {
                            'config_length': config.restrictedPackages.length,
                          }),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          config.restrictedPackages.isEmpty
                              ? l10n.tr('off')
                              : config.restrictedPackages
                                  .map((p) => config.restrictedAppNames[p] ?? p)
                                  .join(', '),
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
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textMuted(context),
                  ),
                ],
              ),
            ),
          ),
          const OpenCanvasHairline(),
          InkWell(
            onTap: () async {
              final picked = await WellbeingAppPickerSheet.pickApps(
                context,
                initialSelected: config.allowedPackages.toSet(),
                title: l10n.tr('allow_during_focus_lock'),
              );
              if (picked != null) {
                await provider.updateFocusLockConfig(
                  config.copyWith(
                    allowedPackages: picked.keys.toList(),
                  ),
                );
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tr('allowed_focus_exceptions', {
                            'config_length': config.allowedPackages.length,
                          }),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          config.allowedPackages.isEmpty
                              ? l10n.tr(
                                  'none_added_emergency_system_dialers_always',
                                )
                              : config.allowedPackages
                                  .map(provider.displayNameForPackage)
                                  .join(', '),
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
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textMuted(context),
                  ),
                ],
              ),
            ),
          ),
          const OpenCanvasHairline(),
        ],
      ),
    );
  }

  Widget _buildSwitchRow(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          OpenCanvasRooSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _buildInlineModeOption(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final coral = AppColors.rooAdaptive(context);
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? coral.withValues(alpha: 0.12)
              : AppColors.inactiveIconFill(context),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? coral : AppColors.textSecondary(context),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveSessionStrip(
    BuildContext context,
    DeviceControlProvider provider,
    FocusLockSession session,
    DateTime now,
  ) {
    final l10n = context.l10n;
    final coral = AppColors.rooAdaptive(context);
    final restrictingNow = session.isRestrictingPhaseNow(now);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: restrictingNow ? coral : AppColors.sageAdaptive(context),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${session.taskLabel} · ${session.phase.toUpperCase()}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ),
              Text(
                DateFormat.Hm().format(session.expectedEndAt),
                style: TextStyle(
                  fontSize: 12,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: AppColors.textSecondary(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            restrictingNow
                ? l10n.tr('active_apps_guarded', {
                    'session_label': session.enforcementMode.label,
                    'session_length': session.restrictedPackages.length,
                  })
                : l10n.tr('break_relaxation_active_temporary_focus_lock', {
                    'session_phase': session.phase,
                  }),
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary(context),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (session.restrictedPackages.isNotEmpty)
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () async {
                    final pkg = session.restrictedPackages.first;
                    final decision =
                        await provider.evaluateAndRecordLaunchAttempt(pkg);
                    if (!context.mounted) return;
                    await WellbeingInterventionDialog.show(
                      context,
                      provider,
                      decision,
                    );
                  },
                  child: Text(
                    l10n.tr('inspect_test'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ),
              if (session.allowManualEnd) ...[
                const SizedBox(width: 8),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () =>
                      provider.endFocusLockSession(reason: 'manual_end'),
                  child: Text(
                    l10n.tr('end_focus_lock'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: coral,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
