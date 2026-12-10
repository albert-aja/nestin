import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/money_budget.dart';
import '../../../../data/models/money_transaction.dart';
import '../../../../domain/money/money_amount.dart';
import '../../../../providers/money_provider.dart';
import '../../../../providers/settings_provider.dart';
import '../../../widgets/money/money_editor_dialogs.dart';
import '../../../widgets/sanctuary_primitives.dart';
import '../../../widgets/security_pin_gate_sheet.dart';
import '../../nest/bird_house_shared.dart';
import 'money_budgets_recurring_reports_views.dart';
import 'money_transactions_accounts_views.dart';

import '../../../../core/l10n/app_localizations.dart';

extension MoneySectionL10n on MoneySection {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
        MoneySection.overview => l10n.tr('money_overview'),
        MoneySection.transactions => l10n.tr('money_transactions'),
        MoneySection.accounts => l10n.tr('money_accounts'),
        MoneySection.budgets => l10n.tr('money_budgets'),
        MoneySection.recurring => l10n.tr('money_recurring'),
        MoneySection.reports => l10n.tr('money_reports'),
      };
}

enum MoneySection {
  overview('Overview', Icons.dashboard_rounded),
  transactions('Transactions', Icons.receipt_long_rounded),
  accounts('Accounts', Icons.account_balance_wallet_rounded),
  budgets('Budgets', Icons.pie_chart_rounded),
  recurring('Recurring', Icons.autorenew_rounded),
  reports('Reports', Icons.bar_chart_rounded);

  final String label;
  final IconData icon;
  const MoneySection(this.label, this.icon);
}

class MoneyHubScreen extends StatefulWidget {
  final MoneySection initialSection;
  final bool standalone;

  const MoneyHubScreen({
    super.key,
    this.initialSection = MoneySection.overview,
    this.standalone = false,
  });

  static Future<void> push(
    BuildContext context, {
    MoneySection initialSection = MoneySection.overview,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MoneyHubScreen(
          initialSection: initialSection,
          standalone: true,
        ),
      ),
    );
  }

  @override
  State<MoneyHubScreen> createState() => _MoneyHubScreenState();
}

