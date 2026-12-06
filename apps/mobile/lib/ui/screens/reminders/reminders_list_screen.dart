import 'package:flutter/services.dart';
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
import '../../widgets/location_reminders_sheet.dart';
import '../../widgets/sanctuary_roo_controls.dart';
import '../../widgets/swipe_action_card.dart';

class RemindersListScreen extends StatefulWidget {
  const RemindersListScreen({super.key});

  @override
  State<RemindersListScreen> createState() => _RemindersListScreenState();
}

class _RemindersListScreenState extends State<RemindersListScreen> {
  int _tabFilter = 0; // 0 = All, 1 = Pending, 2 = Done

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
    final canvasBg = AppColors.openCanvas(context);
    final coral = AppColors.rooAdaptive(context);
    final sage = AppColors.sageAdaptive(context);
    final scoutAccent = AppColors.scoutAdaptive(context);

    List<Reminder> filtered = reminderProvider.reminders;
    if (_tabFilter == 1) {
      filtered = reminderProvider.pendingReminders;
    } else if (_tabFilter == 2) {
      filtered = reminderProvider.completedReminders;
    }

    final filters = <(int, String)>[
      (0, l10n.tr('all')),
      (1, l10n.tr('pending')),
      (2, l10n.tr('done')),
    ];

    return Scaffold(
      key: const Key('reminders_list_screen'),
      backgroundColor: canvasBg,
      appBar: isEmbeddedInTab
          ? null
          : AppBar(
              backgroundColor: canvasBg,
              title: Text(l10n.tr('roo_p5_reminders_title')),
              actions: [
                if (geofenceProvider != null)
                  IconButton(
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 48),
                    icon: Icon(
                      Icons.location_on_outlined,
                      size: 21,
                      color: scoutAccent,
                    ),
                    tooltip: l10n.tr('roo_p5_location_triggers_tooltip'),
                    onPressed: () => LocationRemindersSheet.show(context),
                  ),
                OpenCanvasTopAddButton(
                  buttonKey: const Key('reminders_top_add_btn'),
                  tooltip: l10n.tr('roo_p5_new_reminder'),
                  onPressed: () => _showReminderDialog(),
                ),
                const SizedBox(width: 6),
              ],
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Slim unboxed hairline row for Scout Location Triggers
          if (geofenceProvider != null) ...[
            InkWell(
              key: const Key('reminders_location_triggers_row'),
              onTap: () => LocationRemindersSheet.show(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 16, 10),
                child: Row(
                  children: [
                    Icon(
                      Icons.explore_outlined,
                      size: 16,
                      color: scoutAccent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${l10n.tr('roo_p5_location_triggers_title')} · ${l10n.tr('roo_p5_location_triggers_sub', {
                          'armed': geofenceProvider.armedCount,
                          'places': geofenceProvider.places.length,
                          'perm': geofenceProvider.permissionState.label,
                        })}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary(context),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 17,
                      color: AppColors.textMuted(context),
                    ),
                  ],
                ),
              ),
            ),
            const OpenCanvasHairline(indent: 20, endIndent: 20),
          ],

