import 'package:material_ui/material_ui.dart';
import '../../core/l10n/app_language.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/utils/deterministic_hash.dart';
import '../services/weather_service.dart';

class DepartureChecklistItem {
  final String id;
  final String label;
  final bool isChecked;
  final bool isEssential;

  const DepartureChecklistItem({
    required this.id,
    required this.label,
    this.isChecked = false,
    this.isEssential = false,
  });

  DepartureChecklistItem copyWith({
    String? id,
    String? label,
    bool? isChecked,
    bool? isEssential,
  }) {
    return DepartureChecklistItem(
      id: id ?? this.id,
      label: label ?? this.label,
      isChecked: isChecked ?? this.isChecked,
      isEssential: isEssential ?? this.isEssential,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'isChecked': isChecked,
        'isEssential': isEssential,
      };

  factory DepartureChecklistItem.fromJson(Map<String, dynamic> json) {
    return DepartureChecklistItem(
      id: json['id'] as String? ?? 'item_${DateTime.now().microsecondsSinceEpoch}',
      label: json['label'] as String? ?? 'Item',
      isChecked: json['isChecked'] as bool? ?? false,
      isEssential: json['isEssential'] as bool? ?? false,
    );
  }
}

class DeparturePreset {
  static const String workPresetId = 'preset_work';
  static const String travelPresetId = 'preset_travel';
  static const String gymPresetId = 'preset_gym';
  static const String everydayPresetId = 'preset_everyday';

  static final List<IconData> availableIcons = [
    Icons.work_outline_rounded,
    Icons.flight_takeoff_rounded,
    Icons.fitness_center_rounded,
    Icons.door_front_door_outlined,
    Icons.school_outlined,
    Icons.shopping_bag_outlined,
    Icons.directions_car_outlined,
    Icons.backpack_outlined,
  ];

  static IconData resolvePresetIcon(int codePoint) {
    for (final icon in availableIcons) {
      if (icon.codePoint == codePoint) return icon;
    }
    return Icons.checklist_rounded;
  }

  final String id;
  final String name;
  final int iconCodePoint;
  final int colorValue;
  final List<DepartureChecklistItem> items;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DeparturePreset({
    required this.id,
    required this.name,
    required this.iconCodePoint,
    required this.colorValue,
    required this.items,
    this.isDefault = false,
    required this.createdAt,
    required this.updatedAt,
  });

  IconData get icon => resolvePresetIcon(iconCodePoint);
  Color get color => Color(colorValue);

  int get checkedCount => items.where((i) => i.isChecked).length;
  int get totalCount => items.length;
  bool get allChecked => items.isNotEmpty && checkedCount == totalCount;
  List<DepartureChecklistItem> get uncheckedItems =>
      items.where((i) => !i.isChecked).toList();

  double get completionFraction =>
      items.isEmpty ? 0.0 : (checkedCount / totalCount).clamp(0.0, 1.0);

  /// Formats a concise reminder summary highlighting essential/unchecked items.
  String buildReminderHighlight({int maxItems = 3}) {
    final l10n = AppLocalizations.current;
    if (items.isEmpty) {
      return l10n.tr('check_your_essentials_before_heading_out');
    }
    final remaining = uncheckedItems;
    if (remaining.isEmpty) {
      return l10n.tr('all_items_checked_ready', {'items_length': items.length, 'name': name});
    }
    final prioritized = [
      ...remaining.where((i) => i.isEssential),
      ...remaining.where((i) => !i.isEssential),
    ];
    final preview = prioritized.take(maxItems).map((i) => i.label).join(', ');
    final extra = prioritized.length - maxItems;
    if (extra > 0) {
      return l10n.tr('check_more', {'preview': preview, 'extra': extra});
    }
    return l10n.tr('check', {'preview': preview});
  }

