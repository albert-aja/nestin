import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/user_preferences.dart';
import '../../providers/settings_provider.dart';

/// Modal bottom sheet allowing users to customize the long-press micro-action
/// for each of the 6 companion rooms on `NestTreehouseScreen` (applies to both
/// 2×3 Rooms Grid and Cutaway Treehouse Scene views).
class TreehouseLongPressPickerSheet extends StatelessWidget {
  const TreehouseLongPressPickerSheet({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.selectionClick();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const TreehouseLongPressPickerSheet(),
    );
  }

  static Color _accentForBird(BuildContext context, TreehouseBirdRoom bird) =>
      switch (bird) {
        TreehouseBirdRoom.roo => AppColors.rooAdaptive(context),
        TreehouseBirdRoom.scout => AppColors.scoutAdaptive(context),
        TreehouseBirdRoom.seren => AppColors.serenAdaptive(context),
        TreehouseBirdRoom.pippin => AppColors.pippinAdaptive(context),
        TreehouseBirdRoom.twill => AppColors.twillAdaptive(context),
        TreehouseBirdRoom.echo => AppColors.echoAdaptive(context),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.watch<SettingsProvider>();
    final media = MediaQuery.of(context);
    final maxHeight = media.size.height * 0.86;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          key: const Key('treehouse_long_press_picker_sheet'),
          decoration: BoxDecoration(
            color: AppColors.sheetSurface(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.scrimHandle(context),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 10, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.tr('treehouse_lp_sheet_title'),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(context),
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.tr('treehouse_lp_sheet_subtitle'),
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      key: const Key('treehouse_lp_reset_btn'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: settings.hasCustomTreehouseLongPressActions
                          ? () async {
                              HapticFeedback.lightImpact();
                              await settings.resetTreehouseLongPressActions();
                              if (!context.mounted) return;
                              ScaffoldMessenger.maybeOf(context)
                                ?..clearSnackBars()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      l10n.tr('treehouse_lp_reset_toast'),
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                            }
                          : null,
                      child: Text(
                        l10n.tr('treehouse_lp_reset_btn'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const Key('treehouse_lp_close_btn'),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(
                        Icons.close_rounded,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  shrinkWrap: true,
                  itemCount: TreehouseBirdRoom.values.length +
                      (settings.hasDismissedTreehouseMicroActionCoachmark
                          ? 1
                          : 0),
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (index >= TreehouseBirdRoom.values.length) {
                      return Align(
                        alignment: Alignment.center,
                        child: TextButton.icon(
                          key: const Key('treehouse_lp_restore_coachmark_btn'),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            foregroundColor: AppColors.primaryAdaptive(context),
                          ),
                          onPressed: () async {
                            HapticFeedback.selectionClick();
                            await settings.resetTreehouseMicroActionCoachmark();
                            if (!context.mounted) return;
                            ScaffoldMessenger.maybeOf(context)
                              ?..clearSnackBars()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    l10n.tr(
                                      'treehouse_lp_coachmark_restored_toast',
                                    ),
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                          },
                          icon: const Icon(
                            Icons.lightbulb_outline_rounded,
                            size: 18,
                          ),
                          label: Text(
                            l10n.tr('treehouse_lp_show_coachmark_btn'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    }

                    final bird = TreehouseBirdRoom.values[index];
                    final selectedAction =
                        settings.treehouseLongPressActionFor(bird);
                    final accent = _accentForBird(context, bird);

                    return _BirdLongPressCard(
                      bird: bird,
                      selectedAction: selectedAction,
                      accent: accent,
                      l10n: l10n,
                      onSelect: (action) {
                        HapticFeedback.selectionClick();
                        settings.setTreehouseLongPressAction(bird, action);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BirdLongPressCard extends StatelessWidget {
  final TreehouseBirdRoom bird;
  final TreehouseLongPressAction selectedAction;
  final Color accent;
  final AppLocalizations l10n;
  final ValueChanged<TreehouseLongPressAction> onSelect;

  const _BirdLongPressCard({
    required this.bird,
    required this.selectedAction,
    required this.accent,
    required this.l10n,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final wash = AppColors.heroWashForAccent(context, accent);

    return Container(
      key: Key('treehouse_lp_card_${bird.id}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.elevatedSurface(context),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: wash,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Image.asset(
                  bird.avatarSpriteAsset,
                  width: 28,
                  height: 28,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Icon(
                    Icons.pets_rounded,
                    size: 18,
                    color: accent,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bird.displayName,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    Text(
                      l10n.tr(bird.subtitleKey),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: bird.availableActions.map((action) {
              final isSelected = action == selectedAction;
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  key: Key('treehouse_lp_chip_${bird.id}_${action.name}'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onSelect(action),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? wash
                            : AppColors.cardSurface(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? accent.withValues(alpha: 0.55)
                              : AppColors.border(context),
                          width: isSelected ? 1.2 : 1.0,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            action.icon,
                            size: 16,
                            color: isSelected
                                ? accent
                                : AppColors.textSecondary(context),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              action.localizedLabel(l10n),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected
                                    ? accent
                                    : AppColors.textPrimary(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
