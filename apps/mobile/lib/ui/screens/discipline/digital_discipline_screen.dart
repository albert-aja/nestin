import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/app_restriction.dart';
import '../../../data/models/digital_wellbeing.dart';
import '../../../providers/device_control_provider.dart';
import '../../widgets/sanctuary_roo_controls.dart';
import '../../widgets/skeleton_shimmer.dart';
import '../../widgets/swipe_action_card.dart';
import '../settings/permission_center_screen.dart';
import 'wellbeing_app_fast_tab.dart';
import 'wellbeing_app_picker_sheet.dart';
import 'wellbeing_focus_lock_tab.dart';
import 'wellbeing_intervention_dialog.dart';

/// Roo -> Open-Canvas Digital Discipline (`Today` | `Limits` | `Locks`).
///
/// Cardless continuous neutral canvas (`#FFFFFF` Light / `#101012` Dark) with
/// `0.5dp` hairlines, ultra-thin `3dp` animated usage bars, single top-right
/// coral `+` icon button, and quiet honest status indicators.
class DigitalDisciplineScreen extends StatefulWidget {
  final int initialTab;
  final int initialLocksSubTab;
  final bool embedded;

  const DigitalDisciplineScreen({
    super.key,
    this.initialTab = 0,
    this.initialLocksSubTab = 0,
    this.embedded = false,
  });

  @override
  State<DigitalDisciplineScreen> createState() =>
      _DigitalDisciplineScreenState();
}

class _DigitalDisciplineScreenState extends State<DigitalDisciplineScreen> {
  late int _tabIndex;
  late int _locksSubIndex; // 0 = Focus Lock, 1 = App Fast

  int _resolveTabIndex(int raw) {
    if (raw <= 0) return 0; // Today
    if (raw == 1 || raw == 3) return 1; // Limits (including legacy tab 3)
    if (raw == 2) return 2; // Locks
    return 0;
  }

  @override
  void initState() {
    super.initState();
    _tabIndex = _resolveTabIndex(widget.initialTab);
    _locksSubIndex = widget.initialLocksSubTab.clamp(0, 1);
  }

