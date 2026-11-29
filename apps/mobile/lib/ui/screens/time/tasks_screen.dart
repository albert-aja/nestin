import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/alarm_category.dart';
import '../../../data/models/entity_link.dart';
import '../../../data/models/task_item.dart';
import '../../../domain/nlp/natural_language_date_parser.dart';
import '../../../providers/cross_module_link_provider.dart';
import '../../../providers/task_provider.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/linked_entities_section.dart';
import '../../widgets/nlp_date_detector_chip.dart';
import '../../widgets/sanctuary_roo_controls.dart';
import '../../widgets/swipe_action_card.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  int _tabIndex = 0; // 0 = Pending, 1 = Completed

  Color _earthyPriorityColor(BuildContext context, TaskPriority priority) {
    return switch (priority) {
      TaskPriority.urgent => AppColors.rooAdaptive(context),
      TaskPriority.high => AppColors.twillAdaptive(context),
      TaskPriority.medium => AppColors.scoutAdaptive(context),
      TaskPriority.low => AppColors.pippinAdaptive(context),
    };
  }

  InputDecoration _warmSheetInput(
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

  void _showAddTaskDialog() {
    final titleController = TextEditingController();
    final notesController = TextEditingController();
    TaskPriority priority = TaskPriority.medium;
    AlarmCategory category = AlarmCategory.fromType(AlarmCategoryType.work);
    final List<String> subtaskTitles = [];
    final subtaskController = TextEditingController();
    DateTime dueDate = DateTime.now();
    TimeOfDay? dueTime;
    ParsedDateResult? parsedNlp;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final l10n = context.l10n;
            final rooAccent = AppColors.rooAdaptive(context);
            final sageAccent = AppColors.primaryAdaptive(context);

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
                            l10n.tr('roo_p5_new_task'),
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
                    TextField(
                      controller: titleController,
                      autofocus: true,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: _warmSheetInput(
                        context,
                        label: l10n.tr('roo_p5_task_title_field'),
                        hint: l10n.tr('roo_p5_task_title_hint'),
                        prefixIcon: Icons.task_alt_rounded,
                      ),
                      onChanged: (text) {
                        final res = NaturalLanguageDateParser.parse(text);
                        if (res.hasMatch) {
                          setSheetState(() {
                            parsedNlp = res;
                            if (res.date != null) dueDate = res.date!;
                            if (res.time != null) dueTime = res.time;
                          });
                        } else if (parsedNlp != null) {
                          setSheetState(() => parsedNlp = null);
                        }
                      },
                    ),
                    if (parsedNlp != null && parsedNlp!.hasMatch)
                      NlpDateDetectorChip(
                        result: parsedNlp!,
                        onCleanTitle: () {
                          setSheetState(() {
                            titleController.text = parsedNlp!.cleanTitle;
                            titleController.selection = TextSelection.collapsed(
                              offset: titleController.text.length,
                            );
                          });
                        },
                        onDismiss: () {
                          setSheetState(() => parsedNlp = null);
                        },
                      ),
                    const SizedBox(height: 10),

                    // Borderless Date & Time Pill Selectors
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: dueDate,
                                firstDate: DateTime.now()
                                    .subtract(const Duration(days: 365)),
                                lastDate: DateTime.now()
                                    .add(const Duration(days: 365 * 3)),
                              );
                              if (picked != null) {
                                setSheetState(() => dueDate = picked);
                              }
                            },
                            icon: Icon(
                              Icons.calendar_today_rounded,
                              size: 15,
                              color: rooAccent,
                            ),
                            label: Text(
                              l10n.formatDate(dueDate, 'EEE, MMM d'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor:
                                  AppColors.recessedSurface(context),
                              elevation: 0,
                              minimumSize: const Size(48, 44),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: dueTime ?? TimeOfDay.now(),
                              );
                              if (picked != null) {
                                setSheetState(() => dueTime = picked);
                              }
                            },
                            icon: Icon(
                              Icons.access_time_rounded,
                              size: 15,
                              color: rooAccent,
                            ),
                            label: Text(
                              dueTime != null
                                  ? dueTime!.format(context)
                                  : l10n.tr('roo_p5_no_time'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary(context),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor:
                                  AppColors.recessedSurface(context),
                              elevation: 0,
                              minimumSize: const Size(48, 44),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesController,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: _warmSheetInput(
                        context,
                        label: l10n.tr('roo_p5_task_notes_field'),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Priority Selector
                    Text(
                      l10n.tr('roo_p5_priority_label'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: TaskPriority.values.map((p) {
                        final isSelected = priority == p;
                        final pColor = _earthyPriorityColor(context, p);
                        return ChoiceChip(
                          selected: isSelected,
                          showCheckmark: false,
                          label: Text(
                            p.name.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary(context),
                            ),
                          ),
                          backgroundColor: AppColors.recessedSurface(context),
                          selectedColor: pColor,
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                          onSelected: (val) {
                            if (val) setSheetState(() => priority = p);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),

                    // Category Selector
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: AlarmCategory.predefined.map((cat) {
                          final isSelected = category.type == cat.type;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              selected: isSelected,
                              showCheckmark: false,
                              avatar: Icon(
                                cat.icon,
                                size: 14,
                                color: isSelected ? Colors.white : cat.color,
                              ),
                              label: Text(
                                l10n.categoryName(cat.type),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textPrimary(context),
                                ),
                              ),
                              backgroundColor:
                                  AppColors.recessedSurface(context),
                              selectedColor: cat.color,
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                              onSelected: (val) {
                                if (val) setSheetState(() => category = cat);
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Subtask Quick Add
                    Text(
                      l10n.tr('roo_p5_subtasks_label'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: subtaskController,
                            style: const TextStyle(fontSize: 13.5),
                            decoration: _warmSheetInput(
                              context,
                              hint: l10n.tr('roo_p5_add_subtask_hint'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          constraints:
                              const BoxConstraints(minWidth: 48, minHeight: 48),
                          icon: Icon(
                            Icons.add_circle_outline_rounded,
                            color: sageAccent,
                          ),
                          onPressed: () {
                            final subText = subtaskController.text.trim();
                            if (subText.isNotEmpty) {
                              setSheetState(() {
                                subtaskTitles.add(subText);
                                subtaskController.clear();
                              });
                            }
                          },
                        ),
                      ],
                    ),
                    if (subtaskTitles.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      ...subtaskTitles.asMap().entries.map(
                            (e) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.radio_button_unchecked_rounded,
                                    size: 15,
                                    color: sageAccent,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      e.value,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textPrimary(context),
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => setSheetState(
                                      () => subtaskTitles.removeAt(e.key),
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 15,
                                        color: AppColors.textSecondary(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                    ],
                    const SizedBox(height: 18),

                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        onPressed: () {
                          var t = titleController.text.trim();
                          if (t.isNotEmpty) {
                            if (parsedNlp != null &&
                                parsedNlp!.hasMatch &&
                                t == parsedNlp!.originalText) {
                              t = parsedNlp!.cleanTitle;
                            }
                            final subs = subtaskTitles
                                .map(
                                  (title) => TaskSubItem(
                                    id: const Uuid().v4(),
                                    title: title,
                                  ),
                                )
                                .toList();

                            Provider.of<TaskProvider>(context, listen: false)
                                .addTask(
                              TaskItem(
                                id: const Uuid().v4(),
                                title: t,
                                notes: notesController.text.trim(),
                                priority: priority,
                                category: category,
                                subtasks: subs,
                                dueDate: dueDate,
                                dueTime: dueTime,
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
                          l10n.tr('roo_p5_save_task'),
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

  Future<void> _toggleTaskWithUndo(
    BuildContext context,
    TaskProvider provider,
    TaskItem task,
  ) async {
    final l10n = context.l10n;
    final snapshot = task;
    final originalIndex = provider.indexOfTask(task.id);
    await provider.toggleTaskCompletion(task.id);
    if (!context.mounted) return;
    showUndoSnackBar(
      context: context,
      message: task.isCompleted
          ? l10n.tr('roo_p5_toast_reopened', {'title': task.title})
          : l10n.tr('roo_p5_toast_completed', {'title': task.title}),
      color: task.isCompleted
          ? AppColors.scoutLight
          : AppColors.primaryLight,
      icon: task.isCompleted
          ? Icons.replay_rounded
          : Icons.check_circle_rounded,
      onUndo: () => provider.restoreTask(snapshot, index: originalIndex),
    );
  }

  Future<void> _deleteTaskWithUndo(
    BuildContext context,
    TaskProvider provider,
    TaskItem task,
  ) async {
    final l10n = context.l10n;
    final snapshot = task;
    final originalIndex = provider.indexOfTask(task.id);
    await provider.deleteTask(task.id);
    if (!context.mounted) return;
    showUndoSnackBar(
      context: context,
      message: l10n.tr('roo_p5_toast_deleted', {'title': task.title}),
      color: AppColors.rooLight,
      icon: Icons.delete_outline_rounded,
      onUndo: () => provider.restoreTask(snapshot, index: originalIndex),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final taskProvider = Provider.of<TaskProvider>(context);
    final displayedTasks = _tabIndex == 0
        ? taskProvider.pendingTasks
        : taskProvider.completedTasks;
    final now = DateTime.now();
    final rooAccent = AppColors.rooAdaptive(context);
    final sageAccent = AppColors.primaryAdaptive(context);
    final scoutAccent = AppColors.scoutAdaptive(context);

    return Scaffold(
      key: const Key('tasks_screen'),
      body: Column(
        children: [
          // Clean Recessed Pill Selector (Pending / Completed)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: SanctuarySegmentedFilterBar(
              labels: [
                l10n.tr('pending_2', {
                  'taskProvider_length': taskProvider.pendingTasks.length,
                }),
                l10n.tr('completed_2', {
                  'taskProvider_length': taskProvider.completedTasks.length,
                }),
              ],
              selectedIndex: _tabIndex,
              onSelected: (idx) => setState(() => _tabIndex = idx),
            ),
          ),

          Expanded(
            child: displayedTasks.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 80,
                            height: 80,
                            child: Image.asset(
                              'assets/mascots/sprites/roo/quiet_day.png',
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.check_circle_outline_rounded,
                                size: 44,
                                color: AppColors.textSecondary(context),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _tabIndex == 0
                                ? l10n.tr('no_pending_tasks')
                                : l10n.tr('no_completed_tasks_yet'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                    itemCount: displayedTasks.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final task = displayedTasks[index];
                      final isOverdue = task.isOverdue(now);
                      final priorityColor =
                          _earthyPriorityColor(context, task.priority);

                      return SwipeActionCard(
                        key: ValueKey('task_swipe_${task.id}'),
                        dismissKey: ValueKey('task_${task.id}'),
                        swipeRightStyle: task.isCompleted
                            ? SwipeActionStyle(
                                label: l10n.tr('reopen'),
                                icon: Icons.replay_rounded,
                                color: scoutAccent,
                              )
                            : SwipeActionStyle(
                                label: l10n.tr('complete'),
                                icon: Icons.check_circle_rounded,
                                color: sageAccent,
                              ),
                        swipeLeftStyle: SwipeActionStyle(
                          label: l10n.tr('delete'),
                          icon: Icons.delete_outline_rounded,
                          color: rooAccent,
                        ),
                        onSwipeRight: () =>
                            _toggleTaskWithUndo(context, taskProvider, task),
                        onSwipeLeft: () =>
                            _deleteTaskWithUndo(context, taskProvider, task),
                        child: SanctuaryCard(
                          padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SanctuaryCircularCheckRing(
                                    ringKey: Key('task_ring_${task.id}'),
                                    isChecked: task.isCompleted,
                                    activeColor: sageAccent,
                                    semanticLabel: task.title,
                                    onTap: () => taskProvider
                                        .toggleTaskCompletion(task.id),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              SanctuaryDotPill(
                                                dotColor: priorityColor,
                                                label:
                                                    task.localizedPriorityLabel,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 3,
                                                ),
                                              ),
                                              CategoryBadge(
                                                category: task.category,
                                                compact: true,
                                              ),
                                              if (isOverdue)
                                                SanctuaryDotPill(
                                                  dotColor: rooAccent,
                                                  label: l10n
                                                      .tr('roo_p5_overdue'),
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            task.title,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                              decoration: task.isCompleted
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                              color: task.isCompleted
                                                  ? AppColors.textSecondary(
                                                      context,
                                                    )
                                                  : AppColors.textPrimary(
                                                      context,
                                                    ),
                                            ),
                                          ),
                                          if (task.notes.isNotEmpty) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              task.notes,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textSecondary(
                                                  context,
                                                ),
                                              ),
                                            ),
                                          ],
                                          if (task.dueDate != null) ...[
                                            const SizedBox(height: 5),
                                            Row(
                                              children: [
                                                Icon(
                                                  Icons.schedule_rounded,
                                                  size: 12.5,
                                                  color: isOverdue
                                                      ? rooAccent
                                                      : AppColors.textSecondary(
                                                          context,
                                                        ),
                                                ),
                                                const SizedBox(width: 4),
                                                Flexible(
                                                  child: Text(
                                                    l10n.formatDate(
                                                          task.dueDate!,
                                                          'EEE, MMM d',
                                                        ) +
                                                        (task.dueTime != null
                                                            ? ' · ${task.dueTime!.format(context)}'
                                                            : ''),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color: isOverdue
                                                          ? rooAccent
                                                          : AppColors
                                                              .textSecondary(
                                                              context,
                                                            ),
                                                      fontFeatures: const [
                                                        FontFeature
                                                            .tabularFigures(),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    constraints: const BoxConstraints(
                                      minWidth: 40,
                                      minHeight: 44,
                                    ),
                                    tooltip:
                                        l10n.tr('roo_p5_linked_items_tooltip'),
                                    icon: Icon(
                                      Icons.hub_outlined,
                                      size: 17,
                                      color: scoutAccent,
                                    ),
                                    onPressed: () {
                                      showModalBottomSheet<void>(
                                        context: context,
                                        backgroundColor:
                                            AppColors.sheetSurface(context),
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: BorderRadius.vertical(
                                            top: Radius.circular(24),
                                          ),
                                        ),
                                        builder: (_) => SafeArea(
                                          child: Padding(
                                            padding: const EdgeInsets.all(16),
                                            child: LinkedEntitiesSection(
                                              entityType: LinkEntityType.task,
                                              entityId: task.id,
                                              entityTitle: task.title,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  IconButton(
                                    constraints: const BoxConstraints(
                                      minWidth: 40,
                                      minHeight: 44,
                                    ),
                                    tooltip: l10n.tr('delete'),
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: AppColors.textSecondary(context),
                                    ),
                                    onPressed: () {
                                      try {
                                        Provider.of<CrossModuleLinkProvider>(
                                          context,
                                          listen: false,
                                        ).removeAllLinksFor(
                                          LinkEntityType.task,
                                          task.id,
                                        );
                                      } catch (_) {}
                                      _deleteTaskWithUndo(
                                        context,
                                        taskProvider,
                                        task,
                                      );
                                    },
                                  ),
                                ],
                              ),

                              // Inline Subtask Progress Bar + Circular Subtask Check Rings
                              if (task.subtasks.isNotEmpty) ...[
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(52, 8, 8, 6),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          child: LinearProgressIndicator(
                                            value: task.completedSubtasksCount /
                                                task.subtasks.length,
                                            minHeight: 4,
                                            backgroundColor:
                                                AppColors.trackSurface(context),
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                              sageAccent,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${task.completedSubtasksCount}/${task.subtasks.length}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color:
                                              AppColors.textSecondary(context),
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ...task.subtasks.map(
                                  (sub) => Padding(
                                    padding:
                                        const EdgeInsets.only(left: 44, right: 8),
                                    child: InkWell(
                                      onTap: () {
                                        HapticFeedback.lightImpact();
                                        taskProvider.toggleSubtask(
                                          task.id,
                                          sub.id,
                                        );
                                      },
                                      borderRadius: BorderRadius.circular(10),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: 38,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 17,
                                              height: 17,
                                              margin: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                              ),
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: sub.isCompleted
                                                    ? sageAccent
                                                    : Colors.transparent,
                                                border: Border.all(
                                                  color: sub.isCompleted
                                                      ? sageAccent
                                                      : AppColors.textSecondary(
                                                          context,
                                                        ).withValues(
                                                          alpha: 0.45,
                                                        ),
                                                  width: 1.5,
                                                ),
                                              ),
                                              child: sub.isCompleted
                                                  ? const Icon(
                                                      Icons.check_rounded,
                                                      size: 11,
                                                      color: Colors.white,
                                                    )
                                                  : null,
                                            ),
                                            Expanded(
                                              child: Text(
                                                sub.title,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  decoration: sub.isCompleted
                                                      ? TextDecoration
                                                          .lineThrough
                                                      : null,
                                                  color: sub.isCompleted
                                                      ? AppColors.textSecondary(
                                                          context,
                                                        )
                                                      : AppColors.textPrimary(
                                                          context,
                                                        ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTaskDialog,
        backgroundColor: rooAccent,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text(
          l10n.tr('roo_p5_new_task'),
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
