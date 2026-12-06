import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/routine_item.dart';
import '../../../providers/routine_provider.dart';
import '../../widgets/mascot_milestone_stamp_overlay.dart';
import '../../widgets/sanctuary_roo_controls.dart';

class RoutinesScreen extends StatelessWidget {
  final bool embedded;

  const RoutinesScreen({
    super.key,
    this.embedded = false,
  });

  static void showAddRoutineSheet(
    BuildContext context, {
    RoutineItem? existing,
  }) {
    final titleController = TextEditingController(text: existing?.title ?? '');
    final descController =
        TextEditingController(text: existing?.description ?? '');
    final List<TextEditingController> stepControllers = existing != null &&
            existing.steps.isNotEmpty
        ? existing.steps.map((s) => TextEditingController(text: s)).toList()
        : [
            TextEditingController(),
            TextEditingController(),
            TextEditingController(),
          ];
    RoutineType type = existing?.type ?? RoutineType.morning;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final l10n = sheetCtx.l10n;
            final coral = AppColors.rooAdaptive(sheetCtx);

            final typeIndex = switch (type) {
              RoutineType.morning => 0,
              RoutineType.evening => 1,
              RoutineType.custom => 2,
            };

            return Container(
              padding: EdgeInsets.only(
                top: 12,
                left: 20,
                right: 20,
                bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom + 22,
              ),
              decoration: BoxDecoration(
                color: AppColors.sheetSurface(sheetCtx),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: AppColors.scrimHandle(sheetCtx),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.tr('roo_p5_new_routine'),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary(sheetCtx),
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              final t = titleController.text.trim();
                              final steps = stepControllers
                                  .map((c) => c.text.trim())
                                  .where((s) => s.isNotEmpty)
                                  .toList();

                              if (t.isNotEmpty && steps.isNotEmpty) {
                                final rp = Provider.of<RoutineProvider>(
                                  sheetCtx,
                                  listen: false,
                                );
                                if (existing != null) {
                                  rp.updateRoutine(
                                    existing.copyWith(
                                      title: t,
                                      description: descController.text.trim(),
                                      type: type,
                                      steps: steps,
                                    ),
                                  );
                                } else {
                                  rp.addRoutine(
                                    RoutineItem(
                                      id: const Uuid().v4(),
                                      title: t,
                                      description: descController.text.trim(),
                                      type: type,
                                      steps: steps,
                                      createdAt: DateTime.now(),
                                    ),
                                  );
                                }
                                Navigator.of(sheetCtx).pop();
                              }
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: coral,
                              minimumSize: const Size(48, 44),
                            ),
                            child: Text(
                              l10n.tr('save'),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: coral,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SanctuarySegmentedFilterBar(
                        labels: [
                          l10n.tr('roo_p5_routine_morning'),
                          l10n.tr('roo_p5_routine_evening'),
                          l10n.tr('roo_p5_routine_custom'),
                        ],
                        selectedIndex: typeIndex,
                        onSelected: (idx) {
                          setSheetState(() {
                            type = switch (idx) {
                              0 => RoutineType.morning,
                              1 => RoutineType.evening,
                              _ => RoutineType.custom,
                            };
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: titleController,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.tr('roo_p5_routine_name_field'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: descController,
                        style: const TextStyle(fontSize: 13.5),
                        decoration: InputDecoration(
                          labelText: l10n.tr('roo_p5_routine_desc_field'),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l10n.tr('roo_p5_routine_steps_label'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary(sheetCtx),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              setSheetState(() {
                                stepControllers.add(TextEditingController());
                              });
                            },
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: Text(
                              l10n.tr('roo_p5_routine_add_step'),
                              style: const TextStyle(fontSize: 12),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: coral,
                              minimumSize: const Size(48, 36),
                            ),
                          ),
                        ],
                      ),
                      for (var i = 0; i < stepControllers.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: TextField(
                            controller: stepControllers[i],
                            style: const TextStyle(fontSize: 13.5),
                            decoration: InputDecoration(
                              hintText: l10n.tr(
                                'roo_p5_routine_step_n',
                                {'n': i + 1},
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
      },
    );
  }

  Widget _buildOpenRoutineBlock(
    BuildContext context, {
    required RoutineItem routine,
    required RoutineProvider routineProvider,
  }) {
    final coral = AppColors.rooAdaptive(context);
    final sage = AppColors.sageAdaptive(context);
    final activeBarColor = routine.isCompletedToday ? sage : coral;

    return Padding(
      key: Key('routine_card_${routine.id}'),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onLongPress: () => _showRoutineMenu(context, routine, routineProvider),
            borderRadius: BorderRadius.circular(8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        routine.title,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      if (routine.description.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          routine.description,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.3,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (routine.streakCount > 0) ...[
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.local_fire_department_rounded,
                          size: 14,
                          color: coral,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${routine.streakCount}d',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary(context),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Ultra-thin 3dp smoothly sliding progress bar (shifts to sage at 100%)
          OpenCanvasSlimProgressBar(
            barKey: Key('routine_progress_${routine.id}'),
            progress: routine.progress,
            activeColor: activeBarColor,
            height: 3.0,
          ),
          const SizedBox(height: 6),

          // Steps with petite 19dp circular spring check rings inside 48dp targets
          ...routine.steps.asMap().entries.map((entry) {
            final idx = entry.key;
            final stepText = entry.value;
            final isChecked = routine.completedStepIndices.contains(idx);

            Future<void> handleStepToggle() async {
              HapticFeedback.lightImpact();
              final milestone =
                  await routineProvider.toggleStep(routine.id, idx);
              if (milestone != null && context.mounted) {
                MascotMilestoneStampOverlay.showRooOnFire(
                  context,
                  routineTitle: routine.title,
                  streakDays: milestone,
                );
              }
            }

            return InkWell(
              onTap: handleStepToggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 46),
                child: Row(
                  children: [
                    Transform.translate(
                      offset: const Offset(-12, 0),
                      child: SanctuaryCircularCheckRing(
                        ringKey: Key('routine_step_ring_${routine.id}_$idx'),
                        isChecked: isChecked,
                        activeColor: activeBarColor,
                        circleSize: 19,
                        tapTargetSize: 48,
                        semanticLabel: stepText,
                        onTap: handleStepToggle,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        stepText,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          decoration:
                              isChecked ? TextDecoration.lineThrough : null,
                          color: isChecked
                              ? AppColors.textMuted(context)
                              : AppColors.textPrimary(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  void _showRoutineMenu(
    BuildContext context,
    RoutineItem routine,
    RoutineProvider provider,
  ) {
    HapticFeedback.mediumImpact();
    final l10n = context.l10n;
    final coral = AppColors.rooAdaptive(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.sheetSurface(context),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                Icons.edit_outlined,
                color: AppColors.textPrimary(ctx),
              ),
              title: Text(l10n.tr('edit')),
              onTap: () {
                Navigator.pop(ctx);
                showAddRoutineSheet(context, existing: routine);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded, color: coral),
              title: Text(
                l10n.tr('delete'),
                style: TextStyle(color: coral),
              ),
              onTap: () {
                Navigator.pop(ctx);
                provider.deleteRoutine(routine.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final routineProvider = Provider.of<RoutineProvider>(context);
    final routines = routineProvider.routines;
    final canvasBg = AppColors.openCanvas(context);
    final coral = AppColors.rooAdaptive(context);
    final isEmbedded =
        embedded || DefaultTabController.maybeOf(context) != null;

    final morning =
        routines.where((r) => r.type == RoutineType.morning).toList();
    final evening =
        routines.where((r) => r.type == RoutineType.evening).toList();
    final custom = routines.where((r) => r.type == RoutineType.custom).toList();

    final groups = <(String, List<RoutineItem>)>[
      if (morning.isNotEmpty)
        (l10n.tr('roo_p5_routine_morning').toUpperCase(), morning),
      if (evening.isNotEmpty)
        (l10n.tr('roo_p5_routine_evening').toUpperCase(), evening),
      if (custom.isNotEmpty)
        (l10n.tr('roo_p5_routine_custom').toUpperCase(), custom),
    ];

    final body = routines.isEmpty
        ? Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 76,
                    height: 76,
                    child: Image.asset(
                      'assets/mascots/sprites/roo/quiet_day.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.repeat_rounded,
                        size: 40,
                        color: coral,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.tr('roo_p5_no_routines'),
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.tr('roo_p5_no_routines_sub'),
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
        : ListView(
            padding: const EdgeInsets.only(top: 10, bottom: 36),
            children: [
              for (var g = 0; g < groups.length; g++) ...[
                Padding(
                  padding: EdgeInsets.fromLTRB(20, g == 0 ? 6 : 18, 20, 4),
                  child: Text(
                    groups[g].$1,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: AppColors.textMuted(context),
                    ),
                  ),
                ),
                for (var i = 0; i < groups[g].$2.length; i++) ...[
                  _buildOpenRoutineBlock(
                    context,
                    routine: groups[g].$2[i],
                    routineProvider: routineProvider,
                  ),
                  const OpenCanvasHairline(indent: 20),
                ],
              ],
            ],
          );

    if (isEmbedded) {
      return ColoredBox(
        key: const Key('routines_screen'),
        color: canvasBg,
        child: body,
      );
    }

    return Scaffold(
      key: const Key('routines_screen'),
      backgroundColor: canvasBg,
      appBar: AppBar(
        backgroundColor: canvasBg,
        title: Text(l10n.tr('tab_routines')),
        actions: [
          OpenCanvasTopAddButton(
            buttonKey: const Key('routines_top_add_btn'),
            tooltip: l10n.tr('roo_p5_new_routine'),
            onPressed: () => showAddRoutineSheet(context),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: body,
    );
  }
}
