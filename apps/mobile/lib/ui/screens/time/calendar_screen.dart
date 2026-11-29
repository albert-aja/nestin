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
import '../../widgets/category_badge.dart';
import '../../widgets/linked_entities_section.dart';
import '../../widgets/nlp_date_detector_chip.dart';
import '../../widgets/sanctuary_roo_controls.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _selectedDate = DateTime.now();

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

  void _showAddEventDialog() {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final locController = TextEditingController();
    DateTime eventDate = _selectedDate;
    TimeOfDay startTime = const TimeOfDay(hour: 10, minute: 0);
    AlarmCategory category = AlarmCategory.fromType(AlarmCategoryType.work);
    ParsedDateResult? parsedNlp;

    BeforeYouGoProvider? bygProvider;
    try {
      bygProvider = Provider.of<BeforeYouGoProvider>(context, listen: false);
    } catch (_) {}
    var attachBeforeYouGo = false;
    var selectedPresetId =
        bygProvider?.activePresetId ?? DeparturePreset.everydayPresetId;
    var selectedLeadMinutes = 15;
    var customLeadMode = false;
    final customLeadCtrl = TextEditingController(text: '15');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final l10n = context.l10n;
            final rooAccent = AppColors.rooAdaptive(context);
            final scoutAccent = AppColors.scoutAdaptive(context);
            final isDark = AppColors.isDark(context);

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
                            l10n.tr('roo_p5_new_event'),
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
                        label: l10n.tr('roo_p5_event_title_field'),
                        hint: l10n.tr('roo_p5_task_title_hint'),
                        prefixIcon: Icons.event_rounded,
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

                    // Borderless Date & Time Pickers
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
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
                              size: 15,
                              color: rooAccent,
                            ),
                            label: Text(
                              l10n.formatDate(eventDate, 'EEE, MMM d'),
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
                                initialTime: startTime,
                              );
                              if (picked != null) {
                                setSheetState(() => startTime = picked);
                              }
                            },
                            icon: Icon(
                              Icons.schedule_rounded,
                              size: 15,
                              color: rooAccent,
                            ),
                            label: Text(
                              startTime.format(context),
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
                      controller: descController,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: _warmSheetInput(
                        context,
                        label: l10n.tr('roo_p5_event_desc_field'),
                        prefixIcon: Icons.notes_rounded,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: locController,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: _warmSheetInput(
                        context,
                        label: l10n.tr('roo_p5_event_loc_field'),
                        prefixIcon: Icons.location_on_outlined,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Borderless Category Pills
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
                                  fontSize: 12,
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

                    // Borderless Scout BeforeYouGo Heads-Up Section
                    if (bygProvider != null) ...[
                      const SizedBox(height: 14),
                      Material(
                        color: attachBeforeYouGo
                            ? scoutAccent.withValues(
                                alpha: isDark ? 0.16 : 0.10,
                              )
                            : AppColors.recessedSurface(context),
                        borderRadius: BorderRadius.circular(18),
                        clipBehavior: Clip.antiAlias,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              activeThumbColor: Colors.white,
                              activeTrackColor: scoutAccent,
                              title: Text(
                                l10n.tr('roo_p5_byg_headsup_title'),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary(context),
                                ),
                              ),
                              subtitle: Text(
                                l10n.tr('roo_p5_byg_headsup_sub'),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary(context),
                                ),
                              ),
                              value: attachBeforeYouGo,
                              onChanged: (v) =>
                                  setSheetState(() => attachBeforeYouGo = v),
                            ),
                            if (attachBeforeYouGo) ...[
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: selectedPresetId,
                                decoration: _warmSheetInput(
                                  context,
                                  label: l10n.tr('roo_p5_byg_preset_field'),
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
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  ...[0, 10, 15, 30, 45, 60].map((m) {
                                    final isSel = !customLeadMode &&
                                        selectedLeadMinutes == m;
                                    return ChoiceChip(
                                      selected: isSel,
                                      showCheckmark: false,
                                      backgroundColor:
                                          AppColors.cardSurface(context),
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
                                          fontWeight: isSel
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color: isSel
                                              ? Colors.white
                                              : AppColors.textPrimary(context),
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
                                        AppColors.cardSurface(context),
                                    selectedColor: scoutAccent,
                                    side: BorderSide.none,
                                    shape: const StadiumBorder(),
                                    label: Text(
                                      l10n.tr('roo_p5_byg_custom'),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: customLeadMode
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: customLeadMode
                                            ? Colors.white
                                            : AppColors.textPrimary(context),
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
                                  decoration: _warmSheetInput(
                                    context,
                                    label:
                                        l10n.tr('roo_p5_byg_custom_mins_field'),
                                  ),
                                  onChanged: (txt) {
                                    final parsed = int.tryParse(txt.trim());
                                    if (parsed != null) {
                                      setSheetState(() {
                                        selectedLeadMinutes =
                                            parsed.clamp(0, 180);
                                      });
                                    }
                                  },
                                ),
                              ],
                            ],
                          ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),

                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        onPressed: () async {
                          var t = titleController.text.trim();
                          if (t.isNotEmpty) {
                            if (parsedNlp != null &&
                                parsedNlp!.hasMatch &&
                                t == parsedNlp!.originalText) {
                              t = parsedNlp!.cleanTitle;
                            }
                            final calEvent = CalendarEvent(
                              id: const Uuid().v4(),
                              title: t,
                              description: descController.text.trim(),
                              location: locController.text.trim().isNotEmpty
                                  ? locController.text.trim()
                                  : null,
                              date: eventDate,
                              startTime: startTime,
                              hasReminder: attachBeforeYouGo,
                              beforeYouGoPresetId:
                                  attachBeforeYouGo ? selectedPresetId : null,
                              departureLeadMinutes: attachBeforeYouGo
                                  ? selectedLeadMinutes
                                  : null,
                              category: category,
                              createdAt: DateTime.now(),
                            );
                            await Provider.of<CalendarProvider>(
                              context,
                              listen: false,
                            ).addEvent(calEvent);
                            if (attachBeforeYouGo && bygProvider != null) {
                              await bygProvider.upsertFromCalendarEvent(
                                calEvent,
                                presetId: selectedPresetId,
                                leadMinutes: selectedLeadMinutes,
                              );
                            }
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: rooAccent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          l10n.tr('roo_p5_save_event'),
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final calendarProvider = Provider.of<CalendarProvider>(context);
    BeforeYouGoProvider? bygProvider;
    try {
      bygProvider = Provider.of<BeforeYouGoProvider>(context);
    } catch (_) {}
    final dayEvents = calendarProvider.eventsForDate(_selectedDate);
    final rooAccent = AppColors.rooAdaptive(context);
    final scoutAccent = AppColors.scoutAdaptive(context);
    final isDark = AppColors.isDark(context);

    return Scaffold(
      key: const Key('calendar_screen'),
      body: Column(
        children: [
          // Borderless 14-Day Strip with Soft Terracotta Selected Circle + 5dp Event Dots
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 6),
            child: SizedBox(
              height: 78,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: 14,
                itemBuilder: (context, index) {
                  final date = DateTime.now().add(Duration(days: index - 2));
                  final isSelected = date.year == _selectedDate.year &&
                      date.month == _selectedDate.month &&
                      date.day == _selectedDate.day;
                  final dayEventsCount =
                      calendarProvider.eventsForDate(date).length;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedDate = date);
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 52,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? rooAccent.withValues(alpha: isDark ? 0.18 : 0.12)
                              : AppColors.cardSurface(context),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: isDark
                              ? null
                              : [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              l10n.formatDate(date, 'EEE').toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? rooAccent
                                    : AppColors.textSecondary(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? rooAccent
                                    : Colors.transparent,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                date.day.toString(),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textPrimary(context),
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: dayEventsCount > 0
                                    ? rooAccent
                                    : Colors.transparent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Selected Day Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.formatDate(_selectedDate, 'EEEE, MMMM d'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.tr('scheduled_2', {
                          'dayEvents_length': dayEvents.length,
                          'dayEvents_events': dayEvents.length == 1
                              ? l10n.tr('roo_p5_event_singular')
                              : l10n.tr('roo_p5_event_plural'),
                        }),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary(context),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: rooAccent.withValues(alpha: isDark ? 0.22 : 0.14),
                  shape: const CircleBorder(),
                  child: IconButton(
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 48),
                    icon: Icon(Icons.add_rounded, color: rooAccent),
                    tooltip: l10n.tr('roo_p5_new_event'),
                    onPressed: _showAddEventDialog,
                  ),
                ),
              ],
            ),
          ),

          // Chronological Agenda Cards
          Expanded(
            child: dayEvents.isEmpty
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
                                Icons.event_available_rounded,
                                size: 44,
                                color: AppColors.textSecondary(context),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.tr('no_events_for_this_date'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.tr('tap_to_schedule_a_meeting_activity'),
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
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                    itemCount: dayEvents.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final event = dayEvents[index];
                      return SanctuaryCard(
                        cardKey: Key('calendar_event_card_${event.id}'),
                        padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Slim 3dp Rounded Left Category Accent Pill
                              Container(
                                width: 3.5,
                                margin: const EdgeInsets.symmetric(vertical: 2),
                                decoration: BoxDecoration(
                                  color: event.category.color,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          event.formattedTime(),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: rooAccent,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                        CategoryBadge(
                                          category: event.category,
                                          compact: true,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      event.title,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary(context),
                                      ),
                                    ),
                                    if (event.description.isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        event.description,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color:
                                              AppColors.textSecondary(context),
                                        ),
                                      ),
                                    ],
                                    if (event.location != null &&
                                        event.location!.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.location_on_outlined,
                                            size: 12.5,
                                            color: AppColors.textSecondary(
                                              context,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              event.location!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: AppColors.textSecondary(
                                                  context,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],

                                    // Softened Clickable Scout BeforeYouGo Pill (Dusty Denim Soft Wash)
                                    if (event.hasDepartureHeadsUp) ...[
                                      const SizedBox(height: 8),
                                      InkWell(
                                        onTap: bygProvider == null
                                            ? null
                                            : () => BeforeYouGoSheet.show(
                                                  context,
                                                  initialPresetId: event
                                                      .beforeYouGoPresetId,
                                                ),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: scoutAccent.withValues(
                                              alpha: isDark ? 0.18 : 0.12,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.door_front_door_outlined,
                                                size: 13,
                                                color: scoutAccent,
                                              ),
                                              const SizedBox(width: 5),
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
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w500,
                                                    color:
                                                        AppColors.textPrimary(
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
                                    ],
                                  ],
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (bygProvider != null &&
                                      event.startTime != null)
                                    IconButton(
                                      constraints: const BoxConstraints(
                                        minWidth: 40,
                                        minHeight: 40,
                                      ),
                                      tooltip: event.hasDepartureHeadsUp
                                          ? l10n.tr('roo_p5_byg_edit_tooltip')
                                          : l10n.tr('roo_p5_byg_add_tooltip'),
                                      icon: Icon(
                                        Icons.door_front_door_outlined,
                                        size: 17,
                                        color: event.hasDepartureHeadsUp
                                            ? scoutAccent
                                            : AppColors.textSecondary(context),
                                      ),
                                      onPressed: () {
                                        final existingDep = bygProvider!
                                            .findEventByLinkedCalendarId(
                                          event.id,
                                        );
                                        showDepartureEventEditorDialog(
                                          context,
                                          existing: existingDep,
                                          linkCalendarEvent: event,
                                        );
                                      },
                                    ),
                                  IconButton(
                                    constraints: const BoxConstraints(
                                      minWidth: 40,
                                      minHeight: 40,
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
                                              entityType:
                                                  LinkEntityType.calendarEvent,
                                              entityId: event.id,
                                              entityTitle: event.title,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  IconButton(
                                    constraints: const BoxConstraints(
                                      minWidth: 40,
                                      minHeight: 40,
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
                                          LinkEntityType.calendarEvent,
                                          event.id,
                                        );
                                      } catch (_) {}
                                      bygProvider
                                          ?.removeByLinkedCalendarEventId(
                                        event.id,
                                      );
                                      calendarProvider.deleteEvent(event.id);
                                    },
                                  ),
                                ],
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
  }
}
