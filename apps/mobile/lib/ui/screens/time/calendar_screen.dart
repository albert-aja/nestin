import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/alarm_category.dart';
import '../../../data/models/before_you_go.dart';
import '../../../data/models/calendar_event.dart';
import '../../../data/models/entity_link.dart';
import '../../../domain/nlp/natural_language_date_parser.dart';
import '../../../providers/before_you_go_provider.dart';
import '../../../providers/calendar_provider.dart';
import '../../../providers/cross_module_link_provider.dart';
import '../../widgets/before_you_go_sheet.dart';
import '../../widgets/linked_entities_section.dart';
import '../../widgets/nlp_date_detector_chip.dart';
import '../../widgets/sanctuary_roo_controls.dart';
import '../../widgets/swipe_action_card.dart';

class CalendarScreen extends StatefulWidget {
  final bool embedded;

  const CalendarScreen({
    super.key,
    this.embedded = false,
  });

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _selectedDate = DateTime.now();
  int _slideDirection = 1;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _selectDate(DateTime next) {
    if (_isSameDay(next, _selectedDate)) return;
    HapticFeedback.selectionClick();
    setState(() {
      _slideDirection = next.isAfter(_selectedDate) ? 1 : -1;
      _selectedDate = DateTime(next.year, next.month, next.day);
    });
  }