  @override
  void didUpdateWidget(covariant DigitalDisciplineScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tabIndex = _resolveTabIndex(widget.initialTab);
    }
    if (oldWidget.initialLocksSubTab != widget.initialLocksSubTab) {
      _locksSubIndex = widget.initialLocksSubTab.clamp(0, 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.watch<DeviceControlProvider>();
    final canvas = AppColors.openCanvas(context);

    final tabBar = OpenCanvasUnderlineTabBar(
      labels: [
        l10n.tr('today'),
        l10n.tr('roo_discipline_tab_limits'),
        l10n.tr('roo_discipline_tab_locks'),
      ],
      selectedIndex: _tabIndex,
      onSelected: (idx) => setState(() => _tabIndex = idx),
    );

    final bodyContent = AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: switch (_tabIndex) {
        0 => KeyedSubtree(
            key: const ValueKey('discipline_today'),
            child: _buildTodayTab(context, provider),
          ),
        1 => KeyedSubtree(
            key: const ValueKey('discipline_limits'),
            child: _buildLimitsTab(context, provider),
          ),
        _ => KeyedSubtree(
            key: const ValueKey('discipline_locks'),
            child: _buildLocksTab(context, provider),
          ),
      },
    );

    if (widget.embedded) {
      return ColoredBox(
        color: canvas,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.tr('digital_discipline_title'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary(context),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ..._buildActionButtons(context, provider),
                ],
              ),
            ),
            tabBar,
            Expanded(child: bodyContent),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        title: Text(l10n.tr('digital_discipline_title')),
        actions: _buildActionButtons(context, provider),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: tabBar,
        ),
      ),
      body: bodyContent,
    );
  }

  List<Widget> _buildActionButtons(
    BuildContext context,
    DeviceControlProvider provider,
  ) {
    final l10n = context.l10n;
    final showTopAdd =
        _tabIndex == 1 || (_tabIndex == 2 && _locksSubIndex == 1);

    return [
      IconButton(
        tooltip: l10n.tr('permission_center'),
        icon: const Icon(Icons.verified_user_outlined, size: 20),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const PermissionCenterScreen(),
            ),
          );
        },
      ),
      IconButton(
        tooltip: l10n.tr('refresh_usage_device_check'),
        icon: provider.isRefreshing
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 1.8),
              )
            : const Icon(Icons.refresh_rounded, size: 20),
        onPressed: provider.isRefreshing ? null : () => provider.refreshAll(),
      ),
      if (showTopAdd)
        OpenCanvasTopAddButton(
          key: const Key('discipline_top_add_btn'),
          tooltip: _tabIndex == 1
              ? l10n.tr('add_usage_limit_app')
              : l10n.tr('new_fast'),
          onPressed: () {
            if (_tabIndex == 1) {
              _showRuleEditor(context, provider);
            } else {
              WellbeingAppFastTab.showCommitmentEditor(context, provider);
            }
          },
        ),
    ];
  }

  // ---------------------------------------------------------------------------
  // Tab 0: Today (Bare Open Canvas — Zero Boxes)
  // ---------------------------------------------------------------------------

  Widget _buildTodayTab(
    BuildContext context,
    DeviceControlProvider provider,
  ) {
    if (provider.isRefreshing) {
      return const SkeletonCardList(
        itemCount: 3,
        lineCount: 2,
        showTrailingPill: false,
      );
    }

    final l10n = context.l10n;
    final now = DateTime.now();
    final snapshot = provider.usageSnapshot;
    final activeFasts =
        provider.appFastByStatus(AppFastStatus.active, now: now);
    final activeSession = provider.activeFocusSession;
    final focusCfg = provider.focusLockConfig;
    final enabledRules = provider.appRules.where((r) => r.isEnabled).toList();
    final sortedUsage = [...snapshot.records]
      ..sort((a, b) => b.usedMinutesToday.compareTo(a.usedMinutesToday));
    final nonZeroUsage =
        sortedUsage.where((r) => r.usedMinutesToday > 0).toList();

    final coral = AppColors.rooAdaptive(context);
    final sage = AppColors.sageAdaptive(context);
    final segmentPalette = <Color>[
      coral,
      AppColors.twillAdaptive(context),
      AppColors.scoutAdaptive(context),
    ];

    String? activeLockSummary;
    int targetLocksSubTab = 0;
    if (activeSession != null) {
      activeLockSummary = l10n.tr('roo_focus_lock_active_count', {
        'count': activeSession.restrictedPackages.length,
        'mode': activeSession.enforcementMode.label,
      });
      targetLocksSubTab = 0;
    } else if (focusCfg.enabled && focusCfg.restrictedPackages.isNotEmpty) {
      activeLockSummary = l10n.tr('roo_focus_lock_armed_count', {
        'count': focusCfg.restrictedPackages.length,
      });
      targetLocksSubTab = 0;
    } else if (activeFasts.isNotEmpty) {
      final firstFast = activeFasts.first;
      activeLockSummary = '${l10n.tr('app_fast')} · ${firstFast.title}';
      targetLocksSubTab = 1;
    }

    final legendText = nonZeroUsage.isEmpty
        ? l10n.tr('no_app_usage_recorded')
        : nonZeroUsage
            .take(3)
            .map((r) => '${r.appName} ${_formatMinutes(r.usedMinutesToday)}')
            .join(' · ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
      children: [
        if (!snapshot.permissionGranted) ...[
          _buildSlimUsagePermissionRow(context),
          const OpenCanvasHairline(),
          const SizedBox(height: 18),
        ],

        // Open Hero Metric + 5dp Multi-Segment Bar (taps into breakdown sheet)
        InkWell(
          key: const Key('discipline_today_hero_metric'),
          borderRadius: BorderRadius.circular(12),
          onTap: () => _showUsageBreakdownSheet(context, provider),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                Text(
                  _formatHeroMinutes(snapshot.totalTrackedMinutes),
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.8,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: AppColors.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.tr('roo_screen_time_today'),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted(context),
                  ),
                ),
                const SizedBox(height: 16),
                _buildMultiSegmentBar(
                  context,
                  records: nonZeroUsage.take(3).toList(),
                  totalMinutes: snapshot.totalTrackedMinutes,
                  palette: segmentPalette,
                ),
                const SizedBox(height: 10),
                Text(
                  legendText,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        const OpenCanvasHairline(),

        // Single flat hairline status row ONLY when Focus Lock or App Fast is active/armed
        if (activeLockSummary != null) ...[
          InkWell(
            key: const Key('discipline_active_lock_row'),
            onTap: () => setState(() {
              _locksSubIndex = targetLocksSubTab;
              _tabIndex = 2;
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: coral,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      activeLockSummary,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary(context),
                      ),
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

        const SizedBox(height: 22),
        Text(
          l10n.tr('roo_allowances_header').toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
            color: AppColors.textMuted(context),
          ),
        ),
        const SizedBox(height: 6),
        if (enabledRules.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Text(
              l10n.tr('no_app_usage_recorded'),
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary(context),
              ),
            ),
          )
        else
          for (final rule in enabledRules) ...[
            _buildTodayAllowanceRow(context, provider, rule, snapshot, now,
                coral: coral, sage: sage),
            const OpenCanvasHairline(),
          ],
      ],
    );
  }

  Widget _buildMultiSegmentBar(
    BuildContext context, {
    required List<AppUsageRecord> records,
    required int totalMinutes,
    required List<Color> palette,
  }) {
    final track = AppColors.hairline(context);
    if (records.isEmpty || totalMinutes <= 0) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Container(height: 5, width: double.infinity, color: track),
      );
    }

    final topSum =
        records.fold<int>(0, (acc, item) => acc + item.usedMinutesToday);
    final remainder = (totalMinutes - topSum).clamp(0, totalMinutes);

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 5,
        child: Row(
          children: [
            for (var i = 0; i < records.length; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              Expanded(
                flex: records[i].usedMinutesToday.clamp(1, 100000),
                child: ColoredBox(color: palette[i % palette.length]),
              ),
            ],
            if (remainder > 0) ...[
              const SizedBox(width: 2),
              Expanded(
                flex: remainder,
                child: ColoredBox(color: track),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTodayAllowanceRow(
    BuildContext context,
    DeviceControlProvider provider,
    TrackedAppRule rule,
    WellbeingDailySnapshot snapshot,
    DateTime now, {
    required Color coral,
    required Color sage,
  }) {
    final l10n = context.l10n;
    final limit = rule.effectiveLimitMinutesFor(now);
    final used =
        snapshot.recordForPackage(rule.packageName)?.usedMinutesToday ?? 0;
    final remaining = (limit - used).clamp(0, limit);
    final ratio = limit > 0 ? (used / limit).clamp(0.0, 1.0) : 0.0;
    final isOver = used >= limit;

    return InkWell(
      onTap: () => _showRuleEditor(context, provider, existing: rule),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    rule.displayName,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ),
                Text(
                  l10n.tr('roo_allowance_left_summary', {
                    'left': _formatMinutes(remaining),
                    'limit': _formatMinutes(limit),
                  }),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    fontWeight: isOver ? FontWeight.w600 : FontWeight.w400,
                    color: isOver ? coral : AppColors.textSecondary(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            OpenCanvasSlimProgressBar(
              progress: ratio,
              height: 3,
              activeColor: isOver ? coral : sage,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlimUsagePermissionRow(BuildContext context) {
    final l10n = context.l10n;
    final coral = AppColors.rooAdaptive(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 16, color: coral),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.tr('grant_usage_access_in_permission_center'),
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary(context),
              ),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: coral,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const PermissionCenterScreen(),
                ),
              );
            },
            child: Text(
              l10n.tr('allow'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 1: Limits (Cardless Hairline List)
  // ---------------------------------------------------------------------------

  Widget _buildLimitsTab(
    BuildContext context,
    DeviceControlProvider provider,
  ) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final rules = provider.appRules;
    final snapshot = provider.usageSnapshot;
    final coral = AppColors.rooAdaptive(context);
    final sage = AppColors.sageAdaptive(context);

    if (rules.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.tr('no_app_usage_recorded'),
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary(context),
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
      itemCount: rules.length,
      itemBuilder: (ctx, index) {
        final rule = rules[index];
        return _buildLimitRow(
          ctx,
          provider,
          rule,
          snapshot,
          now,
          coral: coral,
          sage: sage,
        );
      },
    );
  }

  Widget _buildLimitRow(
    BuildContext context,
    DeviceControlProvider provider,
    TrackedAppRule rule,
    WellbeingDailySnapshot snapshot,
    DateTime now, {
    required Color coral,
    required Color sage,
  }) {
    final l10n = context.l10n;
    final used =
        snapshot.recordForPackage(rule.packageName)?.usedMinutesToday ?? 0;
    final limit = rule.effectiveLimitMinutesFor(now);
    final remaining = (limit - used).clamp(0, limit);
    final ratio = limit > 0 ? (used / limit).clamp(0.0, 1.0) : 0.0;
    final isOver = used >= limit;
    final resetStr =
        '${rule.dailyResetHour.toString().padLeft(2, '0')}:${rule.dailyResetMinute.toString().padLeft(2, '0')}';

    final tierLabel = switch (rule.resolvedLimitAction) {
      UsageLimitAction.warningOnly => l10n.tr('roo_tier_warning'),
      UsageLimitAction.reminderPause => l10n.tr('reminder'),
      UsageLimitAction.strictBlock => l10n.tr('roo_tier_shield'),
    };

    return SwipeActionCard.deleteOnly(
      dismissKey: ValueKey('limit_rule_${rule.id}'),
      swipeLeftStyle: SwipeActionStyle(
        label: l10n.tr('delete'),
        icon: Icons.delete_outline_rounded,
        color: coral,
      ),
      onSwipeLeft: () async {
        final deleted = rule;
        await provider.deleteAppRule(rule.id);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 4),
              content: Text(
                l10n.tr('deleted_item_toast', {'title': deleted.displayName}),
              ),
              action: SnackBarAction(
                label: l10n.tr('undo'),
                onPressed: () => provider.addOrUpdateAppRule(deleted),
              ),
            ),
          );
      },
      child: Column(
        children: [
          InkWell(
            onTap: () => _showRuleEditor(context, provider, existing: rule),
            child: Padding(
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
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    rule.displayName,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: rule.isEnabled
                                          ? AppColors.textPrimary(context)
                                          : AppColors.textMuted(context),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  tierLabel,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: rule.resolvedLimitAction ==
                                            UsageLimitAction.strictBlock
                                        ? coral
                                        : AppColors.textMuted(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${l10n.tr('roo_allowance_left_summary', {
                                    'left': _formatMinutes(remaining),
                                    'limit': _formatMinutes(limit),
                                  })} · ${l10n.tr('daily_reset')} $resetStr',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: isOver && rule.isEnabled
                                    ? coral
                                    : AppColors.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.tr('check_guard'),
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.shield_outlined,
                          size: 18,
                          color: AppColors.textMuted(context),
                        ),
                        onPressed: () async {
                          final decision =
                              await provider.evaluateAndRecordLaunchAttempt(
                            rule.packageName,
                            appName: rule.displayName,
                          );
                          if (!context.mounted) return;
                          await WellbeingInterventionDialog.show(
                            context,
                            provider,
                            decision,
                          );
                        },
                      ),
                      OpenCanvasRooSwitch(
                        value: rule.isEnabled,
                        onChanged: (v) => provider.addOrUpdateAppRule(
                          rule.copyWith(isEnabled: v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  OpenCanvasSlimProgressBar(
                    progress: rule.isEnabled ? ratio : 0.0,
                    height: 3,
                    activeColor: isOver ? coral : sage,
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

  // ---------------------------------------------------------------------------
  // Tab 2: Locks (Inline Toggle: Focus Lock | App Fast)
  // ---------------------------------------------------------------------------

  Widget _buildLocksTab(
    BuildContext context,
    DeviceControlProvider provider,
  ) {
    final l10n = context.l10n;
    final coral = AppColors.rooAdaptive(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: Row(
            children: [
              _buildSubLockTabButton(
                context,
                key: const Key('locks_subtab_focus_lock'),
                label: l10n.tr('focus_lock'),
                selected: _locksSubIndex == 0,
                coral: coral,
                onTap: () => setState(() => _locksSubIndex = 0),
              ),
              const SizedBox(width: 8),
              _buildSubLockTabButton(
                context,
                key: const Key('locks_subtab_app_fast'),
                label: l10n.tr('app_fast'),
                selected: _locksSubIndex == 1,
                coral: coral,
                onTap: () => setState(() => _locksSubIndex = 1),
              ),
            ],
          ),
        ),
        Expanded(
          child: _locksSubIndex == 0
              ? const WellbeingFocusLockTab()
              : const WellbeingAppFastTab(showHeaderAddAction: false),
        ),
      ],
    );
  }

  Widget _buildSubLockTabButton(
    BuildContext context, {
    required Key key,
    required String label,
    required bool selected,
    required Color coral,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? coral.withValues(alpha: 0.12)
              : AppColors.inactiveIconFill(context),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? coral : AppColors.textSecondary(context),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Application Usage Breakdown Bottom Sheet
  // ---------------------------------------------------------------------------

  Future<void> _showUsageBreakdownSheet(
    BuildContext context,
    DeviceControlProvider provider,
  ) async {
    final l10n = context.l10n;
    final now = DateTime.now();
    final snapshot = provider.usageSnapshot;
    final sorted = [...snapshot.records]
      ..sort((a, b) => b.usedMinutesToday.compareTo(a.usedMinutesToday));
    final coral = AppColors.rooAdaptive(context);
    final df = DateFormat('dd MMM HH:mm');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheetSurface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.62,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (ctx, scrollCtrl) {
            return ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.tr('application_usage'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(ctx),
                        ),
                      ),
                    ),
                    Text(
                      _formatMinutes(snapshot.totalTrackedMinutes),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: coral,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const OpenCanvasHairline(),
                if (sorted.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      l10n.tr('no_app_usage_recorded'),
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary(ctx),
                      ),
                    ),
                  )
                else
                  for (final rec in sorted) ...[
                    _buildSheetUsageRow(ctx, provider, rec, now, coral),
                    const OpenCanvasHairline(),
                  ],
                if (provider.restrictionAuditLogs.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.tr('restriction_engine_audit_log').toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.8,
                            color: AppColors.textMuted(ctx),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          provider.clearRestrictionAuditLogs();
                          Navigator.pop(sheetCtx);
                        },
                        child: Text(l10n.tr('clear')),
                      ),
                    ],
                  ),
                  for (final log in provider.restrictionAuditLogs.take(10)) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${log.appName} · ${log.effectiveStrength.label}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textPrimary(ctx),
                              ),
                            ),
                          ),
                          Text(
                            df.format(log.timestamp),
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted(ctx),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const OpenCanvasHairline(),
                  ],
                ],
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildSheetUsageRow(
    BuildContext context,
    DeviceControlProvider provider,
    AppUsageRecord record,
    DateTime now,
    Color coral,
  ) {
    final l10n = context.l10n;
    final matchingRule = provider.appRules.cast<TrackedAppRule?>().firstWhere(
          (r) => r?.packageName == record.packageName,
          orElse: () => null,
        );
    final limit = matchingRule?.effectiveLimitMinutesFor(now);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.appName,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                Text(
                  '${record.launchCountToday}×',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted(context),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                limit == null
                    ? _formatMinutes(record.usedMinutesToday)
                    : '${_formatMinutes(record.usedMinutesToday)} / ${_formatMinutes(limit)}',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: limit != null && record.usedMinutesToday >= limit
                      ? coral
                      : AppColors.textPrimary(context),
                ),
              ),
              if (matchingRule == null)
                InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    _showRuleEditor(
                      this.context,
                      provider,
                      presetAppName: record.appName,
                      presetPackageName: record.packageName,
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      l10n.tr('set_limit'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: coral,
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

  // ---------------------------------------------------------------------------
  // Rule Editor Modal
  // ---------------------------------------------------------------------------

  Future<void> _showRuleEditor(
    BuildContext context,
    DeviceControlProvider provider, {
    TrackedAppRule? existing,
    String? presetAppName,
    String? presetPackageName,
  }) async {
    final l10n = context.l10n;
    final coral = AppColors.rooAdaptive(context);
    final nameController = TextEditingController(
      text: existing?.displayName ?? presetAppName ?? '',
    );
    final packageController = TextEditingController(
      text: existing?.packageName ?? presetPackageName ?? '',
    );
    final limitController = TextEditingController(
      text: '${existing?.dailyLimitMinutes ?? 45}',
    );
    final warningController = TextEditingController(
      text: '${existing?.warningThresholdPercent ?? 80}',
    );
    final weekdayController = TextEditingController(
      text: existing?.weekdayLimitMinutes?.toString() ?? '',
    );
    final weekendController = TextEditingController(
      text: existing?.weekendLimitMinutes?.toString() ?? '',
    );
    final startController = TextEditingController(
      text: existing?.blockedScheduleStart ?? '',
    );
    final endController = TextEditingController(
      text: existing?.blockedScheduleEnd ?? '',
    );

    var level = existing?.interventionLevel ??
        WellbeingInterventionLevel.preLimitWarning;
    var limitAction =
        existing?.resolvedLimitAction ?? UsageLimitAction.warningOnly;
    var resetTime = TimeOfDay(
      hour: existing?.dailyResetHour ?? 0,
      minute: existing?.dailyResetMinute ?? 0,
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheetSurface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                18,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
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
                            existing != null
                                ? existing.displayName
                                : l10n.tr('add_usage_limit_app'),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(foregroundColor: coral),
                          icon: const Icon(Icons.apps_rounded, size: 17),
                          label: Text(l10n.tr('pick_installed')),
                          onPressed: () async {
                            final picked =
                                await WellbeingAppPickerSheet.pickApps(
                              ctx,
                              multiSelect: false,
                              title: l10n.tr('pick_app_usage_limit'),
                            );
                            if (picked != null && picked.isNotEmpty) {
                              final entry = picked.entries.first;
                              setModalState(() {
                                packageController.text = entry.key;
                                nameController.text = entry.value;
                              });
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: l10n.tr('app_name'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: packageController,
                      decoration: InputDecoration(
                        labelText: l10n.tr('package_id_example'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: limitController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: l10n.tr('daily_limit_min'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: warningController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: l10n.tr('warning_percent'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: weekdayController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: l10n.tr('weekday_limit_opt'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: weekendController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: l10n.tr('weekend_limit_opt'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<UsageLimitAction>(
                      initialValue: limitAction,
                      decoration: InputDecoration(
                        labelText: l10n.tr('action_when_limit_reached'),
                      ),
                      items: UsageLimitAction.values
                          .map(
                            (a) => DropdownMenuItem(
                              value: a,
                              child: Text(a.label),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => limitAction = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<WellbeingInterventionLevel>(
                      initialValue: level,
                      decoration: InputDecoration(
                        labelText: l10n.tr('intervention_level'),
                      ),
                      items: WellbeingInterventionLevel.values
                          .map(
                            (lvl) => DropdownMenuItem(
                              value: lvl,
                              child: Text(lvl.label),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => level = v);
                      },
                    ),
                    const SizedBox(height: 6),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        l10n.tr('daily_reset_time'),
                        style: const TextStyle(fontSize: 14),
                      ),
                      trailing: Text(
                        '${resetTime.hour.toString().padLeft(2, '0')}:${resetTime.minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: ctx,
                          initialTime: resetTime,
                        );
                        if (picked != null) {
                          setModalState(() => resetTime = picked);
                        }
                      },
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: startController,
                            decoration: InputDecoration(
                              labelText: l10n.tr('schedule_start_hhmm'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: endController,
                            decoration: InputDecoration(
                              labelText: l10n.tr('schedule_end_hhmm'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        if (existing != null)
                          TextButton(
                            onPressed: () async {
                              await provider.deleteAppRule(existing.id);
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                            },
                            child: Text(
                              l10n.tr('delete'),
                              style: TextStyle(color: coral),
                            ),
                          ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => Navigator.pop(sheetCtx),
                          child: Text(l10n.tr('cancel')),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: coral,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () async {
                            final appName = nameController.text.trim();
                            final pkg = packageController.text.trim();
                            if (appName.isEmpty || pkg.isEmpty) return;

                            final dailyLimit =
                                int.tryParse(limitController.text.trim()) ?? 45;
                            final warnPct =
                                int.tryParse(warningController.text.trim()) ??
                                    80;
                            final weekdayLimit =
                                int.tryParse(weekdayController.text.trim());
                            final weekendLimit =
                                int.tryParse(weekendController.text.trim());
                            final startText = startController.text.trim();
                            final endText = endController.text.trim();

                            final rule = (existing ??
                                    TrackedAppRule(
                                      displayName: appName,
                                      packageName: pkg,
                                    ))
                                .copyWith(
                              displayName: appName,
                              packageName: pkg,
                              dailyLimitMinutes: dailyLimit.clamp(5, 1440),
                              warningThresholdPercent: warnPct.clamp(10, 99),
                              weekdayLimitMinutes: weekdayLimit,
                              clearWeekdayLimit: weekdayLimit == null,
                              weekendLimitMinutes: weekendLimit,
                              clearWeekendLimit: weekendLimit == null,
                              limitReachedAction: limitAction,
                              interventionLevel: level,
                              dailyResetHour: resetTime.hour,
                              dailyResetMinute: resetTime.minute,
                              blockedScheduleStart:
                                  startText.isEmpty ? null : startText,
                              clearScheduleStart: startText.isEmpty,
                              blockedScheduleEnd:
                                  endText.isEmpty ? null : endText,
                              clearScheduleEnd: endText.isEmpty,
                            );

                            await provider.addOrUpdateAppRule(rule);
                            if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                          },
                          child: Text(l10n.tr('save')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _formatHeroMinutes(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h > 0) {
      return '${h}h ${m.toString().padLeft(2, '0')}m';
    }
    return '${m}m';
  }

  String _formatMinutes(int minutes) {
    if (minutes >= 60) {
      final h = minutes ~/ 60;
      final m = minutes % 60;
      return m == 0 ? '${h}h' : '${h}h ${m}m';
    }
    return '${minutes}m';
  }
}
