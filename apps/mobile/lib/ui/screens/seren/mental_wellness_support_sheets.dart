import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/mental_wellness_models.dart';
import '../../../data/models/seren_relaxation_models.dart';
import '../../../providers/break_the_cycle_provider.dart';
import '../../../providers/hydration_provider.dart';
import '../../../providers/journal_provider.dart';
import '../../../providers/seren_relaxation_provider.dart';
import 'mental_wellness_level2_sheets.dart';
import 'mental_wellness_sheets.dart';
import 'seren_breathing_screen.dart';
import 'seren_relaxation_screen.dart';

IconData comfortKitIconForKind(ComfortKitItemKind kind) {
  switch (kind) {
    case ComfortKitItemKind.soundscape:
      return Icons.water_drop_rounded;
    case ComfortKitItemKind.breathing:
      return Icons.air_rounded;
    case ComfortKitItemKind.grounding:
      return Icons.filter_5_rounded;
    case ComfortKitItemKind.encouragementNote:
    case ComfortKitItemKind.gratitudePebble:
      return Icons.favorite_border_rounded;
    case ComfortKitItemKind.reading:
      return Icons.menu_book_rounded;
    case ComfortKitItemKind.echoMemory:
      return Icons.auto_awesome_rounded;
    case ComfortKitItemKind.comfortPhoto:
      return Icons.photo_outlined;
    case ComfortKitItemKind.externalBookmark:
      return Icons.bookmark_border_rounded;
  }
}

void _showSupportToast(BuildContext context, String msg) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: AppColors.adaptive(
        context,
        dark: AppColors.darkCardElevated,
        light: AppColors.lightTextPrimary,
      ),
      duration: const Duration(seconds: 2),
    ),
  );
}

Future<void> handleComfortKitItemTap(
  BuildContext context, {
  required BreakTheCycleProvider btc,
  required ComfortKitItem item,
  required String titleText,
  required SerenRelaxationProvider? seren,
  void Function(String)? onToast,
}) async {
  final l10n = context.l10n;
  void notify(String text) {
    if (onToast != null) {
      onToast(text);
    } else {
      _showSupportToast(context, text);
    }
  }

  switch (item.kind) {
    case ComfortKitItemKind.soundscape:
      if (seren != null) {
        await seren.playSingleSound(item.referenceId ?? 'rain');
      }
      if (context.mounted) {
        notify(titleText);
      }
      break;
    case ComfortKitItemKind.breathing:
      await SerenBreathingScreen.open(context, btc: btc);
      break;
    case ComfortKitItemKind.grounding:
      await SensoryGroundingSheet.show(context, btc: btc);
      break;
    case ComfortKitItemKind.reading:
      if (seren != null && item.referenceId != null) {
        final match = SerenRelaxationCatalog.readings
            .where((r) => r.id == item.referenceId)
            .toList();
        if (match.isNotEmpty) {
          await seren.openReadingItem(match.first.id);
        }
      }
      if (!context.mounted) return;
      notify(l10n.tr('mw_l2_open_story_toast', {'title': titleText}));
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const SerenRelaxationScreen(initialTabIndex: 2),
        ),
      );
      break;
    case ComfortKitItemKind.echoMemory:
    case ComfortKitItemKind.comfortPhoto:
    case ComfortKitItemKind.externalBookmark:
    case ComfortKitItemKind.encouragementNote:
    case ComfortKitItemKind.gratitudePebble:
      await showComfortItemPreviewDialog(context, item);
      break;
  }
}