class _MoneyHubScreenState extends State<MoneyHubScreen> {
  late MoneySection _section;
  MoneyTransactionFilterPreset? _txFilterPreset;
  int _txFilterRevision = 0;

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
  }

  void _handleCategoryDrillDown({
    required String categoryId,
    required DateTimeRange dateRange,
  }) {
    setState(() {
      _txFilterRevision++;
      _txFilterPreset = MoneyTransactionFilterPreset(
        type: MoneyTransactionType.expense,
        categoryId: categoryId,
        dateRange: dateRange,
        revision: _txFilterRevision,
      );
      _section = MoneySection.transactions;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<MoneyProvider>(context);

    Widget content;
    if (!provider.isAuthenticated) {
      content = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            context.l10n.tr('sign_in_or_select_an_active'),
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary(context)),
          ),
        ),
      );
    } else if (!provider.isPinUnlocked) {
      content = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_rounded,
                color: AppColors.adaptive(
                  context,
                  dark: kTwillAmber,
                  light: AppColors.twillDark,
                ),
                size: 42,
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.tr('twill_money_locked'),
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                context.l10n.tr('enter_your_nestin_security_pin_to'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary(context),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  SettingsProvider? settings;
                  try {
                    settings =
                        Provider.of<SettingsProvider>(context, listen: false);
                  } catch (_) {}
                  if (settings == null || !settings.hasPin) {
                    provider.unlockMoneyWithPin();
                    return;
                  }
                  await showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (ctx) => SecurityPinGateSheet(
                      title: ctx.l10n.tr('unlock_twill_money'),
                      subtitle: ctx.l10n.tr('enter_your_4_digit_pin_to'),
                      onUnlocked: () {
                        provider.unlockMoneyWithPin();
                        Navigator.of(ctx).pop();
                      },
                    ),
                  );
                },
                icon: const Icon(Icons.key_rounded, size: 18),
                label: Text(
                  context.l10n.tr('unlock_with_pin'),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kTwillAmber,
                  foregroundColor: Colors.black,
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      content = Column(
        children: [
          if (!widget.standalone) _buildHeaderBar(context, provider),
          _buildSectionSelector(),
          Expanded(
            child: switch (_section) {
              MoneySection.overview => _MoneyOverviewView(
                  onJumpSection: (sec) => setState(() => _section = sec),
                ),
              MoneySection.transactions => MoneyTransactionsView(
                  filterPreset: _txFilterPreset,
                ),
              MoneySection.accounts => const MoneyAccountsView(),
              MoneySection.budgets => const MoneyBudgetsView(),
              MoneySection.recurring => const MoneyRecurringView(),
              MoneySection.reports => MoneyReportsView(
                  onDrillDownCategory: _handleCategoryDrillDown,
                ),
            },
          ),
        ],
      );
    }

    if (widget.standalone) {
      final l10n = context.l10n;
      final twillAccent = AppColors.twillAdaptive(context);
      return Scaffold(
        backgroundColor: AppColors.scaffoldBg(context),
        body: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AtmosphericSkyWash.domain(
                tint: AppColors.twill,
                darkTint: AppColors.twillLight,
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  SanctuaryInnerHeader(
                    backButtonKey: const Key('money_hub_back_btn'),
                    title: l10n.tr('twill_money_management_2'),
                    actions: [
                      if (provider.isAuthenticated && provider.isPinUnlocked) ...[
                        Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            key: const Key('money_header_currency_btn'),
                            onTap: () => showMoneySettingsDialog(context),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: twillAccent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                provider.currency.symbol,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  color: twillAccent,
                                ),
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          key: const Key('money_header_categories_btn'),
                          tooltip: l10n.tr('categories'),
                          icon: Icon(
                            Icons.category_outlined,
                            size: 20,
                            color: AppColors.textSecondary(context),
                          ),
                          onPressed: () => showMoneyCategoriesSheet(context),
                          visualDensity: VisualDensity.compact,
                        ),
                        sanctuarySculptedAddButton(
                          context: context,
                          buttonKey: const Key('money_header_add_btn'),
                          accentColor: twillAccent,
                          tooltip: l10n.tr('add_transaction'),
                          onPressed: () => showMoneyTransactionSheet(context),
                        ),
                      ],
                    ],
                  ),
                  Expanded(child: content),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Material(
      color: AppColors.scaffoldBg(context),
      child: content,
    );
  }

  Widget _buildHeaderBar(BuildContext context, MoneyProvider provider) {
    final l10n = context.l10n;
    final dueCount = provider.dueRecurringTemplates().length;
    final twillAccent = AppColors.twillAdaptive(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 6),
      child: Row(
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            color: twillAccent,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tr('twill_money_organizer'),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                Text(
                  dueCount > 0
                      ? l10n.tr('recurring_due_wallets', {
                          'dueCount': dueCount,
                          'provider_length': provider.activeAccounts.length,
                        })
                      : l10n.tr('active_wallet_s_local_ledger', {
                          'provider_length': provider.activeAccounts.length,
                        }),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () => showMoneySettingsDialog(context),
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: twillAccent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                provider.currency.symbol,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: twillAccent,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: context.l10n.tr('categories'),
            icon: Icon(
              Icons.category_outlined,
              size: 20,
              color: AppColors.textSecondary(context),
            ),
            onPressed: () => showMoneyCategoriesSheet(context),
            visualDensity: VisualDensity.compact,
          ),
          if (!widget.standalone)
            sanctuarySculptedAddButton(
              context: context,
              buttonKey: const Key('money_header_add_btn'),
              accentColor: twillAccent,
              tooltip: l10n.tr('add_transaction'),
              onPressed: () => showMoneyTransactionSheet(context),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionSelector() {
    final l10n = context.l10n;
    final twillAccent = AppColors.twillAdaptive(context);
    final isDark = AppColors.isDark(context);
    return SingleChildScrollView(
      clipBehavior: Clip.none,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
      child: Row(
        children: MoneySection.values.map((s) {
          final selected = _section == s;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => setState(() => _section = s),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? twillAccent
                      : (isDark ? AppColors.darkCard : AppColors.lightCard),
                  borderRadius: BorderRadius.circular(999),
                  border: !selected && !isDark
                      ? Border.all(
                          color: AppColors.lightCardEdgeHairline,
                          width: 0.5,
                        )
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      s.icon,
                      size: 14,
                      color: selected
                          ? Colors.white
                          : AppColors.textSecondary(context),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      s.localizedLabel(l10n),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? Colors.white
                            : AppColors.textPrimary(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Money Overview Dashboard View
// ---------------------------------------------------------------------------

class _MoneyOverviewView extends StatelessWidget {
  final ValueChanged<MoneySection> onJumpSection;

  const _MoneyOverviewView({required this.onJumpSection});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<MoneyProvider>(context);
    final period = provider.selectedPeriodMonth;
    final summary = provider.summaryForMonth(period.year, period.month);
    final budgets = provider.budgetOverviewForMonth(period.year, period.month);
    final breakdown =
        provider.expenseBreakdownForMonth(period.year, period.month);
    final recentTxs = provider.transactions.take(5).toList();
    final hasAnyAccounts = provider.activeAccounts.isNotEmpty;

    final twillAccent = AppColors.twillAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);
    final terracottaAccent = AppColors.rooAdaptive(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
      children: [
        // Month Switcher
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: sanctuarySurfaceDecoration(context, radius: 16),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: provider.previousPeriodMonth,
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: Center(
                  child: Text(
                    context.l10n.formatDate(period, 'MMMM yyyy'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: provider.nextPeriodMonth,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Dark-Contrast Personal Balance Hero Card (matches TwillHouseScreen)
        Container(
          key: const Key('money_overview_hero_card'),
          decoration: AppColors.darkFocalCardDecoration(context, radius: 22),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: CustomPaint(
              painter: AtmosphericBackdropPainter(
                style: AtmosphericBackdropStyle.wovenLedger,
                isDark: true,
                disableAnimations: disableAnimations,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.l10n.tr('money_combined_balance'),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.darkTextSecondary,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => onJumpSection(MoneySection.accounts),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              context.l10n.tr('wallets'),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.darkTextPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      provider.formatAmount(provider.combinedActiveBalanceMinor),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                        color: AppColors.darkTextPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryMetricTile(
                            label: context.l10n.tr('money_income'),
                            value:
                                provider.formatAmount(summary.totalIncomeMinor),
                            color: AppColors.semanticSageLight,
                            icon: MoneyTransactionType.income.icon,
                            onDarkHero: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SummaryMetricTile(
                            label: context.l10n.tr('expenses'),
                            value: provider.formatAmount(
                              summary.totalExpenseMinor,
                            ),
                            color: AppColors.rooLight,
                            icon: MoneyTransactionType.expense.icon,
                            onDarkHero: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SummaryMetricTile(
                            label: context.l10n.tr('net_flow'),
                            value: provider.formatAmount(
                              summary.netCashFlowMinor,
                              showPlusSign: true,
                            ),
                            color: summary.netCashFlowMinor >= 0
                                ? AppColors.semanticSageLight
                                : AppColors.rooLight,
                            icon: Icons.trending_flat_rounded,
                            onDarkHero: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Quick Action Shortcuts (+ Expense, + Income, Transfer)
        Row(
          children: [
            Expanded(
              child: TextButton.icon(
                onPressed: () => showMoneyTransactionSheet(
                  context,
                  initialType: MoneyTransactionType.expense,
                ),
                icon: const Icon(Icons.north_east_rounded, size: 15),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '+ ${context.l10n.tr('money_expense')}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: terracottaAccent.withValues(alpha: 0.14),
                  foregroundColor: terracottaAccent,
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextButton.icon(
                onPressed: () => showMoneyTransactionSheet(
                  context,
                  initialType: MoneyTransactionType.income,
                ),
                icon: const Icon(Icons.south_west_rounded, size: 15),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '+ ${context.l10n.tr('money_income')}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: sageAccent.withValues(alpha: 0.14),
                  foregroundColor: sageAccent,
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextButton.icon(
                onPressed: () => showMoneyTransactionSheet(
                  context,
                  initialType: MoneyTransactionType.transfer,
                ),
                icon: const Icon(Icons.swap_horiz_rounded, size: 15),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    context.l10n.tr('money_transfer'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.subtleFill(context),
                  foregroundColor: AppColors.textPrimary(context),
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        if (!hasAnyAccounts && provider.transactions.isEmpty) ...[
          // Meaningful Empty State for New Users
          Container(
            padding: const EdgeInsets.all(20),
            decoration: sanctuarySurfaceDecoration(context, radius: 20),
            child: Column(
              children: [
                SizedBox(
                  height: 76,
                  child: Image.asset(
                    'assets/mascots/sprites/twill/saving_up.png',
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.savings_outlined,
                      color: twillAccent,
                      size: 48,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  context.l10n.tr('welcome_to_twill_money'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.l10n.tr('start_by_creating_your_first_wallet'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () => showMoneyAccountDialog(context),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(
                    context.l10n.tr('create_first_account'),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: twillAccent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          // Monthly Income vs Expense Mini Chart
          Container(
            padding: const EdgeInsets.all(16),
            decoration: sanctuarySurfaceDecoration(context, radius: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l10n.tr('monthly_income_vs_expense'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => onJumpSection(MoneySection.reports),
                      child: Text(
                        context.l10n.tr('reports'),
                        style: TextStyle(fontSize: 12, color: twillAccent),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _DualBarSummary(
                  incomeMinor: summary.totalIncomeMinor,
                  expenseMinor: summary.totalExpenseMinor,
                  provider: provider,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Top Category Breakdown
          if (breakdown.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: sanctuarySurfaceDecoration(context, radius: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.tr('spending_breakdown_by_category'),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...breakdown.take(4).map(
                        (row) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Icon(
                                row.category.icon,
                                size: 15,
                                color: row.category.color,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  row.category.displayName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ),
                              Text(
                                '${provider.formatAmount(row.spentMinor)} (${row.percentOfExpenses}%)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Budget Utilization Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: sanctuarySurfaceDecoration(context, radius: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l10n.tr('budget_utilization'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => onJumpSection(MoneySection.budgets),
                      child: Text(
                        context.l10n.tr('manage_2'),
                        style: TextStyle(fontSize: 12, color: twillAccent),
                      ),
                    ),
                  ],
                ),
                if (!budgets.hasAnyBudgets)
                  Text(
                    context.l10n.tr('no_monthly_budget_configured_yet_tap'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary(context),
                    ),
                  )
                else ...[
                  if (budgets.overallBudget != null)
                    _CompactBudgetLine(
                      label: context.l10n.tr('overall_monthly_limit'),
                      summary: budgets.overallBudget!,
                      provider: provider,
                    ),
                  ...budgets.categoryBudgets.take(3).map(
                        (b) => _CompactBudgetLine(
                          label:
                              provider.findCategoryById(b.budget.categoryId)
                                      ?.displayName ??
                                  context.l10n.tr('category'),
                          summary: b,
                          provider: provider,
                        ),
                      ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Recent Transactions
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.tr('recent_transactions'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => onJumpSection(MoneySection.transactions),
                child: Text(
                  context.l10n.tr('see_all'),
                  style: TextStyle(fontSize: 12, color: twillAccent),
                ),
              ),
            ],
          ),
          if (recentTxs.isEmpty)
            Container(
              decoration: sanctuarySurfaceDecoration(context, radius: 18),
              padding: const EdgeInsets.all(14),
              child: Text(
                context.l10n.tr('no_transactions_recorded_yet'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary(context),
                ),
              ),
            )
          else
            ...recentTxs.map(
              (tx) => MoneyTransactionTile(tx: tx, provider: provider),
            ),
        ],
      ],
    );
  }
}

class _SummaryMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  final bool onDarkHero;

  const _SummaryMetricTile({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    this.onDarkHero = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: onDarkHero
            ? Colors.white.withValues(alpha: 0.08)
            : AppColors.recessedSurface(context),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: onDarkHero
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _DualBarSummary extends StatelessWidget {
  final int incomeMinor;
  final int expenseMinor;
  final MoneyProvider provider;

  const _DualBarSummary({
    required this.incomeMinor,
    required this.expenseMinor,
    required this.provider,
  });

  @override
  Widget build(BuildContext context) {
    final maxVal = incomeMinor > expenseMinor ? incomeMinor : expenseMinor;
    return Column(
      children: [
        Row(
          children: [
            SizedBox(
              width: 64,
              child: Text(
                context.l10n.tr('money_income'),
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary(context),
                ),
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: MoneyAmount.barRatio(incomeMinor, maxVal),
                  minHeight: 8,
                  backgroundColor: AppColors.trackSurface(context),
                  valueColor: AlwaysStoppedAnimation<Color>(
                      MoneyTransactionType.income.color),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              provider.formatAmount(incomeMinor, compact: true),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: MoneyTransactionType.income.color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            SizedBox(
              width: 64,
              child: Text(
                context.l10n.tr('money_expense'),
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary(context),
                ),
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: MoneyAmount.barRatio(expenseMinor, maxVal),
                  minHeight: 8,
                  backgroundColor: AppColors.trackSurface(context),
                  valueColor: AlwaysStoppedAnimation<Color>(
                      MoneyTransactionType.expense.color),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              provider.formatAmount(expenseMinor, compact: true),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: MoneyTransactionType.expense.color,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CompactBudgetLine extends StatelessWidget {
  final String label;
  final BudgetUtilizationSummary summary;
  final MoneyProvider provider;

  const _CompactBudgetLine({
    required this.label,
    required this.summary,
    required this.provider,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = summary.status == BudgetHealthStatus.exceeded
        ? AppColors.error
        : (summary.status == BudgetHealthStatus.nearLimit
            ? AppColors.warning
            : AppColors.success);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '${provider.formatAmount(summary.spentMinor, compact: true)} / ${provider.formatAmount(summary.budget.limitMinor, compact: true)}',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: MoneyAmount.barRatio(
                  summary.spentMinor, summary.budget.limitMinor),
              minHeight: 6,
              backgroundColor: AppColors.trackSurface(context),
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
            ),
          ),
        ],
      ),
    );
  }
}
