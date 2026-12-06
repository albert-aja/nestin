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
import '../../widgets/linked_entities_section.dart';
import '../../widgets/nlp_date_detector_chip.dart';
import '../../widgets/sanctuary_roo_controls.dart';
import '../../widgets/swipe_action_card.dart';
import 'routines_screen.dart';

/// Unified Open-Canvas `Tasks & Routines` page with minimal top chrome, a
/// single top-right coral `+` icon button, and a flat borderless `2dp`
/// coral-underlined text tab bar (`Tasks` | `Routines`).
class RooTasksRoutinesScreen extends StatefulWidget {
  final int initialIndex;

  const RooTasksRoutinesScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<RooTasksRoutinesScreen> createState() => _RooTasksRoutinesScreenState();
}

class _RooTasksRoutinesScreenState extends State<RooTasksRoutinesScreen> {
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialIndex.clamp(0, 1);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canvasBg = AppColors.openCanvas(context);

    return Scaffold(
      key: const Key('roo_tasks_routines_screen'),
      backgroundColor: canvasBg,
      appBar: AppBar(
        backgroundColor: canvasBg,
        title: Text(l10n.tr('house_roo_tasks_routines')),
        actions: [
          OpenCanvasTopAddButton(
            buttonKey: const Key('tasks_routines_top_add_btn'),
            tooltip: _tabIndex == 0
                ? l10n.tr('roo_p5_new_task')
                : l10n.tr('roo_p5_new_routine'),
            onPressed: () {
              if (_tabIndex == 0) {
                TasksScreen.showTaskEditorSheet(context);
              } else {
                RoutinesScreen.showAddRoutineSheet(context);
              }
            },
          ),
          const SizedBox(width: 6),
        ],
        bottom: OpenCanvasUnderlineTabBar(
          labels: [
            l10n.tr('tab_tasks'),
            l10n.tr('tab_routines'),
          ],
          selectedIndex: _tabIndex,
          onSelected: (idx) => setState(() => _tabIndex = idx),
        ),
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: const [
          TasksScreen(embedded: true),
          RoutinesScreen(embedded: true),
        ],
      ),
    );
  }
}

class TasksScreen extends StatefulWidget {
  final bool embedded;

  const TasksScreen({
    super.key,
    this.embedded = false,
  });