Future<void> showSmallNextStepPickerSheet(
  BuildContext context, {
  required BreakTheCycleProvider btc,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      final l10n = sheetCtx.l10n;
      final serenAccent = AppColors.serenAdaptive(sheetCtx);
      return Container(
        key: const Key('mw_small_step_sheet'),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetCtx).size.height * 0.78,
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(sheetCtx).padding.bottom + 20,
        ),
        decoration: BoxDecoration(
          color: AppColors.sheetSurface(sheetCtx),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.directions_walk_rounded, color: serenAccent, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.tr('mw_small_step_title'),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary(sheetCtx),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(sheetCtx).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              l10n.tr('mw_small_step_subtitle'),
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary(sheetCtx),
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: SmallNextStepOption.catalog.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  thickness: 0.5,
                  color: AppColors.divider(sheetCtx),
                ),
                itemBuilder: (ctx, index) {
                  final step = SmallNextStepOption.catalog[index];
                  return InkWell(
                    key: Key('mw_small_step_${step.id}'),
                    onTap: () async {
                      Navigator.of(sheetCtx).pop();
                      if (!context.mounted) return;
                      if (step.id == 'write_one_concern') {
                        await EphemeralWritingSheet.show(
                          context,
                          btc: btc,
                          initialMode: EphemeralWritingMode.letItOut,
                        );
                        await btc.recordSmallNextStepChosen(step.id);
                        return;
                      }
                      if (step.logsHydrationGlass) {
                        try {
                          await Provider.of<HydrationProvider>(
                            context,
                            listen: false,
                          ).addGlass();
                        } catch (_) {}
                      }
                      await btc.recordSmallNextStepChosen(step.id);
                      if (!context.mounted) return;
                      _showSupportToast(
                        context,
                        l10n.tr('mw_small_step_chosen_toast', {
                          'step': l10n.tr(step.titleKey),
                        }),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Icon(step.icon, size: 20, color: serenAccent),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.tr(step.titleKey),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary(ctx),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.tr(step.subtitleKey),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary(ctx),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: AppColors.textSecondary(ctx),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

Future<void> showEnvironmentResetPickerSheet(
  BuildContext context, {
  required BreakTheCycleProvider btc,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      final l10n = sheetCtx.l10n;
      final serenAccent = AppColors.serenAdaptive(sheetCtx);
      return Container(
        key: const Key('mw_env_reset_sheet'),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetCtx).size.height * 0.78,
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(sheetCtx).padding.bottom + 20,
        ),
        decoration: BoxDecoration(
          color: AppColors.sheetSurface(sheetCtx),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.meeting_room_outlined, color: serenAccent, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.tr('btc_env_reset_title'),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary(sheetCtx),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(sheetCtx).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              l10n.tr('btc_env_reset_subtitle'),
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary(sheetCtx),
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: EnvironmentResetSpec.catalog.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  thickness: 0.5,
                  color: AppColors.divider(sheetCtx),
                ),
                itemBuilder: (ctx, index) {
                  final env = EnvironmentResetSpec.catalog[index];
                  return InkWell(
                    key: Key('btc_env_${env.id}'),
                    onTap: () async {
                      Navigator.of(sheetCtx).pop();
                      await btc.recordEnvironmentResetTried(env.id);
                      if (!context.mounted) return;
                      _showSupportToast(
                        context,
                        l10n.tr('btc_action_tried_toast', {
                          'item': l10n.tr(env.titleKey),
                        }),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Icon(env.icon, size: 20, color: serenAccent),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.tr(env.titleKey),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary(ctx),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.tr(env.subtitleKey),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary(ctx),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.check_circle_outline_rounded,
                            size: 18,
                            color: serenAccent,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

Future<void> showMyWhyViewerSheet(
  BuildContext context, {
  required BreakTheCycleProvider btc,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      return AnimatedBuilder(
        animation: btc,
        builder: (ctx, _) {
          final l10n = ctx.l10n;
          final serenAccent = AppColors.serenAdaptive(ctx);
          final commitments = btc.commitments;
          return Container(
            key: const Key('mw_my_why_sheet'),
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.78,
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).padding.bottom + 20,
            ),
            decoration: BoxDecoration(
              color: AppColors.sheetSurface(ctx),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.favorite_outline_rounded,
                        color: serenAccent, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('btc_commitments_title'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(ctx),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (commitments.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      l10n.tr('ch_my_why_empty_hint'),
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: AppColors.textSecondary(ctx),
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: commitments.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        thickness: 0.5,
                        color: AppColors.divider(ctx),
                      ),
                      itemBuilder: (_, idx) {
                        final goal = commitments[idx];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${l10n.tr(goal.intention.translationKey)} • ${goal.behaviorTitle}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary(ctx),
                                ),
                              ),
                              if (goal.myWhy.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  goal.myWhy,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    height: 1.4,
                                    color: AppColors.textSecondary(ctx),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => showCommitmentEditorDialog(ctx, btc),
                  style: FilledButton.styleFrom(
                    backgroundColor: serenAccent,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(l10n.tr('btc_add_commitment_btn')),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

Future<void> showQuickComfortKitSheet(
  BuildContext context, {
  required BreakTheCycleProvider btc,
  required SerenRelaxationProvider? seren,
  VoidCallback? onOpenFullComfortKit,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      return AnimatedBuilder(
        animation: btc,
        builder: (ctx, _) {
          final l10n = ctx.l10n;
          final serenAccent = AppColors.serenAdaptive(ctx);
          final items = btc.pinnedComfortKitItems;
          return Container(
            key: const Key('mw_quick_comfort_kit_sheet'),
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.80,
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).padding.bottom + 20,
            ),
            decoration: BoxDecoration(
              color: AppColors.sheetSurface(ctx),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.spa_outlined, color: serenAccent, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('mw_comfort_kit_title'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(ctx),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Text(
                  l10n.tr('mw_comfort_kit_subtitle'),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary(ctx),
                  ),
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      thickness: 0.5,
                      color: AppColors.divider(ctx),
                    ),
                    itemBuilder: (_, idx) {
                      final item = items[idx];
                      final titleText =
                          item.isCustomNote ? item.title : l10n.tr(item.title);
                      final subText = item.isCustomNote
                          ? item.subtitle
                          : l10n.tr(item.subtitle);
                      return InkWell(
                        onTap: () async {
                          Navigator.of(ctx).pop();
                          if (!context.mounted) return;
                          await handleComfortKitItemTap(
                            context,
                            btc: btc,
                            item: item,
                            titleText: titleText,
                            seren: seren,
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              Icon(
                                comfortKitIconForKind(item.kind),
                                color: serenAccent,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      titleText,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary(ctx),
                                      ),
                                    ),
                                    if (subText.isNotEmpty)
                                      Text(
                                        subText,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary(ctx),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: AppColors.textSecondary(ctx),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (onOpenFullComfortKit != null) ...[
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      onOpenFullComfortKit();
                    },
                    style: TextButton.styleFrom(
                      backgroundColor: serenAccent.withValues(alpha: 0.12),
                      foregroundColor: AppColors.textPrimary(ctx),
                      minimumSize: const Size(48, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    icon: Icon(Icons.bookmarks_outlined,
                        size: 18, color: serenAccent),
                    label: Text(l10n.tr('ch_open_full_comfort_kit')),
                  ),
                ],
              ],
            ),
          );
        },
      );
    },
  );
}

Future<void> showEchoGratitudePebbleDialog(
  BuildContext context, {
  required JournalProvider? journal,
}) async {
  final l10n = context.l10n;
  final pebble = journal?.pickRandomGratitudePebble();
  if (pebble == null) {
    _showSupportToast(context, l10n.tr('mw_no_pebbles_yet'));
    return;
  }
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.sheetSurface(ctx),
      title: Text(pebble.entryTitle),
      content: Text(pebble.note),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(l10n.tr('btc_common_close')),
        ),
      ],
    ),
  );
}