  Future<void> _pickMonthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365 * 3)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null) {
      _selectDate(picked);
    }
  }

  /// Opens the Event Editor pre-populated in **Edit Mode** when [existing] is
  /// supplied (fixing the Edit Event bug), or in Create Mode otherwise.
  void _showEventEditorSheet({CalendarEvent? existing}) {
    final titleController = TextEditingController(text: existing?.title ?? '');
    final descController =
        TextEditingController(text: existing?.description ?? '');
    final locController = TextEditingController(text: existing?.location ?? '');
    DateTime eventDate = existing?.date ?? _selectedDate;
    TimeOfDay startTime =
        existing?.startTime ?? const TimeOfDay(hour: 10, minute: 0);
    AlarmCategory category =
        existing?.category ?? AlarmCategory.fromType(AlarmCategoryType.work);
    ParsedDateResult? parsedNlp;

    BeforeYouGoProvider? bygProvider;
    try {
      bygProvider = Provider.of<BeforeYouGoProvider>(context, listen: false);
    } catch (_) {}

    var attachBeforeYouGo = existing?.hasDepartureHeadsUp ?? false;
    var selectedPresetId = existing?.beforeYouGoPresetId ??
        bygProvider?.activePresetId ??
        DeparturePreset.everydayPresetId;
    var selectedLeadMinutes = existing?.departureLeadMinutes ?? 15;
    var customLeadMode = ![0, 10, 15, 30, 45, 60].contains(selectedLeadMinutes);
    final customLeadCtrl =
        TextEditingController(text: selectedLeadMinutes.toString());

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final l10n = sheetCtx.l10n;
            final coral = AppColors.rooAdaptive(sheetCtx);
            final scoutAccent = AppColors.scoutAdaptive(sheetCtx);

            return Container(
              key: const Key('calendar_event_editor_sheet'),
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
                                  ? l10n.tr('roo_p5_new_event')
                                  : l10n.tr('roo_edit_event'),
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary(sheetCtx),
                              ),
                            ),
                          ),
                          TextButton(
                            key: const Key('calendar_event_save_btn'),
                            onPressed: () async {
                              var t = titleController.text.trim();
                              if (t.isEmpty) return;
                              if (parsedNlp != null &&
                                  parsedNlp!.hasMatch &&
                                  t == parsedNlp!.originalText) {
                                t = parsedNlp!.cleanTitle;
                              }
                              final calEvent = CalendarEvent(
                                id: existing?.id ?? const Uuid().v4(),
                                title: t,
                                description: descController.text.trim(),
                                location: locController.text.trim().isNotEmpty
                                    ? locController.text.trim()
                                    : null,
                                date: eventDate,
                                startTime: startTime,
                                endTime: existing?.endTime,
                                hasReminder: attachBeforeYouGo ||
                                    (existing?.hasReminder ?? false),
                                beforeYouGoPresetId: attachBeforeYouGo
                                    ? selectedPresetId
                                    : null,
                                departureLeadMinutes: attachBeforeYouGo
                                    ? selectedLeadMinutes
                                    : null,
                                category: category,
                                createdAt: existing?.createdAt ?? DateTime.now(),
                              );

                              final calProvider = Provider.of<CalendarProvider>(
                                sheetCtx,
                                listen: false,
                              );
                              if (existing != null) {
                                await calProvider.updateEvent(calEvent);
                              } else {
                                await calProvider.addEvent(calEvent);
                              }

                              if (bygProvider != null) {
                                if (attachBeforeYouGo) {
                                  await bygProvider.upsertFromCalendarEvent(
                                    calEvent,
                                    presetId: selectedPresetId,
                                    leadMinutes: selectedLeadMinutes,
                                  );
                                } else if (existing != null) {
                                  await bygProvider
                                      .removeByLinkedCalendarEventId(
                                    existing.id,
                                  );
                                }
                              }
                              if (sheetCtx.mounted) {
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
                      TextField(
                        key: const Key('calendar_event_title_input'),
                        controller: titleController,
                        autofocus: existing == null,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.tr('roo_p5_event_title_field'),
                          hintText: l10n.tr('roo_p5_task_title_hint'),
                        ),
                        onChanged: (text) {
                          final res = NaturalLanguageDateParser.parse(text);
                          if (res.hasMatch) {
                            setSheetState(() {
                              parsedNlp = res;
                              if (res.date != null) eventDate = res.date!;
                              if (res.time != null) startTime = res.time!;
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
                                  initialDate: eventDate,
                                  firstDate: DateTime.now()
                                      .subtract(const Duration(days: 365)),
                                  lastDate: DateTime.now()
                                      .add(const Duration(days: 365 * 3)),
                                );
                                if (picked != null) {
                                  setSheetState(() => eventDate = picked);
                                }
                              },
                              icon: Icon(
                                Icons.calendar_today_rounded,
                                size: 14,
                                color: coral,
                              ),
                              label: Text(
                                l10n.formatDate(eventDate, 'EEE, MMM d'),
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
                                  initialTime: startTime,
                                );
                                if (picked != null) {
                                  setSheetState(() => startTime = picked);
                                }
                              },
                              icon: Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: coral,
                              ),
                              label: Text(
                                startTime.format(sheetCtx),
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
                        controller: locController,
                        style: const TextStyle(fontSize: 13.5),
                        decoration: InputDecoration(
                          labelText: l10n.tr('roo_p5_event_loc_field'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: descController,
                        style: const TextStyle(fontSize: 13.5),
                        decoration: InputDecoration(
                          labelText: l10n.tr('roo_p5_event_desc_field'),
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
                            backgroundColor:
                                AppColors.inactiveIconFill(sheetCtx),
                            selectedColor: coral,
                            side: BorderSide.none,
                            shape: const StadiumBorder(),
                            onSelected: (val) {
                              if (val) setSheetState(() => category = cat);
                            },
                          );
                        }).toList(),
                      ),
                      if (bygProvider != null) ...[
                        const SizedBox(height: 12),
                        const OpenCanvasHairline(),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 8),
                                  Text(
                                    l10n.tr('roo_p5_byg_headsup_title'),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textPrimary(sheetCtx),
                                    ),
                                  ),
                                  Text(
                                    l10n.tr('roo_p5_byg_headsup_sub'),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary(sheetCtx),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            OpenCanvasRooSwitch(
                              value: attachBeforeYouGo,
                              onChanged: (v) =>
                                  setSheetState(() => attachBeforeYouGo = v),
                            ),
                          ],
                        ),
                        if (attachBeforeYouGo) ...[
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: bygProvider.presets
                                    .any((p) => p.id == selectedPresetId)
                                ? selectedPresetId
                                : bygProvider.presets.first.id,
                            decoration: InputDecoration(
                              labelText: l10n.tr('roo_p5_byg_preset_field'),
                            ),
                            items: bygProvider.presets
                                .map(
                                  (p) => DropdownMenuItem(
                                    value: p.id,
                                    child: Text(
                                      l10n.tr('roo_p5_byg_preset_items', {
                                        'name': p.name,
                                        'count': p.totalCount,
                                      }),
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setSheetState(() => selectedPresetId = v);
                              }
                            },
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ...[0, 10, 15, 30, 45, 60].map((m) {
                                final isSel =
                                    !customLeadMode && selectedLeadMinutes == m;
                                return ChoiceChip(
                                  selected: isSel,
                                  showCheckmark: false,
                                  backgroundColor:
                                      AppColors.inactiveIconFill(sheetCtx),
                                  selectedColor: scoutAccent,
                                  side: BorderSide.none,
                                  shape: const StadiumBorder(),
                                  label: Text(
                                    m == 0
                                        ? l10n.tr('roo_p5_byg_at_time')
                                        : l10n.tr('roo_p5_byg_mins_before', {
                                            'mins': m,
                                          }),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: isSel
                                          ? Colors.white
                                          : AppColors.textPrimary(sheetCtx),
                                    ),
                                  ),
                                  onSelected: (_) {
                                    setSheetState(() {
                                      customLeadMode = false;
                                      selectedLeadMinutes = m;
                                      customLeadCtrl.text = m.toString();
                                    });
                                  },
                                );
                              }),
                              ChoiceChip(
                                selected: customLeadMode,
                                showCheckmark: false,
                                backgroundColor:
                                    AppColors.inactiveIconFill(sheetCtx),
                                selectedColor: scoutAccent,
                                side: BorderSide.none,
                                shape: const StadiumBorder(),
                                label: Text(
                                  l10n.tr('roo_p5_byg_custom'),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: customLeadMode
                                        ? Colors.white
                                        : AppColors.textPrimary(sheetCtx),
                                  ),
                                ),
                                onSelected: (_) => setSheetState(
                                  () => customLeadMode = true,
                                ),
                              ),
                            ],
                          ),
                          if (customLeadMode) ...[
                            const SizedBox(height: 8),
                            TextField(
                              controller: customLeadCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText:
                                    l10n.tr('roo_p5_byg_custom_mins_field'),
                              ),
                              onChanged: (txt) {
                                final parsed = int.tryParse(txt.trim());
                                if (parsed != null) {
                                  setSheetState(() {
                                    selectedLeadMinutes = parsed.clamp(0, 180);
                                  });
                                }
                              },
                            ),
                          ],
                        ],
                      ],
                      if (existing != null) ...[
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () {
                              Navigator.pop(sheetCtx);
                              showModalBottomSheet<void>(
                                context: context,
                                backgroundColor:
                                    AppColors.sheetSurface(context),
                                builder: (_) => SafeArea(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: LinkedEntitiesSection(
                                      entityType: LinkEntityType.calendarEvent,
                                      entityId: existing.id,
                                      entityTitle: existing.title,
                                    ),
                                  ),
                                ),
                              );
                            },
                            icon: Icon(
                              Icons.hub_outlined,
                              size: 16,
                              color: scoutAccent,
                            ),
                            label: Text(
                              l10n.tr('roo_p5_linked_items_tooltip'),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: scoutAccent,
                              ),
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

  Future<void> _deleteEventWithUndo(
    BuildContext context,
    CalendarProvider calendarProvider,
    BeforeYouGoProvider? bygProvider,
    CalendarEvent event,
  ) async {
    final l10n = context.l10n;
    final coral = AppColors.rooAdaptive(context);
    final snapshot = event;
    final idx = calendarProvider.indexOfEvent(event.id);
    try {
      Provider.of<CrossModuleLinkProvider>(
        context,
        listen: false,
      ).removeAllLinksFor(LinkEntityType.calendarEvent, event.id);
    } catch (_) {}
    bygProvider?.removeByLinkedCalendarEventId(event.id);
    await calendarProvider.deleteEvent(event.id);
    if (!context.mounted) return;
    showUndoSnackBar(
      context: context,
      message: l10n.tr('roo_p5_toast_deleted', {'title': snapshot.title}),
      color: coral,
      icon: Icons.delete_outline_rounded,
      onUndo: () => calendarProvider.restoreEvent(snapshot, index: idx),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final calendarProvider = Provider.of<CalendarProvider>(context);
    BeforeYouGoProvider? bygProvider;
    try {
      bygProvider = Provider.of<BeforeYouGoProvider>(context);
    } catch (_) {}
    final now = DateTime.now();
    final isViewingToday = _isSameDay(_selectedDate, now);
    final dayEvents = calendarProvider.eventsForDate(_selectedDate);
    final canvasBg = AppColors.openCanvas(context);
    final coral = AppColors.rooAdaptive(context);
    final scoutAccent = AppColors.scoutAdaptive(context);
    final isDark = AppColors.isDark(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final isEmbedded =
        widget.embedded || DefaultTabController.maybeOf(context) != null;

    // Bare 7-day week anchored on Monday of _selectedDate
    final weekStart = _selectedDate
        .subtract(Duration(days: _selectedDate.weekday - DateTime.monday));
    final weekDays =
        List<DateTime>.generate(7, (i) => weekStart.add(Duration(days: i)));

    final body = Column(
      children: [
        // Month/Year picker + Today jump link
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 16, 4),
          child: Row(
            children: [
              InkWell(
                key: const Key('calendar_month_picker_btn'),
                onTap: _pickMonthDate,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.formatDate(_selectedDate, 'MMMM yyyy'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: AppColors.textSecondary(context),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              if (!isViewingToday)
                TextButton(
                  key: const Key('calendar_jump_today_btn'),
                  onPressed: () => _selectDate(now),
                  style: TextButton.styleFrom(
                    foregroundColor: coral,
                    minimumSize: const Size(48, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: Text(
                    l10n.tr('today'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: coral,
                    ),
                  ),
                ),
            ],
          ),
        ),

        // Bare 7-Day Week Strip (no boxes around inactive days)
        GestureDetector(
          onHorizontalDragEnd: (details) {
            final vx = details.primaryVelocity ?? 0;
            if (vx < -180) {
              _selectDate(_selectedDate.add(const Duration(days: 7)));
            } else if (vx > 180) {
              _selectDate(_selectedDate.subtract(const Duration(days: 7)));
            }
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
            child: Row(
              children: weekDays.map((date) {
                final isSelected = _isSameDay(date, _selectedDate);
                final isToday = _isSameDay(date, now);
                final hasEvents =
                    calendarProvider.eventsForDate(date).isNotEmpty;

                return Expanded(
                  child: InkWell(
                    key: Key(
                      'calendar_day_${date.year}_${date.month}_${date.day}',
                    ),
                    onTap: () => _selectDate(date),
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.formatDate(date, 'EEEEE').toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: isSelected
                                  ? coral
                                  : AppColors.textMuted(context),
                            ),
                          ),
                          const SizedBox(height: 6),
                          AnimatedContainer(
                            duration: disableAnimations
                                ? Duration.zero
                                : const Duration(milliseconds: 160),
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected ? coral : Colors.transparent,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${date.day}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected || isToday
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: isSelected
                                    ? Colors.white
                                    : (isToday
                                        ? coral
                                        : AppColors.textPrimary(context)),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: hasEvents
                                  ? (isSelected
                                      ? coral
                                      : AppColors.textMuted(context))
                                  : Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        const OpenCanvasHairline(),

        // Cardless Time-Anchored Agenda with horizontal swipe between days
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragEnd: (details) {
              final vx = details.primaryVelocity ?? 0;
              if (vx < -220) {
                _selectDate(_selectedDate.add(const Duration(days: 1)));
              } else if (vx > 220) {
                _selectDate(_selectedDate.subtract(const Duration(days: 1)));
              }
            },
            child: AnimatedSwitcher(
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              transitionBuilder: (child, animation) {
                if (disableAnimations) return child;
                final offsetTween = Tween<Offset>(
                  begin: Offset(0.06 * _slideDirection, 0),
                  end: Offset.zero,
                );
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: animation.drive(offsetTween),
                    child: child,
                  ),
                );
              },
              child: dayEvents.isEmpty
                  ? Center(
                      key: ValueKey('empty_${_selectedDate.toIso8601String()}'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 72,
                              height: 72,
                              child: Image.asset(
                                'assets/mascots/sprites/roo/quiet_day.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.event_available_rounded,
                                  size: 38,
                                  color: AppColors.textMuted(context),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.tr('no_events_for_this_date'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.tr('tap_to_schedule_a_meeting_activity'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      key: ValueKey('list_${_selectedDate.toIso8601String()}'),
                      padding: const EdgeInsets.only(bottom: 36),
                      itemCount: dayEvents.length,
                      itemBuilder: (context, index) {
                        final event = dayEvents[index];
                        final timeLabel = event.startTime != null
                            ? '${event.startTime!.hour.toString().padLeft(2, '0')}:${event.startTime!.minute.toString().padLeft(2, '0')}'
                            : l10n.tr('all_day');

                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SwipeActionCard.deleteOnly(
                              key: ValueKey('cal_swipe_${event.id}'),
                              dismissKey: ValueKey('cal_dismiss_${event.id}'),
                              swipeLeftStyle: SwipeActionStyle(
                                label: l10n.tr('delete'),
                                icon: Icons.delete_outline_rounded,
                                color: coral,
                              ),
                              onSwipeLeft: () => _deleteEventWithUndo(
                                context,
                                calendarProvider,
                                bygProvider,
                                event,
                              ),
                              child: InkWell(
                                key: Key('calendar_event_card_${event.id}'),
                                onTap: () =>
                                    _showEventEditorSheet(existing: event),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    14,
                                    20,
                                    14,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: 54,
                                        child: Padding(
                                          padding:
                                              const EdgeInsets.only(top: 1),
                                          child: Text(
                                            timeLabel,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.textSecondary(
                                                context,
                                              ),
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  width: 6,
                                                  height: 6,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: event.category.color,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    event.title,
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color:
                                                          AppColors.textPrimary(
                                                        context,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (event.location != null &&
                                                event.location!.isNotEmpty) ...[
                                              const SizedBox(height: 3),
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  left: 14,
                                                ),
                                                child: Text(
                                                  event.location!,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: AppColors.textMuted(
                                                      context,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ] else if (event
                                                .description.isNotEmpty) ...[
                                              const SizedBox(height: 3),
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  left: 14,
                                                ),
                                                child: Text(
                                                  event.description,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: AppColors.textMuted(
                                                      context,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                            if (event.hasDepartureHeadsUp) ...[
                                              const SizedBox(height: 7),
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  left: 14,
                                                ),
                                                child: InkWell(
                                                  onTap: bygProvider == null
                                                      ? null
                                                      : () =>
                                                          BeforeYouGoSheet.show(
                                                            context,
                                                            initialPresetId: event
                                                                .beforeYouGoPresetId,
                                                          ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    999,
                                                  ),
                                                  child: Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 9,
                                                      vertical: 4,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: scoutAccent
                                                          .withValues(
                                                        alpha: isDark
                                                            ? 0.16
                                                            : 0.10,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        999,
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          Icons
                                                              .door_front_door_outlined,
                                                          size: 12,
                                                          color: scoutAccent,
                                                        ),
                                                        const SizedBox(
                                                          width: 5,
                                                        ),
                                                        Flexible(
                                                          child: Text(
                                                            l10n.tr(
                                                              'roo_p5_byg_pill_label',
                                                              {
                                                                'mins': event
                                                                        .departureLeadMinutes ??
                                                                    15,
                                                              },
                                                            ),
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style: TextStyle(
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w500,
                                                              color: AppColors
                                                                  .textPrimary(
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
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const OpenCanvasHairline(indent: 20),
                          ],
                        );
                      },
                    ),
            ),
          ),
        ),
      ],
    );

    if (isEmbedded) {
      return ColoredBox(
        key: const Key('calendar_screen'),
        color: canvasBg,
        child: body,
      );
    }

    return Scaffold(
      key: const Key('calendar_screen'),
      backgroundColor: canvasBg,
      appBar: AppBar(
        backgroundColor: canvasBg,
        title: Text(l10n.tr('tab_calendar')),
        actions: [
          OpenCanvasTopAddButton(
            buttonKey: const Key('calendar_top_add_btn'),
            tooltip: l10n.tr('roo_p5_new_event'),
            onPressed: () => _showEventEditorSheet(),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: body,
    );
  }
}
