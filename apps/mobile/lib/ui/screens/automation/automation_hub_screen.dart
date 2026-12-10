import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/automation_rule.dart';
import '../../../providers/automation_provider.dart';
import '../../../providers/device_control_provider.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../nest/bird_house_shared.dart';
import '../scout/scout_sanctuary_shared.dart';

/// Dock-free Alive Open-Canvas Sanctuary screen for Scout's cross-bird
/// Automation Rules, SharedSettingOwnership locks, and rollback history.
class AutomationHubScreen extends StatelessWidget {
  const AutomationHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final automation = context.watch<AutomationProvider>();
    final deviceControl = context.watch<DeviceControlProvider>();
    final pending = automation.pendingConfirmations;
    final ownership = automation.activeOwnership;
    final scoutAccent = AppColors.scoutAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);
    final ochreAccent = AppColors.twillAdaptive(context);
    final activeCount = automation.rules.where((r) => r.isEnabled).length;

    return Scaffold(
      key: const Key('automation_hub_screen'),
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
                  backButtonKey: const Key('automation_back_btn'),
                  title: l10n.tr('nestin_automation_engine'),
                  subtitle: l10n.tr('scout_auto_summary_active', {
                    'active': activeCount,
                    'total': automation.rules.length,
                  }),
                  actions: [
                    IconButton(
                      key: const Key('automation_header_add_btn'),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: l10n.tr('new_automation'),
                      icon: Icon(
                        Icons.add_circle_outline_rounded,
                        color: scoutAccent,
                      ),
                      onPressed: () => _showComposeAutomationSheet(
                        context,
                        automation,
                        deviceControl,
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                    children: [
                      // Concise active-rules summary strip
                      Container(
                        key: const Key('automation_summary_strip'),
                        decoration: scoutSurfaceDecoration(context, radius: 18),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  BirdStatusPill(
                                    label: l10n.tr('scout_auto_summary_active', {
                                      'active': activeCount,
                                      'total': automation.rules.length,
                                    }),
                                    dotColor: activeCount > 0
                                        ? sageAccent
                                        : AppColors.textMuted(context),
                                    tabular: true,
                                  ),
                                  BirdStatusPill(
                                    label: l10n.tr('scout_auto_locks_count', {
                                      'count': ownership.length,
                                    }),
                                    dotColor: ownership.isNotEmpty
                                        ? scoutAccent
                                        : AppColors.textMuted(context),
                                    tabular: true,
                                  ),
                                ],
                              ),
                              TextButton(
                                key: const Key('automation_new_rule_pill'),
                                onPressed: () => _showComposeAutomationSheet(
                                  context,
                                  automation,
                                  deviceControl,
                                ),
                                style: TextButton.styleFrom(
                                  backgroundColor:
                                      scoutAccent.withValues(alpha: 0.12),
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
                                  l10n.tr('new_rule'),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      if (pending.isNotEmpty) ...[
                        Text(
                          l10n.tr('pending_confirmations'),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: ochreAccent,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...pending.map(
                          (p) => Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration:
                                scoutSurfaceDecoration(context, radius: 20),
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        p.rule.name,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14.5,
                                          color: AppColors.textPrimary(context),
                                        ),
                                      ),
                                    ),
                                    BirdStatusPill(
                                      label: l10n.tr('scout_auto_confirm_first'),
                                      dotColor: ochreAccent,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  p.triggerReason,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton(
                                      onPressed: () =>
                                          automation.dismissPendingExecution(
                                        p.id,
                                      ),
                                      child: Text(l10n.tr('skip')),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: scoutAccent,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                      ),
                                      onPressed: () =>
                                          automation.confirmPendingExecution(
                                        p.id,
                                      ),
                                      child: Text(l10n.tr('confirm_run')),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],

                      if (ownership.isNotEmpty) ...[
                        Text(
                          l10n.tr('shared_setting_ownership_locks'),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration:
                              scoutSurfaceDecoration(context, radius: 20),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          child: Column(
                            children: [
                              for (var i = 0; i < ownership.entries.length; i++)
                                Builder(
                                  builder: (ctx) {
                                    final entry = ownership.entries.elementAt(i);
                                    final lock = entry.value;
                                    return SanctuaryHairlineRow(
                                      icon: Icons.lock_outline_rounded,
                                      iconColor: scoutAccent,
                                      title:
                                          '${lock.settingKey} · ${lock.ownerName}',
                                      subtitle: l10n.tr(
                                        'scout_auto_priority_short',
                                        {'priority': lock.priority},
                                      ),
                                      trailingTabular: true,
                                      showDivider:
                                          i < ownership.entries.length - 1,
                                      trailing: TextButton(
                                        onPressed: () =>
                                            automation.releaseOwnershipLock(
                                          entry.key,
                                        ),
                                        style: TextButton.styleFrom(
                                          backgroundColor: scoutAccent
                                              .withValues(alpha: 0.12),
                                          foregroundColor: scoutAccent,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                        ),
                                        child: Text(
                                          l10n.tr('release'),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                      ],

                      Text(
                        l10n.tr('automation_rules', {
                          'automation_length': automation.rules.length,
                        }),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15.5,
                          color: AppColors.textPrimary(context),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 10),

                      ...automation.rules.map(
                        (rule) => Container(
                          key: Key('automation_rule_${rule.id}'),
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration:
                              scoutSurfaceDecoration(context, radius: 20),
                          padding: const EdgeInsets.fromLTRB(14, 8, 12, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SanctuaryHairlineRow(
                                icon: Icons.auto_awesome_outlined,
                                iconColor: _familyColor(context, rule.familyOwner),
                                title: rule.name,
                                subtitle: rule.description.isNotEmpty
                                    ? rule.description
                                    : null,
                                showDivider: false,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 6),
                                trailing: scoutSwitch(
                                  context: context,
                                  value: rule.isEnabled,
                                  onChanged: (val) =>
                                      automation.toggleRule(rule.id, val),
                                ),
                              ),
                              const SizedBox(height: 4),
                              // Clear When [Trigger] -> Then [Action] flow pills
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  _FlowPill(
                                    prefix: l10n.tr('scout_auto_when_prefix'),
                                    label: rule.triggerType.label,
                                    color: scoutAccent,
                                  ),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 14,
                                    color: AppColors.textMuted(context),
                                  ),
                                  ...rule.actions.map(
                                    (a) => _FlowPill(
                                      prefix: l10n.tr('scout_auto_then_prefix'),
                                      label: a.type.label,
                                      color: sageAccent,
                                    ),
                                  ),
                                  ...rule.conditions.map(
                                    (c) => _NeutralChip(label: c.summary),
                                  ),
                                  _NeutralChip(
                                    label:
                                        '${rule.familyOwner.toUpperCase()} · P${rule.priority}',
                                    tabular: true,
                                  ),
                                  if (rule.requiresConfirmation)
                                    BirdStatusPill(
                                      label:
                                          l10n.tr('scout_auto_confirm_first'),
                                      dotColor: ochreAccent,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Divider(
                                height: 0.5,
                                thickness: 0.5,
                                color: AppColors.hairline(context),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    icon: const Icon(
                                      Icons.play_arrow_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      l10n.tr('run_now'),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    style: TextButton.styleFrom(
                                      foregroundColor: scoutAccent,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    onPressed: () async {
                                      final log =
                                          await automation.runRuleManually(
                                        rule.id,
                                      );
                                      if (!context.mounted || log == null) {
                                        return;
                                      }
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(content: Text(log.summary)),
                                      );
                                    },
                                  ),
                                  IconButton(
                                    tooltip: l10n.tr('delete_rule'),
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: AppColors.textSecondary(context),
                                    ),
                                    onPressed: () =>
                                        automation.deleteRule(rule.id),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),
                      Text(
                        l10n.tr('execution_rollback_history'),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15.5,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 10),

                      if (automation.logs.isEmpty)
                        Container(
                          decoration:
                              scoutSurfaceDecoration(context, radius: 20),
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            l10n.tr('no_automation_executions_logged_yet'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                        )
                      else
                        ...automation.logs.take(30).map((log) {
                          final dotColor = _statusColor(context, log.status);
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration:
                                scoutSurfaceDecoration(context, radius: 18),
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        log.ruleName,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13.5,
                                          color: AppColors.textPrimary(context),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    BirdStatusPill(
                                      label: _statusLabel(l10n, log.status),
                                      dotColor: dotColor,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${log.triggerReason} · ${DateFormat.yMMMd().add_Hm().format(log.timestamp)}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMuted(context),
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  log.summary,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ),
                                if (log.canRollback && !log.rolledBack) ...[
                                  const SizedBox(height: 6),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      icon: const Icon(
                                        Icons.undo_rounded,
                                        size: 16,
                                      ),
                                      label: Text(l10n.tr('rollback_mode')),
                                      style: TextButton.styleFrom(
                                        foregroundColor: scoutAccent,
                                      ),
                                      onPressed: () => automation
                                          .rollbackExecution(log.id),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }),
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

  Color _familyColor(BuildContext context, String familyOwner) {
    switch (familyOwner.toLowerCase()) {
      case 'roo':
        return AppColors.rooAdaptive(context);
      case 'seren':
        return AppColors.serenAdaptive(context);
      case 'pippin':
        return AppColors.pippinAdaptive(context);
      case 'twill':
        return AppColors.twillAdaptive(context);
      case 'echo':
        return AppColors.echoAdaptive(context);
      default:
        return AppColors.scoutAdaptive(context);
    }
  }

  Color _statusColor(BuildContext context, AutomationExecutionStatus status) {
    switch (status) {
      case AutomationExecutionStatus.succeeded:
        return AppColors.sageAdaptive(context);
      case AutomationExecutionStatus.partiallySucceeded:
      case AutomationExecutionStatus.pendingConfirmation:
        return AppColors.twillAdaptive(context);
      case AutomationExecutionStatus.blockedByConflict:
      case AutomationExecutionStatus.blockedByPermission:
      case AutomationExecutionStatus.failed:
        return AppColors.rooAdaptive(context);
      case AutomationExecutionStatus.skippedCondition:
      case AutomationExecutionStatus.unsupported:
      case AutomationExecutionStatus.rolledBack:
        return AppColors.scoutAdaptive(context);
    }
  }

  String _statusLabel(
    AppLocalizations l10n,
    AutomationExecutionStatus status,
  ) {
    switch (status) {
      case AutomationExecutionStatus.succeeded:
        return l10n.tr('scout_auto_status_succeeded');
      case AutomationExecutionStatus.partiallySucceeded:
        return l10n.tr('scout_auto_status_partial');
      case AutomationExecutionStatus.pendingConfirmation:
        return l10n.tr('scout_auto_status_pending');
      case AutomationExecutionStatus.blockedByConflict:
        return l10n.tr('scout_auto_status_conflict');
      case AutomationExecutionStatus.blockedByPermission:
        return l10n.tr('scout_auto_status_permission');
      case AutomationExecutionStatus.failed:
        return l10n.tr('scout_auto_status_failed');
      case AutomationExecutionStatus.skippedCondition:
        return l10n.tr('scout_auto_status_skipped');
      case AutomationExecutionStatus.unsupported:
        return l10n.tr('scout_auto_status_unsupported');
      case AutomationExecutionStatus.rolledBack:
        return l10n.tr('scout_auto_status_rolled_back');
    }
  }

  void _showComposeAutomationSheet(
    BuildContext context,
    AutomationProvider automation,
    DeviceControlProvider deviceControl,
  ) {
    final nameCtrl = TextEditingController();
    final placeOrTimeCtrl = TextEditingController(text: '22:00');
    final taskOrNotifCtrl = TextEditingController();
    var familyOwner = 'scout';
    var trigger = AutomationTriggerType.timeSchedule;
    var condition = AutomationConditionType.always;
    var actionType = AutomationActionType.activatePhoneMode;
    var selectedModeId = deviceControl.phoneModes.isNotEmpty
        ? deviceControl.phoneModes.first.id
        : 'mode_work';
    var priority = 60.0;
    var requiresConfirmation = false;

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
                      l10n.tr('scout_auto_create_title'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary(ctx),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.tr('scout_auto_rule_name'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: familyOwner,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.tr('scout_auto_bird_family'),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'roo',
                          child: Text(
                            l10n.tr('scout_auto_family_roo'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'echo',
                          child: Text(
                            l10n.tr('scout_auto_family_echo'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'seren',
                          child: Text(
                            l10n.tr('scout_auto_family_seren'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'pippin',
                          child: Text(
                            l10n.tr('scout_auto_family_pippin'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'twill',
                          child: Text(
                            l10n.tr('scout_auto_family_twill'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'scout',
                          child: Text(
                            l10n.tr('scout_auto_family_scout'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setSheetState(() => familyOwner = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<AutomationTriggerType>(
                      initialValue: trigger,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.tr('scout_auto_trigger'),
                      ),
                      items: AutomationTriggerType.values
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(
                                t.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setSheetState(() => trigger = v);
                      },
                    ),
                    if (trigger == AutomationTriggerType.timeSchedule ||
                        trigger == AutomationTriggerType.geofenceEnter ||
                        trigger == AutomationTriggerType.geofenceExit) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: placeOrTimeCtrl,
                        decoration: InputDecoration(
                          labelText:
                              trigger == AutomationTriggerType.timeSchedule
                                  ? l10n.tr('scout_auto_schedule_time')
                                  : l10n.tr('scout_auto_place_name_hint'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    DropdownButtonFormField<AutomationConditionType>(
                      initialValue: condition,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.tr('scout_auto_condition'),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: AutomationConditionType.always,
                          child: Text(
                            l10n.tr('scout_auto_cond_always'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: AutomationConditionType.weekdayOnly,
                          child: Text(
                            l10n.tr('scout_auto_cond_weekday'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: AutomationConditionType.weekendOnly,
                          child: Text(
                            l10n.tr('scout_auto_cond_weekend'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setSheetState(() => condition = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<AutomationActionType>(
                      initialValue: actionType,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.tr('scout_auto_action'),
                      ),
                      items: AutomationActionType.values
                          .map(
                            (a) => DropdownMenuItem(
                              value: a,
                              child: Text(
                                a.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setSheetState(() => actionType = v);
                      },
                    ),
                    if (actionType == AutomationActionType.activatePhoneMode &&
                        deviceControl.phoneModes.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: selectedModeId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.tr('scout_auto_phone_mode'),
                        ),
                        items: deviceControl.phoneModes
                            .map(
                              (m) => DropdownMenuItem(
                                value: m.id,
                                child: Text(
                                  m.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setSheetState(() => selectedModeId = v);
                          }
                        },
                      ),
                    ] else if (actionType == AutomationActionType.createTask ||
                        actionType == AutomationActionType.createReminder ||
                        actionType ==
                            AutomationActionType.sendNotification) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: taskOrNotifCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.tr('scout_auto_notif_task_title'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      l10n.tr('scout_auto_priority_slider', {
                        'priority': priority.round(),
                      }),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary(ctx),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Slider(
                      value: priority,
                      min: 10,
                      max: 100,
                      divisions: 9,
                      activeColor: scoutAccent,
                      onChanged: (v) => setSheetState(() => priority = v),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.tr('scout_auto_require_confirm'),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        scoutSwitch(
                          context: ctx,
                          value: requiresConfirmation,
                          onChanged: (v) => setSheetState(
                            () => requiresConfirmation = v,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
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

                              final triggerCfg = <String, dynamic>{};
                              if (trigger ==
                                  AutomationTriggerType.timeSchedule) {
                                triggerCfg['time'] =
                                    placeOrTimeCtrl.text.trim();
                              } else if (trigger ==
                                      AutomationTriggerType.geofenceEnter ||
                                  trigger ==
                                      AutomationTriggerType.geofenceExit) {
                                triggerCfg['placeName'] =
                                    placeOrTimeCtrl.text.trim();
                              }

                              final actionParams = <String, dynamic>{};
                              if (actionType ==
                                  AutomationActionType.activatePhoneMode) {
                                actionParams['modeId'] = selectedModeId;
                              } else if (taskOrNotifCtrl.text
                                  .trim()
                                  .isNotEmpty) {
                                actionParams['title'] =
                                    taskOrNotifCtrl.text.trim();
                              }

                              final rule = AutomationRule(
                                name: name,
                                familyOwner: familyOwner,
                                priority: priority.round(),
                                requiresConfirmation: requiresConfirmation,
                                triggerType: trigger,
                                triggerConfig: triggerCfg,
                                conditions: [
                                  AutomationCondition(type: condition),
                                ],
                                actions: [
                                  AutomationAction(
                                    type: actionType,
                                    params: actionParams,
                                  ),
                                ],
                              );
                              await automation.addOrUpdateRule(rule);
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                            child: Text(
                              l10n.tr('scout_auto_save_rule'),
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

class _FlowPill extends StatelessWidget {
  final String prefix;
  final String label;
  final Color color;

  const _FlowPill({
    required this.prefix,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$prefix $label',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary(context),
        ),
      ),
    );
  }
}

class _NeutralChip extends StatelessWidget {
  final String label;
  final bool tabular;

  const _NeutralChip({
    required this.label,
    this.tabular = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.subtleFill(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary(context),
          fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
        ),
      ),
    );
  }
}
