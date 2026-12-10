import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/money_transaction.dart';
import '../../../providers/collection_provider.dart';
import '../../../providers/money_provider.dart';
import '../../../providers/note_provider.dart';
import '../../widgets/money/money_editor_dialogs.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../organize/collections_list_screen.dart';
import '../organize/money/money_hub_screen.dart';
import '../organize/notes_list_screen.dart';
import '../organize/wishlist_screen.dart';
import 'bird_house_shared.dart';

/// Twill's House — Alive Open-Canvas Sanctuary for Notes, Lists, Wishlist &
/// Offline Personal Money Management (strictly non-banking).
class TwillHouseScreen extends StatelessWidget {
  static const Color twillColor = AppColors.twill;

  /// Retained for backward compatibility with legacy callers.
  final int initialTabIndex;

  const TwillHouseScreen({super.key, this.initialTabIndex = 0});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final money = tryWatchProvider<MoneyProvider>(context);
    final notes = tryWatchProvider<NoteProvider>(context);
    final collections = tryWatchProvider<CollectionProvider>(context);

    final twillAccent = AppColors.twillAdaptive(context);
    final activeNotesCount = notes?.activeNotes.length ?? 0;
    final pinnedNotesCount = notes?.pinnedNotes.length ?? 0;
    final activeListsCount = collections?.collections.length ?? 0;
    final pendingWishlistCount = collections != null
        ? collections.wishlist.where((item) => !item.isPurchased).length
        : 0;
    final activeAccountsCount = money?.activeAccounts.length ?? 0;
    final activeBudgetsCount = money?.budgets.length ?? 0;

