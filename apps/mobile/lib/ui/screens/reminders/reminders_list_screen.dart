import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/alarm_category.dart';
import '../../../data/models/location_reminder.dart';
import '../../../data/models/reminder.dart';
import '../../../providers/geofence_provider.dart';
import '../../../providers/reminder_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/location_reminders_sheet.dart';
import '../../widgets/sanctuary_roo_controls.dart';
import '../../widgets/swipe_action_card.dart';

class RemindersListScreen extends StatefulWidget {
  const RemindersListScreen({super.key});

  @override
  State<RemindersListScreen> createState() => _RemindersListScreenState();
}

class _RemindersListScreenState extends State<RemindersListScreen> {
  int _tabFilter = 0; // 0 = All, 1 = Pending, 2 = Completed

  void _showReminderDialog({Reminder? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReminderEditorSheet(existing: existing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reminderProvider = Provider.of<ReminderProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);
    GeofenceProvider? geofenceProvider;
    try {
      geofenceProvider = Provider.of<GeofenceProvider>(context);
    } catch (_) {}
    final now = DateTime.now();
    final isEmbeddedInTab = DefaultTabController.maybeOf(context) != null;
    final rooAccent = AppColors.rooAdaptive(context);
    final scoutAccent = AppColors.scoutAdaptive(context);

    List<Reminder> filtered = reminderProvider.reminders;
    if (_tabFilter == 1) {
      filtered = reminderProvider.pendingReminders;
    } else if (_tabFilter == 2) {
      filtered = reminderProvider.completedReminders;
    }

    return Scaffold(
      key: const Key('reminders_list_screen'),
      appBar: isEmbeddedInTab
          ? null
          : AppBar(
              title: Text(l10n.tr('roo_p5_reminders_title')),
              actions: [
                if (geofenceProvider != null)
                  IconButton(
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 48),
                    icon: const Icon(Icons.location_on_outlined, size: 22),
                    tooltip: l10n.tr('roo_p5_location_triggers_tooltip'),
                    onPressed: () => LocationRemindersSheet.show(context),
                  ),
                IconButton(
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: const Icon(Icons.add_rounded, size: 24),
                  tooltip: l10n.tr('roo_p5_new_reminder'),
                  onPressed: () => _showReminderDialog(),
                ),
                const SizedBox(width: 4),
              ],
            ),
      body: Column(
        children: [
          // Borderless Scout Location Triggers Shortcut Pill
          if (geofenceProvider != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: SanctuaryCard(
                heroAccent: AppColors.scout,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                onTap: () => LocationRemindersSheet.show(context),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: scoutAccent.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.explore_rounded,
                        color: scoutAccent,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.tr('roo_p5_location_triggers_title'),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.tr('roo_p5_location_triggers_sub', {
                              'armed': geofenceProvider.armedCount,
                              'places': geofenceProvider.places.length,
                              'perm': geofenceProvider.permissionState.label,
                            }),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary(context),
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.textSecondary(context),
                    ),
                  ],
                ),
              ),
            ),

          // Borderless Segmented Filter Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SanctuarySegmentedFilterBar(
              labels: [
                l10n.tr('roo_p5_filter_all_count', {
                  'count': reminderProvider.reminders.length,
                }),
                l10n.tr('roo_p5_filter_pending_count', {
                  'count': reminderProvider.pendingReminders.length,
                }),
                l10n.tr('roo_p5_filter_done_count', {
                  'count': reminderProvider.completedReminders.length,
                }),
              ],
              selectedIndex: _tabFilter,
              onSelected: (idx) => setState(() => _tabFilter = idx),
            ),
          ),

          Expanded(
            child: filtered.isEmpty
                ? _buildEmptyState(context, l10n)
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return _buildReminderCard(
                        context,
                        l10n: l10n,
                        item: item,
                        provider: reminderProvider,
                        settingsProvider: settingsProvider,
                        now: now,
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showReminderDialog(),
        backgroundColor: rooAccent,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add_task_rounded, color: Colors.white),
        label: Text(
          l10n.tr('roo_p5_new_reminder'),
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Future<void> _toggleReminderWithUndo(
    BuildContext context,
    ReminderProvider provider,
    Reminder item,
  ) async {
    final l10n = context.l10n;
    final snapshot = item;
    final originalIndex = provider.indexOfReminder(item.id);
    await provider.toggleCompletion(item.id);
    if (!context.mounted) return;

    final isRecurringAdvance =
        !item.isCompleted && item.recurrence != ReminderRecurrence.none;
    final message = item.isCompleted
        ? l10n.tr('roo_p5_toast_reopened', {'title': item.title})
        : (isRecurringAdvance
            ? l10n.tr('roo_p5_toast_advanced', {'title': item.title})
            : l10n.tr('roo_p5_toast_completed', {'title': item.title}));

    showUndoSnackBar(
      context: context,
      message: message,
      color: item.isCompleted ? AppColors.scoutLight : AppColors.primaryLight,
      icon: item.isCompleted
          ? Icons.replay_rounded
          : (isRecurringAdvance
              ? Icons.event_repeat_rounded
              : Icons.check_circle_rounded),
      onUndo: () => provider.restoreReminder(snapshot, index: originalIndex),
    );
  }

  Future<void> _deleteReminderWithUndo(
    BuildContext context,
    ReminderProvider provider,
    Reminder item,
  ) async {
    final l10n = context.l10n;
    final snapshot = item;
    final originalIndex = provider.indexOfReminder(item.id);
    await provider.deleteReminder(item.id);
    if (!context.mounted) return;
    showUndoSnackBar(
      context: context,
      message: l10n.tr('roo_p5_toast_deleted', {'title': item.title}),
      color: AppColors.rooLight,
      icon: Icons.delete_outline_rounded,
      onUndo: () => provider.restoreReminder(snapshot, index: originalIndex),
    );
  }

  Widget _buildReminderCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required Reminder item,
    required ReminderProvider provider,
    required SettingsProvider settingsProvider,
    required DateTime now,
  }) {
    final isOverdue = item.isOverdue(now);
    final isRecurringAdvance =
        !item.isCompleted && item.recurrence != ReminderRecurrence.none;
    final rooAccent = AppColors.rooAdaptive(context);
    final sageAccent = AppColors.primaryAdaptive(context);
    final scoutAccent = AppColors.scoutAdaptive(context);

    return SwipeActionCard(
      key: ValueKey('reminder_swipe_${item.id}'),
      dismissKey: ValueKey('reminder_${item.id}'),
      swipeRightStyle: item.isCompleted
          ? SwipeActionStyle(
              label: l10n.tr('reopen'),
              icon: Icons.replay_rounded,
              color: scoutAccent,
            )
          : SwipeActionStyle(
              label: isRecurringAdvance
                  ? l10n.tr('roo_p5_next_due')
                  : l10n.tr('complete'),
              icon: isRecurringAdvance
                  ? Icons.event_repeat_rounded
                  : Icons.check_circle_rounded,
              color: sageAccent,
            ),
      swipeLeftStyle: SwipeActionStyle(
        label: l10n.tr('delete'),
        icon: Icons.delete_outline_rounded,
        color: rooAccent,
      ),
      onSwipeRight: () => _toggleReminderWithUndo(context, provider, item),
      onSwipeLeft: () => _deleteReminderWithUndo(context, provider, item),
      child: SanctuaryCard(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
        onTap: () => _showReminderDialog(existing: item),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SanctuaryCircularCheckRing(
              ringKey: Key('reminder_ring_${item.id}'),
              isChecked: item.isCompleted,
              activeColor: sageAccent,
              semanticLabel: item.title,
              onTap: () => provider.toggleCompletion(item.id),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        CategoryBadge(category: item.category, compact: true),
                        if (item.recurrence != ReminderRecurrence.none)
                          SanctuaryDotPill(
                            dotColor: AppColors.twillAdaptive(context),
                            leadingIcon: Icons.repeat_rounded,
                            label: item.recurrenceLabel(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                          ),
                        if (isOverdue)
                          SanctuaryDotPill(
                            dotColor: rooAccent,
                            label: l10n.tr('roo_p5_overdue'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        decoration: item.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                        color: item.isCompleted
                            ? AppColors.textSecondary(context)
                            : AppColors.textPrimary(context),
                      ),
                    ),
                    if (item.notes.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        item.notes,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                    ],
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 12.5,
                          color: isOverdue
                              ? rooAccent
                              : AppColors.textSecondary(context),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${item.formattedDueDate()} · ${item.formattedDueTime(use24Hour: settingsProvider.use24Hour)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: isOverdue
                                  ? rooAccent
                                  : AppColors.textSecondary(context),
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              tooltip: l10n.tr('delete'),
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: AppColors.textSecondary(context),
              ),
              onPressed: () => _deleteReminderWithUndo(context, provider, item),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, AppLocalizations l10n) {
    return Center(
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
                  Icons.done_all_rounded,
                  size: 46,
                  color: AppColors.primaryAdaptive(context),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.tr('roo_p5_all_caught_up'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              l10n.tr('roo_p5_no_reminders_sub'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReminderEditorSheet extends StatefulWidget {
  final Reminder? existing;

  const _ReminderEditorSheet({this.existing});

  @override
  State<_ReminderEditorSheet> createState() => _ReminderEditorSheetState();
}

class _ReminderEditorSheetState extends State<_ReminderEditorSheet> {
  late TextEditingController _titleController;
  late TextEditingController _notesController;
  late DateTime _dueDate;
  late TimeOfDay _dueTime;
  late AlarmCategory _category;
  late ReminderRecurrence _recurrence;

  @override
  void initState() {
    super.initState();
    final r = widget.existing;
    final now = DateTime.now();
    _titleController = TextEditingController(text: r?.title ?? '');
    _notesController = TextEditingController(text: r?.notes ?? '');
    _dueDate = r?.dueDateTime ?? now;
    _dueTime = r != null
        ? TimeOfDay(hour: r.dueDateTime.hour, minute: r.dueDateTime.minute)
        : TimeOfDay(hour: (now.hour + 1) % 24, minute: 0);
    _category = r?.category ?? AlarmCategory.fromType(AlarmCategoryType.work);
    _recurrence = r?.recurrence ?? ReminderRecurrence.none;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime,
    );
    if (picked != null) setState(() => _dueTime = picked);
  }

  void _save() {
    final text = _titleController.text.trim();
    if (text.isEmpty) return;

    final combinedDateTime = DateTime(
      _dueDate.year,
      _dueDate.month,
      _dueDate.day,
      _dueTime.hour,
      _dueTime.minute,
    );

    final provider = Provider.of<ReminderProvider>(context, listen: false);
    final now = DateTime.now();

    final reminder = Reminder(
      id: widget.existing?.id ?? const Uuid().v4(),
      title: text,
      notes: _notesController.text.trim(),
      dueDateTime: combinedDateTime,
      recurrence: _recurrence,
      category: _category,
      isCompleted: widget.existing?.isCompleted ?? false,
      createdAt: widget.existing?.createdAt ?? now,
    );

    if (widget.existing == null) {
      provider.addReminder(reminder);
    } else {
      provider.updateReminder(reminder);
    }

    Navigator.of(context).pop();
  }

  InputDecoration _warmInput(
    BuildContext context, {
    required String label,
    IconData? prefixIcon,
  }) {
    return InputDecoration(
      labelText: label,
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rooAccent = AppColors.rooAdaptive(context);

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 22,
        left: 18,
        right: 18,
        top: 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.sheetSurface(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
                    widget.existing == null
                        ? l10n.tr('roo_p5_new_reminder')
                        : l10n.tr('roo_p5_edit_reminder'),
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
            const SizedBox(height: 10),
            TextField(
              controller: _titleController,
              autofocus: true,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              decoration: _warmInput(
                context,
                label: l10n.tr('roo_p5_reminder_title_field'),
                prefixIcon: Icons.notifications_none_rounded,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notesController,
              style: const TextStyle(fontSize: 13.5),
              decoration: _warmInput(
                context,
                label: l10n.tr('roo_p5_alarm_notes_field'),
                prefixIcon: Icons.notes_rounded,
              ),
            ),
            const SizedBox(height: 12),

            // Borderless Date & Time Pickers
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _pickDate,
                    icon: Icon(
                      Icons.calendar_today_rounded,
                      size: 15,
                      color: rooAccent,
                    ),
                    label: Text(
                      l10n.formatDate(_dueDate, 'EEE, MMM d'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.recessedSurface(context),
                      elevation: 0,
                      minimumSize: const Size(48, 44),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _pickTime,
                    icon: Icon(
                      Icons.schedule_rounded,
                      size: 15,
                      color: rooAccent,
                    ),
                    label: Text(
                      '${_dueTime.hour.toString().padLeft(2, '0')}:${_dueTime.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary(context),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.recessedSurface(context),
                      elevation: 0,
                      minimumSize: const Size(48, 44),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<ReminderRecurrence>(
              isExpanded: true,
              initialValue: _recurrence,
              decoration: _warmInput(
                context,
                label: l10n.tr('roo_p5_repeat_freq_field'),
                prefixIcon: Icons.repeat_rounded,
              ),
              items: [
                DropdownMenuItem(
                  value: ReminderRecurrence.none,
                  child: Text(l10n.tr('roo_p5_rep_none')),
                ),
                DropdownMenuItem(
                  value: ReminderRecurrence.daily,
                  child: Text(l10n.tr('roo_p5_rep_daily')),
                ),
                DropdownMenuItem(
                  value: ReminderRecurrence.weekdays,
                  child: Text(l10n.tr('roo_p5_rep_weekdays')),
                ),
                DropdownMenuItem(
                  value: ReminderRecurrence.weekly,
                  child: Text(l10n.tr('roo_p5_rep_weekly')),
                ),
                DropdownMenuItem(
                  value: ReminderRecurrence.monthly,
                  child: Text(l10n.tr('roo_p5_rep_monthly')),
                ),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _recurrence = val);
              },
            ),
            const SizedBox(height: 12),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: AlarmCategory.predefined.map((cat) {
                  final isSelected = _category.type == cat.type;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      selected: isSelected,
                      showCheckmark: false,
                      label: Text(
                        l10n.categoryName(cat.type),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w400,
                          color: isSelected
                              ? Colors.white
                              : AppColors.textPrimary(context),
                        ),
                      ),
                      backgroundColor: AppColors.recessedSurface(context),
                      selectedColor: cat.color,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      avatar: Icon(
                        cat.icon,
                        size: 14,
                        color: isSelected ? Colors.white : cat.color,
                      ),
                      onSelected: (selected) {
                        if (selected) setState(() => _category = cat);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: rooAccent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  l10n.tr('roo_p5_save_reminder'),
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
  }
}
