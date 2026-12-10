import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/wishlist_item.dart';
import '../../../data/models/alarm_category.dart';
import '../../../data/models/task_item.dart';
import '../../../providers/collection_provider.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../../widgets/swipe_action_card.dart';
import '../nest/bird_house_shared.dart';

class WishlistScreen extends StatelessWidget {
  final bool standalone;

  const WishlistScreen({super.key, this.standalone = false});

  Color _priorityColor(BuildContext context, TaskPriority priority) {
    return switch (priority) {
      TaskPriority.urgent => AppColors.error,
      TaskPriority.high => AppColors.rooAdaptive(context),
      TaskPriority.medium => AppColors.twillAdaptive(context),
      TaskPriority.low => AppColors.sageAdaptive(context),
    };
  }

  void _showAddWishlistDialog(BuildContext context) {
    final l10n = context.l10n;
    final twillAccent = AppColors.twillAdaptive(context);
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final priceController = TextEditingController();
    TaskPriority priority = TaskPriority.medium;
    AlarmCategory category = AlarmCategory.fromType(AlarmCategoryType.personal);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheetSurface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  14,
                  20,
                  MediaQuery.viewInsetsOf(sheetCtx).bottom + 20,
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
                            color: AppColors.scrimHandle(sheetCtx),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        l10n.tr('w4_wishlist_add'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary(sheetCtx),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: titleController,
                        autofocus: true,
                        decoration: sanctuarySoftInputDecoration(
                          sheetCtx,
                          focusColor: twillAccent,
                          labelText: l10n.tr('w4_wishlist_item_name'),
                          prefixIcon: Icons.card_giftcard_outlined,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: descController,
                        decoration: sanctuarySoftInputDecoration(
                          sheetCtx,
                          focusColor: twillAccent,
                          labelText: l10n.tr('w4_wishlist_desc'),
                          prefixIcon: Icons.notes_rounded,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: sanctuarySoftInputDecoration(
                          sheetCtx,
                          focusColor: twillAccent,
                          labelText: l10n.tr('w4_wishlist_est_price'),
                          prefixIcon: Icons.payments_outlined,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        l10n.tr('priority_2'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary(sheetCtx),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (var i = 0; i < TaskPriority.values.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(
                              child: Builder(
                                builder: (_) {
                                  final p = TaskPriority.values[i];
                                  final isSelected = priority == p;
                                  return InkWell(
                                    onTap: () =>
                                        setSheetState(() => priority = p),
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      alignment: Alignment.center,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? twillAccent
                                            : AppColors.recessedSurface(
                                                sheetCtx,
                                              ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        l10n.tr(p.name),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: isSelected
                                              ? Colors.white
                                              : AppColors.textPrimary(sheetCtx),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: () {
                          final t = titleController.text.trim();
                          final price = double.tryParse(
                            priceController.text.trim(),
                          );
                          if (t.isNotEmpty) {
                            Provider.of<CollectionProvider>(
                              context,
                              listen: false,
                            ).addWishlistItem(
                              WishlistItem(
                                id: const Uuid().v4(),
                                title: t,
                                description: descController.text.trim(),
                                targetPrice: price,
                                priority: priority,
                                category: category,
                                createdAt: DateTime.now(),
                              ),
                            );
                            Navigator.of(ctx).pop();
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: twillAccent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: Text(
                          l10n.tr('w4_wishlist_add'),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _toggleWishlistWithUndo(
    BuildContext context,
    CollectionProvider provider,
    WishlistItem item,
  ) async {
    final l10n = context.l10n;
    final snapshot = item;
    final originalIndex = provider.indexOfWishlistItem(item.id);
    await provider.toggleWishlistPurchased(item.id);
    if (!context.mounted) return;
    showUndoSnackBar(
      context: context,
      message: item.isPurchased
          ? l10n.tr('w4_wishlist_moved_pending', {'title': item.title})
          : l10n.tr('w4_wishlist_marked_acquired', {'title': item.title}),
      color: item.isPurchased
          ? AppColors.scoutAdaptive(context)
          : AppColors.sageAdaptive(context),
      icon: item.isPurchased
          ? Icons.replay_rounded
          : Icons.check_circle_rounded,
      onUndo: () =>
          provider.restoreWishlistItem(snapshot, index: originalIndex),
    );
  }

  Future<void> _deleteWishlistWithUndo(
    BuildContext context,
    CollectionProvider provider,
    WishlistItem item,
  ) async {
    final l10n = context.l10n;
    final snapshot = item;
    final originalIndex = provider.indexOfWishlistItem(item.id);
    await provider.deleteWishlistItem(item.id);
    if (!context.mounted) return;
    showUndoSnackBar(
      context: context,
      message: l10n.tr('deleted_item_toast', {'title': item.title}),
      color: AppColors.rooAdaptive(context),
      icon: Icons.delete_outline_rounded,
      onUndo: () =>
          provider.restoreWishlistItem(snapshot, index: originalIndex),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = Provider.of<CollectionProvider>(context);
    final items = provider.wishlist;
    final twillAccent = AppColors.twillAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);
    final pendingCount = items.where((i) => !i.isPurchased).length;
    final acquiredCount = items.length - pendingCount;

    final bodyContent = Column(
      children: [
        if (standalone)
          SanctuaryInnerHeader(
            backButtonKey: const Key('wishlist_back_btn'),
            title: l10n.tr('tab_wishlist'),
            actions: [
              sanctuarySculptedAddButton(
                context: context,
                buttonKey: const Key('wishlist_header_add_btn'),
                accentColor: twillAccent,
                tooltip: l10n.tr('w4_wishlist_add'),
                onPressed: () => _showAddWishlistDialog(context),
              ),
            ],
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      BirdStatusPill(
                        label: l10n.tr(
                          'w4_wishlist_pending_tab',
                          {'count': pendingCount},
                        ),
                        dotColor: twillAccent,
                        tabular: true,
                      ),
                      BirdStatusPill(
                        label: l10n.tr(
                          'w4_wishlist_acquired_tab',
                          {'count': acquiredCount},
                        ),
                        dotColor: sageAccent,
                        tabular: true,
                      ),
                    ],
                  ),
                ),
                sanctuarySculptedAddButton(
                  context: context,
                  buttonKey: const Key('wishlist_header_add_btn'),
                  accentColor: twillAccent,
                  tooltip: l10n.tr('w4_wishlist_add'),
                  onPressed: () => _showAddWishlistDialog(context),
                ),
              ],
            ),
          ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.card_giftcard_outlined,
                          size: 44,
                          color: twillAccent,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.tr('w4_wishlist_empty'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.tr('w4_wishlist_empty_sub'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final prioColor = _priorityColor(context, item.priority);

                    return SwipeActionCard(
                      key: ValueKey('wishlist_swipe_${item.id}'),
                      dismissKey: ValueKey('wishlist_${item.id}'),
                      borderRadius: 20,
                      swipeRightStyle: item.isPurchased
                          ? SwipeActionStyle(
                              label: l10n.tr('pending'),
                              icon: Icons.replay_rounded,
                              color: AppColors.scoutAdaptive(context),
                            )
                          : SwipeActionStyle(
                              label: l10n.tr('done'),
                              icon: Icons.check_circle_rounded,
                              color: sageAccent,
                            ),
                      swipeLeftStyle: SwipeActionStyle(
                        label: l10n.tr('delete'),
                        icon: Icons.delete_outline_rounded,
                        color: AppColors.rooAdaptive(context),
                      ),
                      onSwipeRight: () =>
                          _toggleWishlistWithUndo(context, provider, item),
                      onSwipeLeft: () =>
                          _deleteWishlistWithUndo(context, provider, item),
                      child: Container(
                        decoration: sanctuarySurfaceDecoration(
                          context,
                          radius: 20,
                        ),
                        padding: const EdgeInsets.fromLTRB(6, 10, 12, 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                provider.toggleWishlistPurchased(item.id);
                              },
                              borderRadius: BorderRadius.circular(999),
                              child: SizedBox(
                                width: 48,
                                height: 48,
                                child: Center(
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: item.isPurchased
                                          ? sageAccent
                                          : Colors.transparent,
                                      border: Border.all(
                                        color: item.isPurchased
                                            ? sageAccent
                                            : twillAccent.withValues(
                                                alpha: 0.65,
                                              ),
                                        width: 1.8,
                                      ),
                                    ),
                                    child: item.isPurchased
                                        ? const Icon(
                                            Icons.check_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.title,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            decoration: item.isPurchased
                                                ? TextDecoration.lineThrough
                                                : null,
                                            color: item.isPurchased
                                                ? AppColors.textSecondary(
                                                    context,
                                                  )
                                                : AppColors.textPrimary(
                                                    context,
                                                  ),
                                          ),
                                        ),
                                      ),
                                      if (item.targetPrice != null) ...[
                                        const SizedBox(width: 8),
                                        Text(
                                          item.formattedPrice(),
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: twillAccent,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (item.description.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      item.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.textSecondary(context),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      BirdStatusPill(
                                        label: l10n.tr(item.priority.name),
                                        dotColor: prioColor,
                                      ),
                                      BirdStatusPill(
                                        label: l10n.categoryName(
                                          item.category.type,
                                        ),
                                        dotColor: item.category.color,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );

    if (!standalone) {
      return Scaffold(
        backgroundColor: AppColors.scaffoldBg(context),
        body: bodyContent,
      );
    }

    return Scaffold(
      key: const Key('wishlist_screen'),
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
          SafeArea(child: bodyContent),
        ],
      ),
    );
  }
}

