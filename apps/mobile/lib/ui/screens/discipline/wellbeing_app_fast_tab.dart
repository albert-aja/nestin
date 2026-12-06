import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_restriction.dart';
import '../../../providers/device_control_provider.dart';
import '../../widgets/sanctuary_roo_controls.dart';
import 'wellbeing_app_picker_sheet.dart';
import 'wellbeing_intervention_dialog.dart';

/// Roo Digital Discipline -> Open-Canvas App Fast view for multi-day app avoidance.
class WellbeingAppFastTab extends StatelessWidget {
  final bool showHeaderAddAction;

  const WellbeingAppFastTab({
    super.key,
    this.showHeaderAddAction = true,
  });

  static Future<void> showCommitmentEditor(
    BuildContext context,
    DeviceControlProvider provider, {
    AppFastCommitment? existing,
  }) =>
      _showCommitmentEditorImpl(context, provider, existing: existing);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.watch<DeviceControlProvider>();
    final now = DateTime.now();
    final coral = AppColors.rooAdaptive(context);

    final active = provider.appFastByStatus(AppFastStatus.active, now: now);
    final scheduled = provider.appFastByStatus(
      AppFastStatus.scheduled,
      now: now,
    );
    final history = [
      ...provider.appFastByStatus(AppFastStatus.completed, now: now),
      ...provider.appFastByStatus(AppFastStatus.cancelled, now: now),
      ...provider.appFastByStatus(AppFastStatus.failed, now: now),
    ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    return ColoredBox(
      color: AppColors.openCanvas(context),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.tr('app_fast_commitments'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.tr('step_away_from_selected_apps_for'),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
                if (showHeaderAddAction)
                  TextButton.icon(
                    key: const Key('create_app_fast_btn'),
                    style: TextButton.styleFrom(foregroundColor: coral),
                    onPressed: () =>
                        showCommitmentEditor(context, provider),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(
                      l10n.tr('new_fast'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const OpenCanvasHairline(),
          if (active.isEmpty && scheduled.isEmpty && history.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: Column(
                children: [
                  Text(
                    l10n.tr('no_app_fast_commitments_yet'),
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.tr('tap_new_fast_to_avoid_distracting'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
          if (active.isNotEmpty) ...[
            const SizedBox(height: 16),
            _sectionHeader(
              context,
              l10n.tr('active_3', {'active_length': active.length}),
            ),
            ...active.map(
              (c) => _buildCommitmentRow(
                context,
                provider,
                c,
                AppFastStatus.active,
                now,
              ),
            ),
          ],
          if (scheduled.isNotEmpty) ...[
            const SizedBox(height: 16),
            _sectionHeader(
              context,
              l10n.tr('scheduled', {'scheduled_length': scheduled.length}),
            ),
            ...scheduled.map(
              (c) => _buildCommitmentRow(
                context,
                provider,
                c,
                AppFastStatus.scheduled,
                now,
              ),
            ),
          ],
          if (history.isNotEmpty) ...[
            const SizedBox(height: 16),
            _sectionHeader(
              context,
              l10n.tr('completed_cancelled', {'history_length': history.length}),
            ),
            ...history.map(
              (c) => _buildCommitmentRow(
                context,
                provider,
                c,
                c.resolvedStatusAt(now),
                now,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.textMuted(context),
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildCommitmentRow(
    BuildContext context,
    DeviceControlProvider provider,
    AppFastCommitment c,
    AppFastStatus status,
    DateTime now,
  ) {
    final l10n = context.l10n;
    final coral = AppColors.rooAdaptive(context);
    final sage = AppColors.sageAdaptive(context);
    final statusColor = switch (status) {
      AppFastStatus.active => coral,
      AppFastStatus.scheduled => AppColors.textSecondary(context),
      AppFastStatus.completed => sage,
      AppFastStatus.cancelled => AppColors.textMuted(context),
      AppFastStatus.failed => coral,
    };
    final remaining = c.remainingDurationAt(now);
    final remLabel = remaining.inDays > 0
        ? '${remaining.inDays}d ${remaining.inHours % 24}h'
        : '${remaining.inHours}h ${remaining.inMinutes % 60}m';

    final appsLine = c.targetPackages.map((pkg) {
      final installed = provider.isPackageInstalled(pkg);
      final name = c.displayNameForPackage(pkg);
      return installed ? name : '$name (${l10n.tr('off')})';
    }).join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      c.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                  ),
                  Text(
                    status == AppFastStatus.active
                        ? c.mode.label
                        : status == AppFastStatus.failed
                            ? l10n.tr('status_failed').toUpperCase()
                            : status.name.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                '${DateFormat.MMMd().format(c.startAt)} – ${DateFormat.MMMd().format(c.endAt)}'
                '${status == AppFastStatus.active ? ' · $remLabel' : ''}'
                '${appsLine.isNotEmpty ? ' · $appsLine' : ''}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary(context),
                ),
              ),
              if (status == AppFastStatus.failed) ...[
                const SizedBox(height: 6),
                Text(
                  _formatFailureReason(l10n, c.failureReason),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: coral,
                  ),
                ),
              ],
              if (status == AppFastStatus.active) ...[
                const SizedBox(height: 8),
                OpenCanvasSlimProgressBar(
                  progress: c.progressRatioAt(now),
                  height: 3,
                  activeColor: sage,
                ),
              ],
              if (c.motivation != null && c.motivation!.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  '“${c.motivation!}”',
                  style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: AppColors.textSecondary(context),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  if (status == AppFastStatus.active &&
                      c.targetPackages.isNotEmpty)
                    _buildQuietAction(
                      context,
                      label: l10n.tr('test_intervention'),
                      onTap: () async {
                        final decision =
                            await provider.evaluateAndRecordLaunchAttempt(
                          c.targetPackages.first,
                          appName: c.displayNameForPackage(
                            c.targetPackages.first,
                          ),
                        );
                        if (!context.mounted) return;
                        await WellbeingInterventionDialog.show(
                          context,
                          provider,
                          decision,
                        );
                      },
                    ),
                  if (status == AppFastStatus.active ||
                      status == AppFastStatus.scheduled) ...[
                    _buildQuietAction(
                      context,
                      label: l10n.tr('edit'),
                      onTap: () =>
                          showCommitmentEditor(context, provider, existing: c),
                    ),
                    _buildQuietAction(
                      context,
                      label: l10n.tr('end_fast'),
                      color: coral,
                      onTap: () => provider.cancelAppFastCommitment(c.id),
                    ),
                  ] else
                    _buildQuietAction(
                      context,
                      label: l10n.tr('remove_record'),
                      onTap: () => provider.deleteAppFastCommitment(c.id),
                    ),
                ],
              ),
            ],
          ),
        ),
        const OpenCanvasHairline(),
      ],
    );
  }

  Widget _buildQuietAction(
    BuildContext context, {
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: color ?? AppColors.textSecondary(context),
          ),
        ),
      ),
    );
  }

  String _formatFailureReason(AppLocalizations l10n, String? reason) {
    switch (reason) {
      case 'lock_bypassed_continue_anyway':
        return l10n.tr('app_fast_failed_bypassed_continue');
      case 'lock_bypassed_shield_grace':
        return l10n.tr('app_fast_failed_shield_grace');
      case 'usage_detected_during_fast':
        return l10n.tr('app_fast_failed_usage_detected');
      default:
        return l10n.tr('app_fast_failed_default');
    }
  }
}

Future<void> _showCommitmentEditorImpl(
  BuildContext context,
  DeviceControlProvider provider, {
  AppFastCommitment? existing,
}) async {
  final l10n = context.l10n;
  final titleCtrl = TextEditingController(
    text: existing?.title ?? 'Social Media Detox',
  );
  final motivationCtrl = TextEditingController(
    text: existing?.motivation ?? '',
  );
  final messageCtrl = TextEditingController(
    text: existing?.interventionMessage ?? '',
  );

  var selectedApps = <String, String>{
    if (existing != null)
      for (final pkg in existing.targetPackages)
        pkg: existing.displayNameForPackage(pkg)
    else
      'com.instagram.android': 'Instagram',
  };
  var startAt = existing?.startAt ?? DateTime.now();
  var endAt =
      existing?.endAt ?? DateTime.now().add(const Duration(days: 30));
  var mode = existing?.mode ?? RestrictionEnforcementMode.reminder;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.sheetSurface(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (context, setModalState) {
        final coral = AppColors.rooAdaptive(context);
        final strictSupport = provider.supportLevelForStrength(
          RestrictionStrength.strict,
        );
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            20 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        existing == null
                            ? l10n.tr('new_app_fast_commitment')
                            : l10n.tr('edit_commitment'),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: selectedApps.isEmpty
                          ? null
                          : () async {
                              final title = titleCtrl.text.trim().isEmpty
                                  ? l10n.tr('app_fast')
                                  : titleCtrl.text.trim();
                              final item = AppFastCommitment(
                                id: existing?.id,
                                title: title,
                                targetPackages: selectedApps.keys.toList(),
                                targetAppNames: selectedApps,
                                startAt: startAt,
                                endAt: endAt,
                                mode: mode,
                                motivation: motivationCtrl.text.trim().isEmpty
                                    ? null
                                    : motivationCtrl.text.trim(),
                                interventionMessage:
                                    messageCtrl.text.trim().isEmpty
                                        ? null
                                        : messageCtrl.text.trim(),
                              );
                              if (existing == null) {
                                await provider.createAppFastCommitment(item);
                              } else {
                                await provider.updateAppFastCommitment(item);
                              }
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                      child: Text(
                        l10n.tr('save'),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: coral,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.tr('commitment_name'),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.tr('apps_to_avoid'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ...selectedApps.entries.map(
                      (e) => InputChip(
                        label: Text(e.value),
                        onDeleted: () {
                          setModalState(() {
                            selectedApps.remove(e.key);
                          });
                        },
                      ),
                    ),
                    ActionChip(
                      avatar: Icon(Icons.add, size: 16, color: coral),
                      label: Text(l10n.tr('add_app')),
                      onPressed: () async {
                        final picked = await WellbeingAppPickerSheet.pickApps(
                          context,
                          initialSelected: selectedApps.keys.toSet(),
                          initialNames: selectedApps,
                          title: l10n.tr('apps_for_app_fast'),
                        );
                        if (picked != null) {
                          setModalState(() {
                            selectedApps = picked;
                          });
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.tr('commitment_duration'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [7, 14, 30, 90].map((days) {
                    return ChoiceChip(
                      label: Text('$days ${l10n.tr('days_d')}'),
                      selected: endAt.difference(startAt).inDays == days,
                      onSelected: (_) {
                        setModalState(() {
                          endAt = startAt.add(Duration(days: days));
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final d = await showDatePicker(
                            context: context,
                            initialDate: startAt,
                            firstDate:
                                DateTime.now().subtract(const Duration(days: 1)),
                            lastDate:
                                DateTime.now().add(const Duration(days: 365)),
                          );
                          if (d != null) {
                            setModalState(() {
                              startAt = DateTime(
                                d.year,
                                d.month,
                                d.day,
                                startAt.hour,
                                startAt.minute,
                              );
                              if (!endAt.isAfter(startAt)) {
                                endAt = startAt.add(const Duration(days: 7));
                              }
                            });
                          }
                        },
                        child: Text(
                          DateFormat.yMMMd().format(startAt),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final d = await showDatePicker(
                            context: context,
                            initialDate: endAt,
                            firstDate: startAt.add(const Duration(days: 1)),
                            lastDate:
                                DateTime.now().add(const Duration(days: 730)),
                          );
                          if (d != null) {
                            setModalState(() {
                              endAt = DateTime(
                                d.year,
                                d.month,
                                d.day,
                                23,
                                59,
                                59,
                              );
                            });
                          }
                        },
                        child: Text(
                          DateFormat.yMMMd().format(endAt),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.tr('intervention_mode'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentedButton<RestrictionEnforcementMode>(
                  segments: [
                    ButtonSegment(
                      value: RestrictionEnforcementMode.reminder,
                      label: Text(l10n.tr('reminder')),
                    ),
                    ButtonSegment(
                      value: RestrictionEnforcementMode.strict,
                      label: Text(l10n.tr('strict')),
                    ),
                  ],
                  selected: {mode},
                  onSelectionChanged: (s) {
                    setModalState(() => mode = s.first);
                  },
                ),
                if (mode == RestrictionEnforcementMode.strict &&
                    strictSupport != PlatformSupportLevel.supported) ...[
                  const SizedBox(height: 6),
                  Text(
                    strictSupport ==
                            PlatformSupportLevel.supportedWithPermission
                        ? l10n.tr('strict_mode_requires_app_shield')
                        : l10n.tr('strict_mode_simulated_reminder'),
                    style: TextStyle(
                      fontSize: 11,
                      color: coral,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: motivationCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: l10n.tr('personal_motivation_optional'),
                    hintText: l10n.tr('i_want_to_reclaim_my_evenings'),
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