          // Flat quiet inline filter row (All · Pending · Done)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Row(
              children: [
                for (var i = 0; i < filters.length; i++) ...[
                  InkWell(
                    key: Key('reminders_filter_${filters[i].$1}'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _tabFilter = filters[i].$1);
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 40),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        child: Text(
                          filters[i].$2,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: _tabFilter == filters[i].$1
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: _tabFilter == filters[i].$1
                                ? coral
                                : AppColors.textMuted(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (i < filters.length - 1)
                    Text(
                      '·',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted(context),
                      ),
                    ),
                ],
              ],
            ),
          ),
          const OpenCanvasHairline(),

          Expanded(
            child: filtered.isEmpty
                ? _buildEmptyState(context, l10n, sage)
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 36),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return _buildOpenReminderRow(
                        context,
                        l10n: l10n,
                        item: item,
                        provider: reminderProvider,
                        settingsProvider: settingsProvider,
                        now: now,
                        coral: coral,
                        sage: sage,
                      );
                    },
                  ),
          ),
        ],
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
      color: item.isCompleted
          ? AppColors.scoutLight
          : AppColors.semanticSageLight,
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

  Widget _buildOpenReminderRow(
    BuildContext context, {
    required AppLocalizations l10n,
    required Reminder item,
    required ReminderProvider provider,
    required SettingsProvider settingsProvider,
    required DateTime now,
    required Color coral,
    required Color sage,
  }) {
    final isOverdue = !item.isCompleted && item.isOverdue(now);
    final isRecurringAdvance =
        !item.isCompleted && item.recurrence != ReminderRecurrence.none;

    final footerParts = <String>[
      '${item.formattedDueDate()} ${item.formattedDueTime(use24Hour: settingsProvider.use24Hour)}',
      if (item.recurrence != ReminderRecurrence.none) item.recurrenceLabel(),
      l10n.categoryName(item.category.type),
      if (isOverdue) l10n.tr('roo_p5_overdue'),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SwipeActionCard(
          key: ValueKey('reminder_swipe_${item.id}'),
          dismissKey: ValueKey('reminder_${item.id}'),
          swipeRightStyle: item.isCompleted
              ? SwipeActionStyle(
                  label: l10n.tr('reopen'),
                  icon: Icons.replay_rounded,
                  color: AppColors.scoutAdaptive(context),
                )
              : SwipeActionStyle(
                  label: isRecurringAdvance
                      ? l10n.tr('roo_p5_next_due')
                      : l10n.tr('complete'),
                  icon: isRecurringAdvance
                      ? Icons.event_repeat_rounded
                      : Icons.check_rounded,
                  color: sage,
                ),
          swipeLeftStyle: SwipeActionStyle(
            label: l10n.tr('delete'),
            icon: Icons.delete_outline_rounded,
            color: coral,
          ),
          onSwipeRight: () => _toggleReminderWithUndo(context, provider, item),
          onSwipeLeft: () => _deleteReminderWithUndo(context, provider, item),
          child: InkWell(
            key: Key('reminder_row_${item.id}'),
            onTap: () => _showReminderDialog(existing: item),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 20, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SanctuaryCircularCheckRing(
                    ringKey: Key('reminder_ring_${item.id}'),
                    isChecked: item.isCompleted,
                    activeColor: sage,
                    circleSize: 19,
                    tapTargetSize: 48,
                    semanticLabel: item.title,
                    onTap: () => _toggleReminderWithUndo(
                      context,
                      provider,
                      item,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            decoration: item.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                            color: item.isCompleted
                                ? AppColors.textMuted(context)
                                : AppColors.textPrimary(context),
                          ),
                        ),
                        if (item.notes.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            item.notes,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                        ],
                        const SizedBox(height: 3),
                        Text(
                          footerParts.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isOverdue
                                ? coral
                                : AppColors.textMuted(context),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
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

  Widget _buildEmptyState(
    BuildContext context,
    AppLocalizations l10n,
    Color sage,
  ) {
    return Center(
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
                  Icons.done_all_rounded,
                  size: 40,
                  color: sage,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.tr('roo_p5_all_caught_up'),
              style: TextStyle(
                fontSize: 15.5,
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final coral = AppColors.rooAdaptive(context);

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom + 22,
        left: 20,
        right: 20,
        top: 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.sheetSurface(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
                    color: AppColors.scrimHandle(context),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Row(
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
                  TextButton(
                    onPressed: _save,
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
                controller: _titleController,
                autofocus: widget.existing == null,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  labelText: l10n.tr('roo_p5_reminder_what_field'),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notesController,
                style: const TextStyle(fontSize: 13.5),
                decoration: InputDecoration(
                  labelText: l10n.tr('roo_p5_task_notes_field'),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: Icon(
                        Icons.calendar_today_rounded,
                        size: 14,
                        color: coral,
                      ),
                      label: Text(
                        l10n.formatDate(_dueDate, 'EEE, MMM d'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: AppColors.hairline(context),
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
                      onPressed: _pickTime,
                      icon: Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: coral,
                      ),
                      label: Text(
                        _dueTime.format(context),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textPrimary(context),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: AppColors.hairline(context),
                          width: 0.5,
                        ),
                        minimumSize: const Size(48, 42),
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: ReminderRecurrence.values.map((rec) {
                  final sel = _recurrence == rec;
                  final label = switch (rec) {
                    ReminderRecurrence.none => l10n.tr('once'),
                    ReminderRecurrence.daily => l10n.tr('departure_rec_daily'),
                    ReminderRecurrence.weekdays =>
                      l10n.tr('roo_preset_weekdays'),
                    ReminderRecurrence.weekly => l10n.tr('weekly'),
                    ReminderRecurrence.monthly => l10n.tr('monthly'),
                  };
                  return ChoiceChip(
                    selected: sel,
                    showCheckmark: false,
                    label: Text(
                      label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: sel ? FontWeight.w600 : FontWeight.w400,
                        color:
                            sel ? Colors.white : AppColors.textPrimary(context),
                      ),
                    ),
                    backgroundColor: AppColors.inactiveIconFill(context),
                    selectedColor: coral,
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                    onSelected: (_) => setState(() => _recurrence = rec),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: AlarmCategory.predefined.map((cat) {
                  final sel = _category.type == cat.type;
                  return ChoiceChip(
                    selected: sel,
                    showCheckmark: false,
                    label: Text(
                      l10n.categoryName(cat.type),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: sel ? FontWeight.w600 : FontWeight.w400,
                        color:
                            sel ? Colors.white : AppColors.textPrimary(context),
                      ),
                    ),
                    backgroundColor: AppColors.inactiveIconFill(context),
                    selectedColor: coral,
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                    onSelected: (_) => setState(() => _category = cat),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