    return Scaffold(
      key: const Key('twill_house_screen'),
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
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                SanctuaryHouseHeader(
                  backButtonKey: const Key('twill_house_back_btn'),
                  title: l10n.tr('house_twill_title'),
                  subtitle: l10n.tr('nest_twill_subtitle'),
                  brandUpperLabel: l10n.tr('brand_nestin_upper'),
                ),
                const SizedBox(height: 26),

                // High-Contrast Dark Personal Money Snapshot Hero + Perched Twill
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _buildMoneyHeroCard(
                      context,
                      l10n: l10n,
                      money: money,
                      disableAnimations:
                          MediaQuery.maybeDisableAnimationsOf(context) ?? false,
                    ),
                    SanctuaryPerchedBird(
                      birdKey: const Key('twill_perched_mascot'),
                      assetPath: 'assets/mascots/sprites/twill/budgeted.png',
                      fallbackIcon: Icons.account_balance_wallet_rounded,
                      fallbackColor: twillAccent,
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                // Signature: 2-column Quick-Desk Card Pair (Notes + Lists & Packing)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _TwillDeskCard(
                        cardKey: const Key('twill_tool_notes'),
                        icon: Icons.notes_rounded,
                        iconColor: twillAccent,
                        title: l10n.tr('tab_notes'),
                        subtitle: l10n.tr('house_twill_notes_sub', {
                          'active': activeNotesCount,
                          'pinned': pinnedNotesCount,
                        }),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                const NotesListScreen(standalone: true),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _TwillDeskCard(
                        cardKey: const Key('twill_tool_lists'),
                        icon: Icons.checklist_rounded,
                        iconColor: AppColors.scoutAdaptive(context),
                        title: l10n.tr('house_twill_lists_title'),
                        subtitle: l10n.tr('house_twill_lists_sub', {
                          'count': activeListsCount,
                        }),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                const CollectionsListScreen(standalone: true),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                Padding(
                  padding: const EdgeInsets.only(left: 2, bottom: 8),
                  child: Text(
                    l10n.tr('house_twill_section'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ),

                SanctuaryHairlineRow(
                  rowKey: const Key('twill_tool_wishlist'),
                  icon: Icons.card_giftcard_outlined,
                  iconColor: AppColors.rooAdaptive(context),
                  title: l10n.tr('tab_wishlist'),
                  trailingValue: l10n.tr('house_twill_wishlist_sub', {
                    'count': pendingWishlistCount,
                  }),
                  trailingTabular: true,
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const WishlistScreen(standalone: true),
                    ),
                  ),
                ),
                SanctuaryHairlineRow(
                  rowKey: const Key('twill_tool_money'),
                  icon: Icons.account_balance_wallet_outlined,
                  iconColor: AppColors.sageAdaptive(context),
                  title: l10n.tr('house_twill_money_title'),
                  trailingValue: l10n.tr('house_twill_money_sub', {
                    'accounts': activeAccountsCount,
                    'budgets': activeBudgetsCount,
                  }),
                  trailingTabular: true,
                  showDivider: false,
                  dividerIndent: 40,
                  onTap: () => MoneyHubScreen.push(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoneyHeroCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required MoneyProvider? money,
    required bool disableAnimations,
  }) {
    final now = DateTime.now();
    final isPinLocked = money != null &&
        money.settings.requirePinForMoney &&
        !money.isPinUnlocked;
    final summary = money?.summaryForMonth(now.year, now.month);

    final balanceDisplay = isPinLocked
        ? '••••••'
        : (money != null
            ? money.formatAmount(money.combinedActiveBalanceMinor)
            : '0');

    final incomeDisplay = isPinLocked
        ? '••••'
        : (money != null && summary != null
            ? money.formatAmount(summary.totalIncomeMinor, compact: true)
            : '0');

    final expenseDisplay = isPinLocked
        ? '••••'
        : (money != null && summary != null
            ? money.formatAmount(summary.totalExpenseMinor, compact: true)
            : '0');

    int? totalBudgetLimitMinor;
    if (money != null && !isPinLocked) {
      final monthBudgets = money.budgets
          .where((b) => b.year == now.year && b.month == now.month)
          .toList();
      if (monthBudgets.isNotEmpty) {
        final overall = monthBudgets.where((b) => b.isOverallBudget).toList();
        if (overall.isNotEmpty) {
          totalBudgetLimitMinor = overall.first.limitMinor;
        } else {
          totalBudgetLimitMinor = monthBudgets.fold<int>(
            0,
            (sum, b) => sum + b.limitMinor,
          );
        }
      }
    }
    final budgetFraction = (totalBudgetLimitMinor != null &&
            totalBudgetLimitMinor > 0 &&
            summary != null)
        ? (summary.totalExpenseMinor / totalBudgetLimitMinor).clamp(0.0, 1.0)
        : null;

    const cardTextPrimary = Color(0xFFF7F5F0);
    const cardTextSecondary = Color(0xFFBDB8AE);
    const ochreAccent = AppColors.twillLight;

    return Container(
      key: const Key('twill_house_hero_card'),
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
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 88),
            child: BirdStatusPill(
              pillKey: const Key('twill_hero_status_pill'),
              label: isPinLocked
                  ? l10n.tr('house_twill_money_locked')
                  : l10n.tr('house_twill_hero_label'),
              dotColor: ochreAccent,
              textColor: cardTextPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            balanceDisplay,
            key: const Key('twill_hero_balance_text'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
              color: cardTextPrimary,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              BirdStatusPill(
                pillKey: const Key('twill_hero_income_pill'),
                label: '${l10n.tr('month_in')} $incomeDisplay',
                dotColor: AppColors.semanticSageLight,
                tabular: true,
                textColor: cardTextPrimary,
              ),
              BirdStatusPill(
                pillKey: const Key('twill_hero_expense_pill'),
                label: '${l10n.tr('month_out')} $expenseDisplay',
                dotColor: AppColors.rooLight,
                tabular: true,
                textColor: cardTextPrimary,
              ),
            ],
          ),
          if (budgetFraction != null) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.tr('house_twill_budget_label'),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: cardTextSecondary,
                  ),
                ),
                Text(
                  '${(budgetFraction * 100).round()}%',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: cardTextPrimary,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: budgetFraction,
                minHeight: 3.5,
                backgroundColor: Colors.white.withValues(alpha: 0.14),
                valueColor: const AlwaysStoppedAnimation<Color>(ochreAccent),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('twill_hero_add_expense_btn'),
                  onPressed: () {
                    if (isPinLocked) {
                      MoneyHubScreen.push(context);
                    } else {
                      showMoneyTransactionSheet(
                        context,
                        initialType: MoneyTransactionType.expense,
                      );
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: ochreAccent,
                    foregroundColor: const Color(0xFF1C1B22),
                    elevation: 0,
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(Icons.north_east_rounded, size: 17),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.tr('house_twill_add_expense'),
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextButton.icon(
                  key: const Key('twill_hero_open_money_btn'),
                  onPressed: () => MoneyHubScreen.push(context),
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.10),
                    foregroundColor: cardTextPrimary,
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 17,
                    color: ochreAccent,
                  ),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.tr('house_twill_open_money'),
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: cardTextPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
          ),
        ),
      ),
    );
  }
}

class _TwillDeskCard extends StatelessWidget {
  final Key cardKey;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _TwillDeskCard({
    required this.cardKey,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final twillAccent = AppColors.twillAdaptive(context);
    return Container(
      key: cardKey,
      constraints: const BoxConstraints(minHeight: 102),
      decoration: AppColors.sanctuaryHeroCardDecoration(context, radius: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    twillAccent.withValues(alpha: isDark ? 0.11 : 0.07),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, size: 22, color: iconColor),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary(context),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