  DeparturePreset copyWith({
    String? id,
    String? name,
    int? iconCodePoint,
    int? colorValue,
    List<DepartureChecklistItem>? items,
    bool? isDefault,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DeparturePreset(
      id: id ?? this.id,
      name: name ?? this.name,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      colorValue: colorValue ?? this.colorValue,
      items: items ?? this.items,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'iconCodePoint': iconCodePoint,
        'colorValue': colorValue,
        'items': items.map((e) => e.toJson()).toList(),
        'isDefault': isDefault,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory DeparturePreset.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>?) ?? const [];
    final created = json['createdAt'] != null
        ? DateTime.parse(json['createdAt'] as String)
        : DateTime.now();
    return DeparturePreset(
      id: json['id'] as String? ?? 'preset_custom',
      name: json['name'] as String? ?? 'Custom',
      iconCodePoint:
          (json['iconCodePoint'] as num?)?.toInt() ?? Icons.checklist_rounded.codePoint,
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFFF59E0B,
      items: rawItems
          .map((e) => DepartureChecklistItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      isDefault: json['isDefault'] as bool? ?? false,
      createdAt: created,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : created,
    );
  }

  static List<DeparturePreset> seedDefaults([DateTime? nowOverride]) {
    final now = nowOverride ?? DateTime.now();
    return [
      DeparturePreset(
        id: everydayPresetId,
        name: 'Everyday',
        iconCodePoint: Icons.door_front_door_outlined.codePoint,
        colorValue: 0xFF3B82F6,
        isDefault: true,
        createdAt: now,
        updatedAt: now,
        items: const [
          DepartureChecklistItem(
            id: 'ed_keys_wallet',
            label: 'Keys & Wallet',
            isEssential: true,
          ),
          DepartureChecklistItem(
            id: 'ed_phone_charger',
            label: 'Phone & Charger',
            isEssential: true,
          ),
          DepartureChecklistItem(
            id: 'ed_water',
            label: 'Water bottle',
          ),
          DepartureChecklistItem(
            id: 'ed_appliances',
            label: 'Turn off appliances',
          ),
          DepartureChecklistItem(
            id: 'ed_locks',
            label: 'Lock windows & doors',
          ),
        ],
      ),
      DeparturePreset(
        id: workPresetId,
        name: 'Work',
        iconCodePoint: Icons.work_outline_rounded.codePoint,
        colorValue: 0xFF6366F1,
        isDefault: true,
        createdAt: now,
        updatedAt: now,
        items: const [
          DepartureChecklistItem(
            id: 'wk_keys_wallet',
            label: 'Keys & Wallet',
            isEssential: true,
          ),
          DepartureChecklistItem(
            id: 'wk_phone_charger',
            label: 'Phone & Charger',
            isEssential: true,
          ),
          DepartureChecklistItem(
            id: 'wk_badge',
            label: 'Work ID / Badge',
            isEssential: true,
          ),
          DepartureChecklistItem(
            id: 'wk_laptop',
            label: 'Laptop & Power Adapter',
          ),
          DepartureChecklistItem(
            id: 'wk_water',
            label: 'Tumbler / Lunch',
          ),
        ],
      ),
      DeparturePreset(
        id: travelPresetId,
        name: 'Travel',
        iconCodePoint: Icons.flight_takeoff_rounded.codePoint,
        colorValue: 0xFFF59E0B,
        isDefault: true,
        createdAt: now,
        updatedAt: now,
        items: const [
          DepartureChecklistItem(
            id: 'tr_passport',
            label: 'Passport / ID & Boarding Pass',
            isEssential: true,
          ),
          DepartureChecklistItem(
            id: 'tr_keys_wallet',
            label: 'Keys & Wallet',
            isEssential: true,
          ),
          DepartureChecklistItem(
            id: 'tr_powerbank',
            label: 'Phone, Charger & Power Bank',
            isEssential: true,
          ),
          DepartureChecklistItem(
            id: 'tr_meds',
            label: 'Essential Medications & Toiletries',
          ),
          DepartureChecklistItem(
            id: 'tr_home_lock',
            label: 'Unplug appliances & lock home',
          ),
        ],
      ),
      DeparturePreset(
        id: gymPresetId,
        name: 'Gym',
        iconCodePoint: Icons.fitness_center_rounded.codePoint,
        colorValue: 0xFF10B981,
        isDefault: true,
        createdAt: now,
        updatedAt: now,
        items: const [
          DepartureChecklistItem(
            id: 'gm_shoes',
            label: 'Gym Bag & Sneakers',
            isEssential: true,
          ),
          DepartureChecklistItem(
            id: 'gm_keys',
            label: 'Keys, Wallet & Access Card',
            isEssential: true,
          ),
          DepartureChecklistItem(
            id: 'gm_water_towel',
            label: 'Water Bottle & Towel',
          ),
          DepartureChecklistItem(
            id: 'gm_earbuds',
            label: 'Phone & Earbuds',
          ),
          DepartureChecklistItem(
            id: 'gm_clothes',
            label: 'Change of Clothes & Locker Lock',
          ),
        ],
      ),
    ];
  }
}

enum DepartureRecurrenceType {
  oneTime('departure_rec_onetime'),
  daily('departure_rec_daily'),
  weekdays('departure_rec_weekdays'),
  weekends('departure_rec_weekends'),
  customDays('departure_rec_customdays');

  final String translationKey;

  String get label => AppLocalizations.current.tr(translationKey);

  const DepartureRecurrenceType(this.translationKey);

  static DepartureRecurrenceType fromName(String? raw) {
    return DepartureRecurrenceType.values.firstWhere(
      (v) => v.name == raw,
      orElse: () => DepartureRecurrenceType.oneTime,
    );
  }
}

enum DepartureHeadsUpStyle {
  banner('scout_heads_up_banner'),
  fullScreenCheckIn('scout_heads_up_fullscreen');

  final String translationKey;

  String get label => AppLocalizations.current.tr(translationKey);

  const DepartureHeadsUpStyle(this.translationKey);

  static DepartureHeadsUpStyle fromName(String? raw) {
    return DepartureHeadsUpStyle.values.firstWhere(
      (v) => v.name == raw,
      orElse: () => DepartureHeadsUpStyle.banner,
    );
  }
}

class DepartureEvent {
  static const int minLeadMinutes = 0;
  static const int maxLeadMinutes = 180;
  static const List<int> quickLeadMinuteOptions = [0, 5, 10, 15, 20, 30, 45, 60];

  final String id;
  final String title;
  final String presetId;
  final int hour;
  final int minute;
  final DepartureRecurrenceType recurrence;
  /// ISO weekdays: 1 = Mon .. 7 = Sun (used when recurrence == customDays/weekdays/weekends/daily).
  final Set<int> selectedDays;
  final DateTime? oneTimeDate;
  final int leadMinutes;
  final bool isEnabled;
  final DepartureHeadsUpStyle headsUpStyle;
  final String? linkedCalendarEventId;
  final String? lastCompletedDateKey;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DepartureEvent({
    required this.id,
    required this.title,
    required this.presetId,
    required this.hour,
    required this.minute,
    this.recurrence = DepartureRecurrenceType.oneTime,
    this.selectedDays = const {},
    this.oneTimeDate,
    this.leadMinutes = 15,
    this.isEnabled = true,
    this.headsUpStyle = DepartureHeadsUpStyle.banner,
    this.linkedCalendarEventId,
    this.lastCompletedDateKey,
    required this.createdAt,
    required this.updatedAt,
  });

  int get clampedLeadMinutes =>
      leadMinutes.clamp(minLeadMinutes, maxLeadMinutes);

  TimeOfDay get departureTimeOfDay => TimeOfDay(hour: hour, minute: minute);

  bool get isRecurring => recurrence != DepartureRecurrenceType.oneTime;

  String get formattedDepartureTime =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  String get formattedNotificationTime {
    final sample = DateTime(2026, 1, 2, hour, minute)
        .subtract(Duration(minutes: clampedLeadMinutes));
    return '${sample.hour.toString().padLeft(2, '0')}:${sample.minute.toString().padLeft(2, '0')}';
  }

  String get leadLabel =>
      clampedLeadMinutes == 0 ? 'At departure time' : '${clampedLeadMinutes}m before';

  String get recurrenceSummary {
    switch (recurrence) {
      case DepartureRecurrenceType.oneTime:
        if (oneTimeDate == null) return 'One-time';
        final d = oneTimeDate!;
        final now = DateTime.now();
        if (d.year == now.year && d.month == now.month && d.day == now.day) {
          return 'Today';
        }
        final tmrw = now.add(const Duration(days: 1));
        if (d.year == tmrw.year && d.month == tmrw.month && d.day == tmrw.day) {
          return 'Tomorrow';
        }
        const months = [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
        ];
        return '${months[d.month - 1]} ${d.day}';
      case DepartureRecurrenceType.daily:
        return 'Every day';
      case DepartureRecurrenceType.weekdays:
        return 'Mon–Fri';
      case DepartureRecurrenceType.weekends:
        return 'Sat–Sun';
      case DepartureRecurrenceType.customDays:
        if (selectedDays.isEmpty) return 'No days selected';
        const names = {
          1: 'Mon',
          2: 'Tue',
          3: 'Wed',
          4: 'Thu',
          5: 'Fri',
          6: 'Sat',
          7: 'Sun',
        };
        final sorted = selectedDays.toList()..sort();
        return sorted.map((d) => names[d] ?? '').where((s) => s.isNotEmpty).join(', ');
    }
  }

  bool isCompletedForDate(DateTime date) =>
      lastCompletedDateKey == formatDateKey(date);

  static String formatDateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  bool matchesDate(DateTime date) {
    switch (recurrence) {
      case DepartureRecurrenceType.oneTime:
        final target = oneTimeDate ?? createdAt;
        return target.year == date.year &&
            target.month == date.month &&
            target.day == date.day;
      case DepartureRecurrenceType.daily:
        return true;
      case DepartureRecurrenceType.weekdays:
        return date.weekday >= DateTime.monday && date.weekday <= DateTime.friday;
      case DepartureRecurrenceType.weekends:
        return date.weekday == DateTime.saturday ||
            date.weekday == DateTime.sunday;
      case DepartureRecurrenceType.customDays:
        return selectedDays.contains(date.weekday);
    }
  }

  DateTime departureDateTimeForDay(DateTime date) =>
      DateTime(date.year, date.month, date.day, hour, minute);

  DateTime notificationDateTimeForDay(DateTime date) =>
      departureDateTimeForDay(date)
          .subtract(Duration(minutes: clampedLeadMinutes));

  /// Returns next scheduled departure DateTime strictly after [now],
  /// or `null` if a one-time departure has already passed or no recurring day matched.
  DateTime? nextDepartureAfter(DateTime now) {
    if (recurrence == DepartureRecurrenceType.oneTime) {
      final base = oneTimeDate ?? createdAt;
      final candidate = departureDateTimeForDay(base);
      return candidate.isAfter(now) ? candidate : null;
    }

    for (var offset = 0; offset <= 7; offset++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: offset));
      if (!matchesDate(day)) continue;
      final candidate = departureDateTimeForDay(day);
      if (candidate.isAfter(now)) return candidate;
    }
    return null;
  }

