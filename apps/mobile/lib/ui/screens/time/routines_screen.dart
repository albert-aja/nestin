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
  const RoutinesScreen({super.key});

  InputDecoration _warmInput(
    BuildContext context, {
    String? label,
    String? hint,
    IconData? prefixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: AppColors.recessedSurface(context),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, size: 19, color: AppColors.textSecondary(context))
          : null,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      isDense: true,
    );
  }

  void _showAddRoutineDialog(BuildContext context) {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final List<TextEditingController> stepControllers = [
      TextEditingController(),
      TextEditingController(),
      TextEditingController(),
    ];
    RoutineType type = RoutineType.morning;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final l10n = context.l10n;
            final rooAccent = AppColors.rooAdaptive(context);

            final typeIndex = switch (type) {
              RoutineType.morning => 0,
              RoutineType.evening => 1,
              RoutineType.custom => 2,
            };

            return Container(
              padding: EdgeInsets.only(
                top: 12,
                left: 18,
                right: 18,
                bottom: MediaQuery.of(context).viewInsets.bottom + 22,
              ),
              decoration: BoxDecoration(
                color: AppColors.sheetSurface(context),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: AppColors.scrimHandle(context),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            l10n.tr('roo_p5_new_routine'),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                        ),
                        IconButton(
                          constraints:
                              const BoxConstraints(minWidth: 48, minHeight: 48),
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.of(context).pop(),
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
                      decoration: _warmInput(
                        context,
                        label: l10n.tr('roo_p5_routine_name_field'),
                        prefixIcon: Icons.wb_sunny_outlined,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descController,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: _warmInput(
                        context,
                        label: l10n.tr('roo_p5_routine_desc_field'),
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
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary(context),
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
                            foregroundColor: rooAccent,
                            minimumSize: const Size(48, 36),
                          ),
                        ),
                      ],
                    ),
                    for (var i = 0; i < stepControllers.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TextField(
                          controller: stepControllers[i],
                          style: const TextStyle(fontSize: 13.5),
                          decoration: _warmInput(
                            context,
                            hint: l10n.tr('roo_p5_routine_step_n', {
                              'n': i + 1,
                            }),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        onPressed: () {
                          final t = titleController.text.trim();
                          final steps = stepControllers
                              .map((c) => c.text.trim())
                              .where((s) => s.isNotEmpty)
                              .toList();

                          if (t.isNotEmpty && steps.isNotEmpty) {
                            Provider.of<RoutineProvider>(
                              context,
                              listen: false,
                            ).addRoutine(
                              RoutineItem(
                                id: const Uuid().v4(),
                                title: t,
                                description: descController.text.trim(),
                                type: type,
                                steps: steps,
                                createdAt: DateTime.now(),
                              ),
                            );
                            Navigator.of(context).pop();
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: rooAccent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          l10n.tr('roo_p5_create_routine'),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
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

  Widget _buildRoutineCard(
    BuildContext context, {
    required RoutineItem routine,
    required RoutineProvider routineProvider,
  }) {
    final rooAccent = AppColors.rooAdaptive(context);
    final sageAccent = AppColors.primaryAdaptive(context);
    final isDark = AppColors.isDark(context);

    final (icon, typeColor) = switch (routine.type) {
      RoutineType.morning => (
          Icons.wb_sunny_outlined,
          AppColors.twillAdaptive(context),
        ),
      RoutineType.evening => (
          Icons.bedtime_outlined,
          AppColors.serenAdaptive(context),
        ),
      RoutineType.custom => (Icons.repeat_rounded, rooAccent),
    };

    return SanctuaryCard(
      cardKey: Key('routine_card_${routine.id}'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: isDark ? 0.18 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: typeColor, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      routine.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    if (routine.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        routine.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (routine.streakCount > 0) ...[
                const SizedBox(width: 8),
                SanctuaryDotPill(
                  dotColor: rooAccent,
                  leadingIcon: Icons.local_fire_department_rounded,
                  label: '${routine.streakCount}d',
                  tabular: true,
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),

          // Slim Rounded Progress Bar (#C96A5B / #DA8577)
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: routine.progress,
              minHeight: 5,
              backgroundColor: AppColors.trackSurface(context),
              valueColor: AlwaysStoppedAnimation<Color>(
                routine.isCompletedToday ? sageAccent : rooAccent,
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Checklist of Steps with 48dp Circular Check Rings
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
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    SanctuaryCircularCheckRing(
                      ringKey: Key('routine_step_ring_${routine.id}_$idx'),
                      isChecked: isChecked,
                      activeColor:
                          routine.isCompletedToday ? sageAccent : rooAccent,
                      circleSize: 20,
                      tapTargetSize: 44,
                      semanticLabel: stepText,
                      onTap: handleStepToggle,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        stepText,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          decoration:
                              isChecked ? TextDecoration.lineThrough : null,
                          color: isChecked
                              ? AppColors.textSecondary(context)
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final routineProvider = Provider.of<RoutineProvider>(context);
    final routines = routineProvider.routines;
    final rooAccent = AppColors.rooAdaptive(context);

    final morning =
        routines.where((r) => r.type == RoutineType.morning).toList();
    final evening =
        routines.where((r) => r.type == RoutineType.evening).toList();
    final custom = routines.where((r) => r.type == RoutineType.custom).toList();

    final groups = <(String, List<RoutineItem>)>[
      if (morning.isNotEmpty) (l10n.tr('roo_p5_routine_group_morning'), morning),
      if (evening.isNotEmpty) (l10n.tr('roo_p5_routine_group_evening'), evening),
      if (custom.isNotEmpty) (l10n.tr('roo_p5_routine_group_custom'), custom),
    ];

    return Scaffold(
      key: const Key('routines_screen'),
      body: routines.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 84,
                      height: 84,
                      child: Image.asset(
                        'assets/mascots/sprites/roo/quiet_day.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.repeat_rounded,
                          size: 44,
                          color: rooAccent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.tr('roo_p5_no_routines'),
                      style: TextStyle(
                        fontSize: 16,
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
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
              children: [
                for (var g = 0; g < groups.length; g++) ...[
                  Padding(
                    padding: EdgeInsets.only(
                      left: 2,
                      top: g == 0 ? 0 : 12,
                      bottom: 10,
                    ),
                    child: Text(
                      groups[g].$1,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                  ),
                  for (var i = 0; i < groups[g].$2.length; i++) ...[
                    _buildRoutineCard(
                      context,
                      routine: groups[g].$2[i],
                      routineProvider: routineProvider,
                    ),
                    if (i < groups[g].$2.length - 1)
                      const SizedBox(height: 12),
                  ],
                ],
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddRoutineDialog(context),
        backgroundColor: rooAccent,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text(
          l10n.tr('roo_p5_new_routine'),
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