  static void showTaskEditorSheet(
    BuildContext context, {
    TaskItem? existing,
  }) {
    final titleController = TextEditingController(text: existing?.title ?? '');
    final notesController = TextEditingController(text: existing?.notes ?? '');
    TaskPriority priority = existing?.priority ?? TaskPriority.medium;
    AlarmCategory category =
        existing?.category ?? AlarmCategory.fromType(AlarmCategoryType.work);
    final List<TaskSubItem> subtasks = existing != null
        ? List<TaskSubItem>.from(existing.subtasks)
        : <TaskSubItem>[];
    final subtaskController = TextEditingController();
    DateTime dueDate = existing?.dueDate ?? DateTime.now();
    TimeOfDay? dueTime = existing?.dueTime;
    ParsedDateResult? parsedNlp;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final l10n = sheetCtx.l10n;
            final coral = AppColors.rooAdaptive(sheetCtx);
            final sage = AppColors.sageAdaptive(sheetCtx);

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
                              existing == null
                                  ? l10n.tr('roo_p5_new_task')
                                  : l10n.tr('edit'),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary(sheetCtx),
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              var t = titleController.text.trim();
                              if (t.isEmpty) return;
                              if (parsedNlp != null &&
                                  parsedNlp!.hasMatch &&
                                  t == parsedNlp!.originalText) {
                                t = parsedNlp!.cleanTitle;
                              }
                              final tp = Provider.of<TaskProvider>(
                                sheetCtx,
                                listen: false,
                              );
                              if (existing != null) {
                                tp.updateTask(
                                  existing.copyWith(
                                    title: t,
                                    notes: notesController.text.trim(),
                                    priority: priority,
                                    category: category,
                                    subtasks: subtasks,
                                    dueDate: dueDate,
                                    dueTime: dueTime,
                                  ),
                                );
                              } else {
                                tp.addTask(
                                  TaskItem(
                                    id: const Uuid().v4(),
                                    title: t,
                                    notes: notesController.text.trim(),
                                    priority: priority,
                                    category: category,
                                    subtasks: subtasks,
                                    dueDate: dueDate,
                                    dueTime: dueTime,
                                    createdAt: DateTime.now(),
                                  ),
                                );
                              }
                              Navigator.of(sheetCtx).pop();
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
                      TextField(
                        controller: titleController,
                        autofocus: existing == null,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.tr('roo_p5_task_title_field'),
                          hintText: l10n.tr('roo_p5_task_title_hint'),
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
                              titleController.selection =
                                  TextSelection.collapsed(
                                offset: titleController.text.length,
                              );
                            });
                          },
                          onDismiss: () {
                            setSheetState(() => parsedNlp = null);
                          },
                        ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: sheetCtx,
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
                                size: 14,
                                color: coral,
                              ),
                              label: Text(
                                l10n.formatDate(dueDate, 'EEE, MMM d'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textPrimary(sheetCtx),
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: AppColors.hairline(sheetCtx),
                                  width: 0.5,
                                ),
                                minimumSize: const Size(48, 42),
                                shape: const StadiumBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showTimePicker(
                                  context: sheetCtx,
                                  initialTime: dueTime ?? TimeOfDay.now(),
                                );
                                if (picked != null) {
                                  setSheetState(() => dueTime = picked);
                                }
                              },
                              icon: Icon(
                                Icons.access_time_rounded,
                                size: 14,
                                color: coral,
                              ),
                              label: Text(
                                dueTime != null
                                    ? dueTime!.format(sheetCtx)
                                    : l10n.tr('roo_p5_no_time'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textPrimary(sheetCtx),
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: AppColors.hairline(sheetCtx),
                                  width: 0.5,
                                ),
                                minimumSize: const Size(48, 42),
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
                        decoration: InputDecoration(
                          labelText: l10n.tr('roo_p5_task_notes_field'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: AlarmCategory.predefined.map((cat) {
                          final isSelected = category.type == cat.type;
                          return ChoiceChip(
                            selected: isSelected,
                            showCheckmark: false,
                            label: Text(
                              l10n.categoryName(cat.type),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textPrimary(sheetCtx),
                              ),
                            ),
                            backgroundColor: AppColors.inactiveIconFill(sheetCtx),
                            selectedColor: coral,
                            side: BorderSide.none,
                            shape: const StadiumBorder(),
                            onSelected: (val) {
                              if (val) setSheetState(() => category = cat);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: subtaskController,
                              style: const TextStyle(fontSize: 13.5),
                              decoration: InputDecoration(
                                hintText: l10n.tr('roo_p5_add_subtask_hint'),
                              ),
                            ),
                          ),
                          IconButton(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            icon: Icon(
                              Icons.add_circle_outline_rounded,
                              color: sage,
                            ),
                            onPressed: () {
                              final subText = subtaskController.text.trim();
                              if (subText.isNotEmpty) {
                                setSheetState(() {
                                  subtasks.add(
                                    TaskSubItem(
                                      id: const Uuid().v4(),
                                      title: subText,
                                    ),
                                  );
                                  subtaskController.clear();
                                });
                              }
                            },
                          ),
                        ],
                      ),
                      if (subtasks.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        ...subtasks.asMap().entries.map(
                              (e) => Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 3),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.radio_button_unchecked_rounded,
                                      size: 14,
                                      color: sage,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        e.value.title,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color:
                                              AppColors.textPrimary(sheetCtx),
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () => setSheetState(
                                        () => subtasks.removeAt(e.key),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: Icon(
                                          Icons.close_rounded,
                                          size: 15,
                                          color:
                                              AppColors.textSecondary(sheetCtx),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                      ],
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

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final Set<String> _expandedTaskIds = <String>{};
  bool _showCompletedSection = false;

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
          : AppColors.semanticSageLight,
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
    try {
      Provider.of<CrossModuleLinkProvider>(
        context,
        listen: false,
      ).removeAllLinksFor(LinkEntityType.task, task.id);
    } catch (_) {}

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

  String _formatMetadataLine(
    BuildContext context,
    AppLocalizations l10n,
    TaskItem task,
    DateTime now,
  ) {
    final parts = <String>[];
    if (task.dueDate != null) {
      final d = task.dueDate!;
      final isToday =
          d.year == now.year && d.month == now.month && d.day == now.day;
      final datePart =
          isToday ? l10n.tr('today') : l10n.formatDate(d, 'MMM d');
      if (task.dueTime != null) {
        final hh = task.dueTime!.hour.toString().padLeft(2, '0');
        final mm = task.dueTime!.minute.toString().padLeft(2, '0');
        parts.add('$datePart $hh:$mm');
      } else {
        parts.add(datePart);
      }
    }
    parts.add(l10n.categoryName(task.category.type));
    if (task.subtasks.isNotEmpty) {
      parts.add('${task.completedSubtasksCount}/${task.subtasks.length}');
    }
    return parts.join(' · ');
  }

  Widget _buildOpenTaskRow(
    BuildContext context, {
    required AppLocalizations l10n,
    required TaskItem task,
    required TaskProvider provider,
    required DateTime now,
    required Color coral,
    required Color sage,
  }) {
    final isOverdue = !task.isCompleted && task.isOverdue(now);
    final isExpanded = _expandedTaskIds.contains(task.id);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final metaLine = _formatMetadataLine(context, l10n, task, now);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SwipeActionCard(
          key: ValueKey('task_swipe_${task.id}'),
          dismissKey: ValueKey('task_${task.id}'),
          swipeRightStyle: task.isCompleted
              ? SwipeActionStyle(
                  label: l10n.tr('reopen'),
                  icon: Icons.replay_rounded,
                  color: AppColors.scoutAdaptive(context),
                )
              : SwipeActionStyle(
                  label: l10n.tr('complete'),
                  icon: Icons.check_rounded,
                  color: sage,
                ),
          swipeLeftStyle: SwipeActionStyle(
            label: l10n.tr('delete'),
            icon: Icons.delete_outline_rounded,
            color: coral,
          ),
          onSwipeRight: () => _toggleTaskWithUndo(context, provider, task),
          onSwipeLeft: () => _deleteTaskWithUndo(context, provider, task),
          child: InkWell(
            key: Key('task_row_${task.id}'),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                if (isExpanded) {
                  _expandedTaskIds.remove(task.id);
                } else {
                  _expandedTaskIds.add(task.id);
                }
              });
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SanctuaryCircularCheckRing(
                        ringKey: Key('task_ring_${task.id}'),
                        isChecked: task.isCompleted,
                        activeColor: sage,
                        circleSize: 19,
                        tapTargetSize: 48,
                        semanticLabel: task.title,
                        onTap: () => provider.toggleTaskCompletion(task.id),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              task.title,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                decoration: task.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: task.isCompleted
                                    ? AppColors.textMuted(context)
                                    : AppColors.textPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              metaLine,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400,
                                color: isOverdue
                                    ? coral
                                    : AppColors.textMuted(context),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Smooth inline accordion expansion
                  AnimatedSize(
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: isExpanded
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(48, 8, 0, 2),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (task.notes.isNotEmpty) ...[
                                  Text(
                                    task.notes,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      height: 1.35,
                                      color: AppColors.textSecondary(context),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                if (task.subtasks.isNotEmpty) ...[
                                  OpenCanvasSlimProgressBar(
                                    progress: task.completedSubtasksCount /
                                        task.subtasks.length,
                                    activeColor: sage,
                                    height: 3.0,
                                  ),
                                  const SizedBox(height: 6),
                                  ...task.subtasks.map(
                                    (sub) => InkWell(
                                      onTap: () {
                                        HapticFeedback.lightImpact();
                                        provider.toggleSubtask(task.id, sub.id);
                                      },
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: 38,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 17,
                                              height: 17,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: sub.isCompleted
                                                    ? sage
                                                    : Colors.transparent,
                                                border: Border.all(
                                                  color: sub.isCompleted
                                                      ? sage
                                                      : AppColors.textMuted(
                                                          context,
                                                        ).withValues(
                                                          alpha: 0.55,
                                                        ),
                                                  width: 1.4,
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
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                sub.title,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  decoration: sub.isCompleted
                                                      ? TextDecoration
                                                          .lineThrough
                                                      : null,
                                                  color: sub.isCompleted
                                                      ? AppColors.textMuted(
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
                                  const SizedBox(height: 4),
                                ],
                                Row(
                                  children: [
                                    TextButton(
                                      onPressed: () =>
                                          TasksScreen.showTaskEditorSheet(
                                        context,
                                        existing: task,
                                      ),
                                      style: TextButton.styleFrom(
                                        foregroundColor: coral,
                                        minimumSize: const Size(48, 38),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                      ),
                                      child: Text(
                                        l10n.tr('edit'),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: coral,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton(
                                      onPressed: () {
                                        showModalBottomSheet<void>(
                                          context: context,
                                          backgroundColor:
                                              AppColors.sheetSurface(context),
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
                                      style: TextButton.styleFrom(
                                        foregroundColor:
                                            AppColors.textSecondary(context),
                                        minimumSize: const Size(48, 38),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                      ),
                                      child: Text(
                                        l10n.tr('roo_action_link'),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color:
                                              AppColors.textSecondary(context),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
        const OpenCanvasHairline(indent: 56),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final taskProvider = Provider.of<TaskProvider>(context);
    final pendingTasks = taskProvider.pendingTasks;
    final completedTasks = taskProvider.completedTasks;
    final now = DateTime.now();
    final canvasBg = AppColors.openCanvas(context);
    final coral = AppColors.rooAdaptive(context);
    final sage = AppColors.sageAdaptive(context);
    final isEmbedded =
        widget.embedded || DefaultTabController.maybeOf(context) != null;

    final listContent = pendingTasks.isEmpty && completedTasks.isEmpty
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
                        Icons.check_circle_outline_rounded,
                        size: 40,
                        color: AppColors.textMuted(context),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.tr('no_pending_tasks'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ],
              ),
            ),
          )
        : ListView(
            padding: const EdgeInsets.only(top: 4, bottom: 36),
            children: [
              if (pendingTasks.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
                  child: Text(
                    l10n.tr('no_pending_tasks'),
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textMuted(context),
                    ),
                  ),
                )
              else
                for (final task in pendingTasks)
                  _buildOpenTaskRow(
                    context,
                    l10n: l10n,
                    task: task,
                    provider: taskProvider,
                    now: now,
                    coral: coral,
                    sage: sage,
                  ),

              if (completedTasks.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('tasks_completed_toggle_btn'),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(
                          () => _showCompletedSection = !_showCompletedSection,
                        );
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textMuted(context),
                        minimumSize: const Size(48, 42),
                      ),
                      icon: Icon(
                        _showCompletedSection
                            ? Icons.keyboard_arrow_down_rounded
                            : Icons.keyboard_arrow_right_rounded,
                        size: 18,
                        color: AppColors.textMuted(context),
                      ),
                      label: Text(
                        l10n.tr('completed_2', {
                          'taskProvider_length': completedTasks.length,
                        }),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted(context),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_showCompletedSection)
                  for (final done in completedTasks)
                    _buildOpenTaskRow(
                      context,
                      l10n: l10n,
                      task: done,
                      provider: taskProvider,
                      now: now,
                      coral: coral,
                      sage: sage,
                    ),
              ],
            ],
          );

    if (isEmbedded) {
      return ColoredBox(
        key: const Key('tasks_screen'),
        color: canvasBg,
        child: listContent,
      );
    }

    return Scaffold(
      key: const Key('tasks_screen'),
      backgroundColor: canvasBg,
      appBar: AppBar(
        backgroundColor: canvasBg,
        title: Text(l10n.tr('tab_tasks')),
        actions: [
          OpenCanvasTopAddButton(
            buttonKey: const Key('tasks_top_add_btn'),
            tooltip: l10n.tr('roo_p5_new_task'),
            onPressed: () => TasksScreen.showTaskEditorSheet(context),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: listContent,
    );
  }
}