  /// Returns next heads-up notification DateTime strictly after [now],
  /// accounting cleanly for day-rollover when leadMinutes crosses midnight
  /// (check tomorrow too if `notificationTime` falls at 23:xx the prior day).
  DateTime? nextNotificationAfter(DateTime now) {
    if (recurrence == DepartureRecurrenceType.oneTime) {
      final base = oneTimeDate ?? createdAt;
      final notifyAt = notificationDateTimeForDay(base);
      return notifyAt.isAfter(now) ? notifyAt : null;
    }

    for (var offset = 0; offset <= 8; offset++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: offset));
      if (!matchesDate(day)) continue;
      final notifyAt = notificationDateTimeForDay(day);
      if (notifyAt.isAfter(now)) return notifyAt;
    }
    return null;
  }

  /// Returns upcoming heads-up notification timestamps inside `[now, now + daysHorizon]`.
  List<DateTime> upcomingNotificationsWithin(
    DateTime now, {
    int daysHorizon = 7,
  }) {
    if (!isEnabled) return const [];
    if (recurrence == DepartureRecurrenceType.oneTime) {
      final base = oneTimeDate ?? createdAt;
      final notifyAt = notificationDateTimeForDay(base);
      if (notifyAt.isAfter(now)) return [notifyAt];
      return const [];
    }

    final cutoff = now.add(Duration(days: daysHorizon));
    final results = <DateTime>[];
    for (var offset = 0; offset <= daysHorizon + 1; offset++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: offset));
      if (!matchesDate(day)) continue;
      final notifyAt = notificationDateTimeForDay(day);
      if (notifyAt.isAfter(now) && !notifyAt.isAfter(cutoff)) {
        results.add(notifyAt);
      }
    }
    return results;
  }

  DepartureEvent copyWith({
    String? id,
    String? title,
    String? presetId,
    int? hour,
    int? minute,
    DepartureRecurrenceType? recurrence,
    Set<int>? selectedDays,
    DateTime? oneTimeDate,
    bool? clearOneTimeDate,
    int? leadMinutes,
    bool? isEnabled,
    DepartureHeadsUpStyle? headsUpStyle,
    String? linkedCalendarEventId,
    bool? clearLinkedCalendarEventId,
    String? lastCompletedDateKey,
    bool? clearLastCompletedDateKey,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DepartureEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      presetId: presetId ?? this.presetId,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      recurrence: recurrence ?? this.recurrence,
      selectedDays: selectedDays ?? this.selectedDays,
      oneTimeDate: clearOneTimeDate == true ? null : (oneTimeDate ?? this.oneTimeDate),
      leadMinutes: leadMinutes ?? this.leadMinutes,
      isEnabled: isEnabled ?? this.isEnabled,
      headsUpStyle: headsUpStyle ?? this.headsUpStyle,
      linkedCalendarEventId: clearLinkedCalendarEventId == true
          ? null
          : (linkedCalendarEventId ?? this.linkedCalendarEventId),
      lastCompletedDateKey: clearLastCompletedDateKey == true
          ? null
          : (lastCompletedDateKey ?? this.lastCompletedDateKey),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'presetId': presetId,
        'hour': hour,
        'minute': minute,
        'recurrence': recurrence.name,
        'selectedDays': selectedDays.toList()..sort(),
        'oneTimeDate': oneTimeDate?.toIso8601String(),
        'leadMinutes': leadMinutes,
        'isEnabled': isEnabled,
        'headsUpStyle': headsUpStyle.name,
        'linkedCalendarEventId': linkedCalendarEventId,
        'lastCompletedDateKey': lastCompletedDateKey,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory DepartureEvent.fromJson(Map<String, dynamic> json) {
    final created = json['createdAt'] != null
        ? DateTime.parse(json['createdAt'] as String)
        : DateTime.now();
    final rawDays = (json['selectedDays'] as List<dynamic>?) ?? const [];
    return DepartureEvent(
      id: json['id'] as String? ?? 'dep_${DateTime.now().microsecondsSinceEpoch}',
      title: json['title'] as String? ?? 'Departure',
      presetId: json['presetId'] as String? ?? DeparturePreset.everydayPresetId,
      hour: (json['hour'] as num?)?.toInt() ?? 8,
      minute: (json['minute'] as num?)?.toInt() ?? 0,
      recurrence: DepartureRecurrenceType.fromName(json['recurrence'] as String?),
      selectedDays: rawDays.map((e) => (e as num).toInt()).toSet(),
      oneTimeDate: json['oneTimeDate'] != null
          ? DateTime.parse(json['oneTimeDate'] as String)
          : null,
      leadMinutes: (json['leadMinutes'] as num?)?.toInt() ?? 15,
      isEnabled: json['isEnabled'] as bool? ?? true,
      headsUpStyle:
          DepartureHeadsUpStyle.fromName(json['headsUpStyle'] as String?),
      linkedCalendarEventId: json['linkedCalendarEventId'] as String?,
      lastCompletedDateKey: json['lastCompletedDateKey'] as String?,
      createdAt: created,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : created,
    );
  }
}

/// Result of applying a "Mark All Ready" transition across BeforeYouGo presets,
/// departure events, and active snooze entries.
class DepartureMarkAllReadyResult {
  final DeparturePreset preset;
  final DepartureEvent? event;
  final List<DeparturePreset> presets;
  final List<DepartureEvent> events;
  final List<DepartureSnooze> snoozes;
  final Set<String> clearedEventIds;

  const DepartureMarkAllReadyResult({
    required this.preset,
    required this.event,
    required this.presets,
    required this.events,
    required this.snoozes,
    required this.clearedEventIds,
  });
}

/// Represents a 5-minute snoozed BeforeYouGo heads-up notification stored
/// persistently across main and background isolates.
class DepartureSnooze {
  static const String payloadPrefix = 'before_you_go';
  static const Duration defaultSnoozeDuration = Duration(minutes: 5);
  static const int notificationBaseId = 81000;
  static const int snoozedNotificationBaseId = 200000;

  final String eventId;
  final String presetId;
  final String dateKey;
  final DateTime snoozedUntil;
  final int snoozeCount;

  const DepartureSnooze({
    required this.eventId,
    required this.presetId,
    required this.dateKey,
    required this.snoozedUntil,
    this.snoozeCount = 1,
  });

  String get slotKey => '$dateKey|$eventId';

  bool isActiveAt(DateTime now) => snoozedUntil.isAfter(now);

  String get formattedSnoozedUntil {
    final hh = snoozedUntil.hour.toString().padLeft(2, '0');
    final mm = snoozedUntil.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static String syntheticEventIdForPreset(String presetId) => 'active_$presetId';

  static String buildPayload(String eventId, String presetId) =>
      '$payloadPrefix|$eventId|$presetId';

  static ({String eventId, String presetId})? parsePayload(String? raw) {
    if (raw == null || !raw.startsWith('$payloadPrefix|')) return null;
    final parts = raw.split('|');
    if (parts.length < 3) return null;
    return (eventId: parts[1], presetId: parts[2]);
  }

  /// Parses payloads from notification shade actions, accepting both
  /// `before_you_go|<eventId>|<presetId>` and bare `before_you_go` targets.
  static ({String eventId, String presetId})? parseActionPayload(
    String? raw, {
    required String fallbackPresetId,
  }) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    if (trimmed == payloadPrefix || trimmed == 'nestin://$payloadPrefix') {
      return (eventId: '', presetId: fallbackPresetId);
    }
    final parsed = parsePayload(trimmed);
    if (parsed == null) return null;
    final resolvedPreset =
        parsed.presetId.isNotEmpty ? parsed.presetId : fallbackPresetId;
    return (eventId: parsed.eventId, presetId: resolvedPreset);
  }

  static int regularNotificationId(String eventId, int dayOffset) {
    return notificationBaseId + ((stableHash31(eventId) % 4000) * 10 + dayOffset);
  }

  static int snoozedNotificationId(String eventId, String dateKey) {
    return snoozedNotificationBaseId +
        (stableHash31('dep_snooze|$dateKey|$eventId') % 90000);
  }

  static ({String title, String body}) buildHeadsUpContent({
    required DepartureEvent event,
    required DeparturePreset preset,
    List<WeatherSuggestedItem> weatherSuggestions = const [],
  }) {
    final l10n = AppLocalizations.current;
    final leadText = event.clampedLeadMinutes == 0
        ? l10n.tr('time_to_leave')
        : l10n.tr('in_m', {'event_clampedLeadMinutes': event.clampedLeadMinutes, 'event_formattedDepartureTime': event.formattedDepartureTime});
    final title = '🧭 Scout BeforeYouGo: ${event.title} $leadText';
    final baseBody = l10n.tr('checklist', {'preset_name': preset.name, 'preset_4': preset.buildReminderHighlight(maxItems: 4)});
    if (weatherSuggestions.isEmpty) {
      return (title: title, body: baseBody);
    }
    final gearNames = weatherSuggestions
        .map((s) => s.localizedLabel(l10n.language.code))
        .join(', ');
    return (
      title: title,
      body: l10n.tr('weather_tip_pack', {'baseBody': baseBody, 'gearNames': gearNames}),
    );
  }

  static ({String title, String body}) buildSnoozedContent({
    required String titleLabel,
    required DeparturePreset preset,
    Duration duration = defaultSnoozeDuration,
  }) {
    final l10n = AppLocalizations.current;
    final title = l10n.tr('scout_snoozed_m', {'duration_inMinutes': duration.inMinutes, 'titleLabel': titleLabel});
    final body = l10n.tr('checklist_2', {'preset_name': preset.name, 'preset_checkedCount': preset.checkedCount, 'preset_totalCount': preset.totalCount, 'preset_4': preset.buildReminderHighlight(maxItems: 4)});
    return (title: title, body: body);
  }

  /// Inserts or replaces [entry] by [slotKey] while discarding stale snoozes
  /// from prior calendar days that are no longer active.
  static List<DepartureSnooze> mergeAndPrune(
    List<DepartureSnooze> current,
    DepartureSnooze entry,
    DateTime now,
  ) {
    final todayKey = DepartureEvent.formatDateKey(now);
    return current
        .where(
          (s) =>
              s.slotKey != entry.slotKey &&
              (s.dateKey == todayKey || s.isActiveAt(now)),
        )
        .toList()
      ..add(entry);
  }

  /// Removes active today snoozes for [eventIds] while dropping expired days.
  static List<DepartureSnooze> pruneWithout(
    List<DepartureSnooze> current, {
    required Set<String> eventIds,
    required DateTime now,
  }) {
    final todayKey = DepartureEvent.formatDateKey(now);
    return current
        .where(
          (s) =>
              !(s.dateKey == todayKey && eventIds.contains(s.eventId)) &&
              (s.dateKey == todayKey || s.isActiveAt(now)),
        )
        .toList();
  }

  /// Checks off all items in the resolved preset, stamps today's ready key on
  /// matching event(s), and clears any pending today snoozes for them.
  static DepartureMarkAllReadyResult? applyMarkAllReady({
    required List<DeparturePreset> presets,
    required List<DepartureEvent> events,
    required List<DepartureSnooze> snoozes,
    required String presetId,
    String? eventId,
    required DateTime now,
  }) {
    DepartureEvent? matchedEvent;
    var matchedEventIdx = -1;
    if (eventId != null &&
        eventId.isNotEmpty &&
        !eventId.startsWith('active_')) {
      matchedEventIdx = events.indexWhere((e) => e.id == eventId);
      if (matchedEventIdx != -1) {
        matchedEvent = events[matchedEventIdx];
      }
    }

    var targetPresetIdx = presets.indexWhere((p) => p.id == presetId);
    if (targetPresetIdx == -1 && matchedEvent != null) {
      targetPresetIdx =
          presets.indexWhere((p) => p.id == matchedEvent!.presetId);
    }
    if (targetPresetIdx == -1) return null;

    final targetPreset = presets[targetPresetIdx];
    final checkedItems = targetPreset.items
        .map((i) => i.copyWith(isChecked: true))
        .toList();
    final updatedPreset = targetPreset.copyWith(
      items: checkedItems,
      updatedAt: now,
    );

    final updatedPresets = List<DeparturePreset>.from(presets);
    updatedPresets[targetPresetIdx] = updatedPreset;

    final todayKey = DepartureEvent.formatDateKey(now);
    final updatedEvents = List<DepartureEvent>.from(events);
    final clearedEventIds = <String>{
      syntheticEventIdForPreset(updatedPreset.id),
    };

    if (matchedEventIdx != -1) {
      final completed = updatedEvents[matchedEventIdx].copyWith(
        lastCompletedDateKey: todayKey,
        updatedAt: now,
      );
      updatedEvents[matchedEventIdx] = completed;
      clearedEventIds.add(completed.id);
      matchedEvent = completed;
    } else if (eventId == null || eventId.isEmpty) {
      for (var i = 0; i < updatedEvents.length; i++) {
        final ev = updatedEvents[i];
        if (ev.presetId == updatedPreset.id && ev.matchesDate(now)) {
          updatedEvents[i] = ev.copyWith(
            lastCompletedDateKey: todayKey,
            updatedAt: now,
          );
          clearedEventIds.add(ev.id);
        }
      }
    }

    // Clear any active snooze on events sharing this preset since all items are ready.
    for (final ev in updatedEvents) {
      if (ev.presetId == updatedPreset.id) {
        clearedEventIds.add(ev.id);
      }
    }

    final updatedSnoozes = pruneWithout(
      snoozes,
      eventIds: clearedEventIds,
      now: now,
    );

    return DepartureMarkAllReadyResult(
      preset: updatedPreset,
      event: matchedEvent,
      presets: updatedPresets,
      events: updatedEvents,
      snoozes: updatedSnoozes,
      clearedEventIds: clearedEventIds,
    );
  }

  /// Resolves the canonical event ID, preset, and notification title for a
  /// snooze request, returning `null` when a named event no longer exists.
  static ({String eventId, DeparturePreset preset, String titleLabel})?
      resolveSnoozeTarget({
    required List<DeparturePreset> presets,
    required List<DepartureEvent> events,
    required String eventId,
    String? presetId,
  }) {
    if (presets.isEmpty) return null;

    DepartureEvent? event;
    if (eventId.isNotEmpty && !eventId.startsWith('active_')) {
      for (final e in events) {
        if (e.id == eventId) {
          event = e;
          break;
        }
      }
      if (event == null) return null;
    }

    DeparturePreset? preset;
    if (presetId != null && presetId.isNotEmpty) {
      for (final p in presets) {
        if (p.id == presetId) {
          preset = p;
          break;
        }
      }
    }
    if (preset == null && event != null) {
      for (final p in presets) {
        if (p.id == event.presetId) {
          preset = p;
          break;
        }
      }
    }
    preset ??= presets.first;

    final targetEventId =
        eventId.isNotEmpty ? eventId : syntheticEventIdForPreset(preset.id);
    final titleLabel = event?.title ?? '${preset.name} Departure';
    return (eventId: targetEventId, preset: preset, titleLabel: titleLabel);
  }

  DepartureSnooze copyWith({
    String? eventId,
    String? presetId,
    String? dateKey,
    DateTime? snoozedUntil,
    int? snoozeCount,
  }) {
    return DepartureSnooze(
      eventId: eventId ?? this.eventId,
      presetId: presetId ?? this.presetId,
      dateKey: dateKey ?? this.dateKey,
      snoozedUntil: snoozedUntil ?? this.snoozedUntil,
      snoozeCount: snoozeCount ?? this.snoozeCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'eventId': eventId,
        'presetId': presetId,
        'dateKey': dateKey,
        'snoozedUntil': snoozedUntil.toIso8601String(),
        'snoozeCount': snoozeCount,
      };

  factory DepartureSnooze.fromJson(Map<String, dynamic> json) {
    return DepartureSnooze(
      eventId: json['eventId'] as String? ?? '',
      presetId: json['presetId'] as String? ?? DeparturePreset.everydayPresetId,
      dateKey:
          json['dateKey'] as String? ?? DepartureEvent.formatDateKey(DateTime.now()),
      snoozedUntil: json['snoozedUntil'] != null
          ? DateTime.parse(json['snoozedUntil'] as String)
          : DateTime.now(),
      snoozeCount: (json['snoozeCount'] as num?)?.toInt() ?? 1,
    );
  }
}

/// Weather trigger category explaining why Scout suggests a seasonal checklist item.
enum WeatherSuggestionReason {
  rain,
  heavyRain,
  cool,
  cold,
}

/// Seasonal item prompt recommended by Scout when [LocalWeatherService] detects
/// rain or cool temperatures missing from an active [DeparturePreset].
class WeatherSuggestedItem {
  static const String umbrellaKey = 'umbrella';
  static const String raincoatKey = 'raincoat';
  static const String lightJacketKey = 'light_jacket';
  static const String warmLayerKey = 'warm_layer';

  final String key;
  final String label;
  final String labelId;
  final WeatherSuggestionReason reason;
  final String triggerDetail;
  final String triggerDetailId;
  final bool suggestEssential;
  final IconData icon;
  final List<String> keywords;

  const WeatherSuggestedItem({
    required this.key,
    required this.label,
    required this.labelId,
    required this.reason,
    required this.triggerDetail,
    required this.triggerDetailId,
    required this.suggestEssential,
    required this.icon,
    required this.keywords,
  });

  String localizedLabel(String languageCode) =>
      languageCode.toLowerCase().startsWith('id') ? labelId : label;

  String localizedTriggerDetail(String languageCode) =>
      languageCode.toLowerCase().startsWith('id')
          ? triggerDetailId
          : triggerDetail;

  /// Returns true if an existing checklist item label already covers this gear.
  bool matchesChecklistLabel(String itemLabel) {
    final normalized = itemLabel.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    if (normalized == label.toLowerCase() ||
        normalized == labelId.toLowerCase()) {
      return true;
    }
    for (final keyword in keywords) {
      final pattern = RegExp(
        '(?<![a-z0-9])${RegExp.escape(keyword)}(?![a-z0-9])',
        caseSensitive: false,
      );
      if (pattern.hasMatch(normalized)) return true;
    }
    return false;
  }

  bool isCoveredByPreset(DeparturePreset preset) =>
      preset.items.any((item) => matchesChecklistLabel(item.label));

  /// Computes weather-appropriate gear prompts missing from [preset] and not dismissed.
  static List<WeatherSuggestedItem> evaluateForPreset({
    required WeatherInfo weather,
    required DeparturePreset preset,
    Set<String> dismissedKeys = const <String>{},
  }) {
    final candidates = <WeatherSuggestedItem>[];

    if (weather.isRainy) {
      candidates.add(
        WeatherSuggestedItem(
          key: umbrellaKey,
          label: 'Umbrella',
          labelId: 'Payung',
          reason: weather.isHeavyRain
              ? WeatherSuggestionReason.heavyRain
              : WeatherSuggestionReason.rain,
          triggerDetail: '${weather.rainChancePercent}% rain',
          triggerDetailId: '${weather.rainChancePercent}% hujan',
          suggestEssential: true,
          icon: Icons.umbrella_rounded,
          keywords: const ['umbrella', 'payung', 'parasol'],
        ),
      );
      if (weather.isHeavyRain) {
        candidates.add(
          WeatherSuggestedItem(
            key: raincoatKey,
            label: 'Raincoat / Waterproof Cover',
            labelId: 'Jas Hujan / Pelindung Tas',
            reason: WeatherSuggestionReason.heavyRain,
            triggerDetail: 'Heavy ${weather.rainChancePercent}% rain',
            triggerDetailId: 'Hujan deras ${weather.rainChancePercent}%',
            suggestEssential: false,
            icon: Icons.water_drop_rounded,
            keywords: const [
              'raincoat',
              'rain coat',
              'poncho',
              'jas hujan',
              'waterproof',
              'rain jacket',
            ],
          ),
        );
      }
    }

    if (weather.isCool) {
      candidates.add(
        WeatherSuggestedItem(
          key: lightJacketKey,
          label: 'Light Jacket',
          labelId: 'Jaket Tipis',
          reason: weather.isCold
              ? WeatherSuggestionReason.cold
              : WeatherSuggestionReason.cool,
          triggerDetail:
              '${weather.temperatureCelsius.round()}°C (low ${weather.lowTemp.round()}°C)',
          triggerDetailId:
              '${weather.temperatureCelsius.round()}°C (min ${weather.lowTemp.round()}°C)',
          suggestEssential: weather.isCold,
          icon: Icons.checkroom_rounded,
          keywords: const [
            'jacket',
            'jaket',
            'hoodie',
            'sweater',
            'cardigan',
            'windbreaker',
            'blazer',
            'coat',
            'outer',
          ],
        ),
      );
      if (weather.isCold) {
        candidates.add(
          WeatherSuggestedItem(
            key: warmLayerKey,
            label: 'Warm Layer / Scarf',
            labelId: 'Jaket Hangat / Syal',
            reason: WeatherSuggestionReason.cold,
            triggerDetail: 'Chilly ${weather.temperatureCelsius.round()}°C',
            triggerDetailId: 'Dingin ${weather.temperatureCelsius.round()}°C',
            suggestEssential: true,
            icon: Icons.ac_unit_rounded,
            keywords: const [
              'scarf',
              'syal',
              'gloves',
              'sarung tangan',
              'beanie',
              'thermal',
              'jaket tebal',
              'warm layer',
            ],
          ),
        );
      }
    }

    return candidates
        .where(
          (candidate) =>
              !dismissedKeys.contains(candidate.key) &&
              !candidate.isCoveredByPreset(preset),
        )
        .toList();
  }
}
