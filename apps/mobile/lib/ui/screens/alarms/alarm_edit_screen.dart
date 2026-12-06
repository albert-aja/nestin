import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/alarm.dart';
import '../../../data/models/alarm_category.dart';
import '../../../data/models/alarm_schedule.dart';
import '../../../data/models/challenge_profile.dart';
import '../../../providers/alarm_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/sound_provider.dart';
import '../../widgets/alarm_next_ring_snackbar.dart';
import '../../widgets/sanctuary_roo_controls.dart';
import 'sound_picker_sheet.dart';

/// Zero-Scroll Cardless Open-Canvas Alarm Editor (`#FFFFFF` Light / `#101012` Dark).
///
/// Features:
/// 1. Top Bar: Back arrow, `Edit Alarm`, subtle coral text `Save` top-right.
/// 2. Bare Inline Rolling Scroll-Wheel Time Picker (`ListWheelScrollView.useDelegate`)
///    framed strictly by two `0.5dp` horizontal hairlines + quiet coral `Rings in ...` caption.
/// 3. Compact Two-Line Recurrence Zone: plain weekday letters `M T W T F S S` with
///    `4dp` coral dots + `Once` · `Weekdays` · `Weekends` · `Every day` text presets.
/// 4. 4 Petite Soft-Tinted Icon Toggles (`35dp` visual circles inside `48×48dp` targets):
///    `Vibrate`, `Fade in`, `Gate` (`Math`/`Memory`/`Typing`), `Seren`.
/// 5. Strictly 3 Flat Hairline Rows: `Label`, `Sound`, `Snooze`.
class AlarmEditScreen extends StatefulWidget {
  final Alarm? initialAlarm;

  const AlarmEditScreen({super.key, this.initialAlarm});

  @override
  State<AlarmEditScreen> createState() => _AlarmEditScreenState();
}

class _AlarmEditScreenState extends State<AlarmEditScreen> {
  static const int _kLoopBase = 2400;

  late int _hour;
  late int _minute;
  late FixedExtentScrollController _hourWheelCtrl;
  late FixedExtentScrollController _minuteWheelCtrl;
  late FixedExtentScrollController _ampmWheelCtrl;
  bool? _lastUse24Hour;

  late String _title;
  late String _description;
  late AlarmCategory _category;
  late ScheduleType _scheduleType;
  late Set<int> _selectedDays;

  late String _sound;
  late String? _soundFilePath;
  late double _volume;
  late bool _gradualVolume;
  late int _gradualDuration;
  late bool _vibration;

  late int _snoozeMinutes;
  late int _maxSnoozeCount;
  late bool _shrinkingSnoozeEnabled;

  late bool _challengeInherited;
  late bool _challengeEnabled;
  late ChallengeType _challengeType;
  late ChallengeDifficulty _challengeDifficulty;
  late int _questionsCount;
  late bool _allowSnoozeDuringChallenge;
  late SerenAwakeningHandoffMode _serenAwakeningHandoff;

  @override
  void initState() {
    super.initState();
    final a = widget.initialAlarm;

    _hour = a?.hour ?? 7;
    _minute = a?.minute ?? 0;
    _title = a?.title ?? AppLocalizations.current.tr('roo_p5_alarm_default_title');
    _description = a?.description ?? '';
    _category =
        a?.category ?? AlarmCategory.fromType(AlarmCategoryType.wakeUp);
    _scheduleType = a?.schedule.type ?? ScheduleType.weekdays;
    _selectedDays = _initialDaysFor(a?.schedule);

    _sound = a?.sound ?? 'rooster_dawn';
    _soundFilePath = a?.soundFilePath;
    _volume = a?.volume ?? 0.85;
    _gradualVolume = a?.gradualVolume ?? true;
    _gradualDuration = a?.gradualDurationSeconds ?? 60;
    _vibration = a?.vibration ?? true;

    _snoozeMinutes = a?.snoozeMinutes ?? 9;
    _maxSnoozeCount = a?.maxSnoozeCount ?? 3;
    _shrinkingSnoozeEnabled = a?.shrinkingSnoozeEnabled ?? false;

    _challengeInherited = a?.challengeInherited ?? false;
    final override = a?.challengeOverride;
    _challengeEnabled = override?.isEnabled ?? false;
    _challengeType = override?.type ?? ChallengeType.math;
    _challengeDifficulty = override?.difficulty ?? ChallengeDifficulty.easy;
    _questionsCount = override?.questionsCount ?? 3;
    _allowSnoozeDuringChallenge = override?.allowSnoozeDuringChallenge ?? true;
    _serenAwakeningHandoff =
        a?.serenAwakeningHandoff ?? SerenAwakeningHandoffMode.none;

    _hourWheelCtrl = FixedExtentScrollController(initialItem: _kLoopBase + _hour);
    _minuteWheelCtrl =
        FixedExtentScrollController(initialItem: _kLoopBase + _minute);
    _ampmWheelCtrl =
        FixedExtentScrollController(initialItem: _hour >= 12 ? 1 : 0);
  }

  static Set<int> _initialDaysFor(AlarmSchedule? schedule) {
    if (schedule == null) return {1, 2, 3, 4, 5};
    switch (schedule.type) {
      case ScheduleType.oneTime:
        return <int>{};
      case ScheduleType.daily:
        return {1, 2, 3, 4, 5, 6, 7};
      case ScheduleType.weekdays:
        return {1, 2, 3, 4, 5};
      case ScheduleType.weekends:
        return {6, 7};
      case ScheduleType.customDays:
        return Set<int>.from(schedule.selectedDays);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final use24 = Provider.of<SettingsProvider>(context).use24Hour;
    if (_lastUse24Hour != use24) {
      _lastUse24Hour = use24;
      final displayHourIdx = use24
          ? (_kLoopBase + _hour)
          : (_kLoopBase + ((_hour % 12 == 0 ? 12 : _hour % 12) - 1));
      _hourWheelCtrl.dispose();
      _hourWheelCtrl = FixedExtentScrollController(initialItem: displayHourIdx);
      _ampmWheelCtrl.dispose();
      _ampmWheelCtrl =
          FixedExtentScrollController(initialItem: _hour >= 12 ? 1 : 0);
    }
  }

  @override
  void dispose() {
    _hourWheelCtrl.dispose();
    _minuteWheelCtrl.dispose();
    _ampmWheelCtrl.dispose();
    super.dispose();
  }

  AlarmSchedule _buildCurrentSchedule() {
    if (_scheduleType == ScheduleType.oneTime || _selectedDays.isEmpty) {
      return AlarmSchedule.oneTime();
    }
    if (_selectedDays.length == 7) {
      return AlarmSchedule.daily();
    }
    if (_selectedDays.length == 5 &&
        _selectedDays.containsAll(const {1, 2, 3, 4, 5})) {
      return AlarmSchedule.weekdays();
    }
    if (_selectedDays.length == 2 &&
        _selectedDays.containsAll(const {6, 7})) {
      return AlarmSchedule.weekends();
    }
    return AlarmSchedule.customDays(_selectedDays);
  }

  void _syncScheduleTypeFromDays() {
    if (_selectedDays.isEmpty) {
      _scheduleType = ScheduleType.oneTime;
    } else if (_selectedDays.length == 7) {
      _scheduleType = ScheduleType.daily;
    } else if (_selectedDays.length == 5 &&
        _selectedDays.containsAll(const {1, 2, 3, 4, 5})) {
      _scheduleType = ScheduleType.weekdays;
    } else if (_selectedDays.length == 2 &&
        _selectedDays.containsAll(const {6, 7})) {
      _scheduleType = ScheduleType.weekends;
    } else {
      _scheduleType = ScheduleType.customDays;
    }
  }

  void _applyPreset(ScheduleType preset) {
    HapticFeedback.selectionClick();
    setState(() {
      _scheduleType = preset;
      switch (preset) {
        case ScheduleType.oneTime:
          _selectedDays = <int>{};
          break;
        case ScheduleType.weekdays:
          _selectedDays = {1, 2, 3, 4, 5};
          break;
        case ScheduleType.weekends:
          _selectedDays = {6, 7};
          break;
        case ScheduleType.daily:
          _selectedDays = {1, 2, 3, 4, 5, 6, 7};
          break;
        case ScheduleType.customDays:
          break;
      }
    });
  }

  void _toggleDay(int day) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedDays.contains(day)) {
        _selectedDays.remove(day);
      } else {
        _selectedDays.add(day);
      }
      _syncScheduleTypeFromDays();
    });
  }

  WakeUpChallengeProfile _resolvedChallenge(WakeUpChallengeProfile global) {
    if (_challengeInherited) {
      if (_category.type != AlarmCategoryType.wakeUp) {
        return const WakeUpChallengeProfile(id: 'none', isEnabled: false);
      }
      return global;
    }
    return WakeUpChallengeProfile(
      id: widget.initialAlarm?.challengeOverride?.id ?? 'override',
      isEnabled: _challengeEnabled,
      type: _challengeType,
      difficulty: _challengeDifficulty,
      questionsCount: _questionsCount,
      allowSnoozeDuringChallenge: _allowSnoozeDuringChallenge,
    );
  }

  Alarm _buildAlarmModel(AppLocalizations l10n) {
    final schedule = _buildCurrentSchedule();

    WakeUpChallengeProfile? challengeOverride;
    if (!_challengeInherited) {
      challengeOverride = WakeUpChallengeProfile(
        id: widget.initialAlarm?.challengeOverride?.id ?? const Uuid().v4(),
        isEnabled: _challengeEnabled,
        type: _challengeType,
        difficulty: _challengeDifficulty,
        questionsCount: _questionsCount,
        allowSnoozeDuringChallenge: _allowSnoozeDuringChallenge,
      );
    }

    final now = DateTime.now();
    return Alarm(
      id: widget.initialAlarm?.id ?? const Uuid().v4(),
      title: _title.trim().isEmpty
          ? l10n.tr('roo_p5_alarm_fallback_title')
          : _title.trim(),
      description: _description.trim(),
      hour: _hour,
      minute: _minute,
      isEnabled: widget.initialAlarm?.isEnabled ?? true,
      category: _category,
      schedule: schedule,
      sound: _sound,
      soundFilePath: _soundFilePath,
      volume: _volume,
      gradualVolume: _gradualVolume,
      gradualDurationSeconds: _gradualDuration,
      vibration: _vibration,
      snoozeMinutes: _snoozeMinutes,
      maxSnoozeCount: _maxSnoozeCount,
      shrinkingSnoozeEnabled: _shrinkingSnoozeEnabled,
      challengeInherited: _challengeInherited,
      challengeOverride: challengeOverride,
      serenAwakeningHandoff: _serenAwakeningHandoff,
      createdAt: widget.initialAlarm?.createdAt ?? now,
      updatedAt: now,
    );
  }

  void _saveAlarm() {
    final l10n = context.l10n;
    final alarmProvider = Provider.of<AlarmProvider>(context, listen: false);
    final isNew = widget.initialAlarm == null;
    final alarm = _buildAlarmModel(l10n);

    if (isNew) {
      alarmProvider.addAlarm(alarm);
    } else {
      alarmProvider.updateAlarm(alarm);
    }

    if (alarm.isEnabled) {
      showAlarmNextRingSnackBar(context, alarm);
    } else {
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    }

    Navigator.of(context).pop();
  }

  Future<void> _openLabelSheet(AppLocalizations l10n) async {
    final titleCtrl = TextEditingController(text: _title);
    final notesCtrl = TextEditingController(text: _description);
    var tempCategory = _category;
    final coral = AppColors.rooAdaptive(context);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheetSurface(context),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 20),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.scrimHandle(ctx),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.tr('roo_row_label'),
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(ctx),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _title = titleCtrl.text.trim();
                              _description = notesCtrl.text.trim();
                              _category = tempCategory;
                            });
                            Navigator.pop(ctx);
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: coral,
                            minimumSize: const Size(48, 44),
                          ),
                          child: Text(
                            l10n.tr('done'),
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
                      controller: titleCtrl,
                      autofocus: true,
                      style: const TextStyle(fontSize: 14),
                      decoration: InputDecoration(
                        labelText: l10n.tr('roo_p5_alarm_title_field'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesCtrl,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: InputDecoration(
                        labelText: l10n.tr('roo_p5_alarm_notes_field'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.tr('roo_p5_category_label'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary(ctx),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: AlarmCategory.predefined.map((cat) {
                        final selected = tempCategory.type == cat.type;
                        return ChoiceChip(
                          selected: selected,
                          showCheckmark: false,
                          label: Text(
                            l10n.categoryName(cat.type),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight:
                                  selected ? FontWeight.w600 : FontWeight.w400,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary(ctx),
                            ),
                          ),
                          selectedColor: coral,
                          backgroundColor: AppColors.inactiveIconFill(ctx),
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                          onSelected: (_) =>
                              setSheetState(() => tempCategory = cat),
                        );
                      }).toList(),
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

  Future<void> _openChallengeSheet(
    AppLocalizations l10n,
    WakeUpChallengeProfile globalProfile,
  ) async {
    final coral = AppColors.rooAdaptive(context);
    var enabled = _resolvedChallenge(globalProfile).isEnabled;
    var type = _resolvedChallenge(globalProfile).type;
    var diff = _resolvedChallenge(globalProfile).difficulty;
    var count = _resolvedChallenge(globalProfile).questionsCount;
    var allowSnooze =
        _resolvedChallenge(globalProfile).allowSnoozeDuringChallenge;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheetSurface(context),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.scrimHandle(ctx),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.tr('roo_p5_wake_challenge_title'),
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(ctx),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _challengeInherited = false;
                              _challengeEnabled = enabled;
                              _challengeType = type;
                              _challengeDifficulty = diff;
                              _questionsCount = count;
                              _allowSnoozeDuringChallenge = allowSnooze;
                            });
                            Navigator.pop(ctx);
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: coral,
                            minimumSize: const Size(48, 44),
                          ),
                          child: Text(
                            l10n.tr('done'),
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
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          selected: !enabled,
                          showCheckmark: false,
                          label: Text(l10n.tr('off')),
                          selectedColor: coral,
                          backgroundColor: AppColors.inactiveIconFill(ctx),
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                          onSelected: (_) =>
                              setSheetState(() => enabled = false),
                        ),
                        for (final ct in ChallengeType.values)
                          ChoiceChip(
                            selected: enabled && type == ct,
                            showCheckmark: false,
                            label: Text(
                              switch (ct) {
                                ChallengeType.math => l10n.tr('roo_gate_math'),
                                ChallengeType.memory =>
                                  l10n.tr('roo_gate_memory'),
                                ChallengeType.typing =>
                                  l10n.tr('roo_gate_typing'),
                              },
                            ),
                            selectedColor: coral,
                            backgroundColor: AppColors.inactiveIconFill(ctx),
                            side: BorderSide.none,
                            shape: const StadiumBorder(),
                            onSelected: (_) => setSheetState(() {
                              enabled = true;
                              type = ct;
                            }),
                          ),
                      ],
                    ),
                    if (enabled) ...[
                      const SizedBox(height: 16),
                      Text(
                        l10n.tr('difficulty'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary(ctx),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: ChallengeDifficulty.values.map((d) {
                          final sel = diff == d;
                          return ChoiceChip(
                            selected: sel,
                            showCheckmark: false,
                            label: Text(d.name.toUpperCase()),
                            selectedColor: coral,
                            backgroundColor: AppColors.inactiveIconFill(ctx),
                            side: BorderSide.none,
                            shape: const StadiumBorder(),
                            onSelected: (_) => setSheetState(() => diff = d),
                          );
                        }).toList(),
                      ),
                      if (type == ChallengeType.math) ...[
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              l10n.tr('questions'),
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textPrimary(ctx),
                              ),
                            ),
                            Text(
                              '$count',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: coral,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: count.toDouble(),
                          min: 1,
                          max: 5,
                          divisions: 4,
                          activeColor: coral,
                          onChanged: (v) =>
                              setSheetState(() => count = v.round()),
                        ),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.tr('roo_allow_snooze_in_challenge'),
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textPrimary(ctx),
                              ),
                            ),
                          ),
                          OpenCanvasRooSwitch(
                            value: allowSnooze,
                            onChanged: (v) =>
                                setSheetState(() => allowSnooze = v),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openSerenSheet(AppLocalizations l10n) async {
    final serenAccent = AppColors.serenAdaptive(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.sheetSurface(context),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.scrimHandle(ctx),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Text(
                  l10n.tr('alarm_handoff_active_banner'),
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(ctx),
                  ),
                ),
                const SizedBox(height: 10),
                for (final mode in SerenAwakeningHandoffMode.values) ...[
                  InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _serenAwakeningHandoff = mode);
                      Navigator.pop(ctx);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Icon(
                            switch (mode) {
                              SerenAwakeningHandoffMode.none =>
                                Icons.notifications_off_outlined,
                              SerenAwakeningHandoffMode
                                    .peacefulMorningSoundscape =>
                                Icons.music_note_rounded,
                              SerenAwakeningHandoffMode.gentleMorningBreath =>
                                Icons.air_rounded,
                            },
                            size: 19,
                            color: _serenAwakeningHandoff == mode
                                ? serenAccent
                                : AppColors.textMuted(ctx),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.tr(mode.labelKey),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: _serenAwakeningHandoff == mode
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: _serenAwakeningHandoff == mode
                                        ? serenAccent
                                        : AppColors.textPrimary(ctx),
                                  ),
                                ),
                                if (mode.descriptionKey != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.tr(mode.descriptionKey!),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary(ctx),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (_serenAwakeningHandoff == mode)
                            Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: serenAccent,
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (mode != SerenAwakeningHandoffMode.values.last)
                    const OpenCanvasHairline(indent: 31),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openSnoozeSheet(AppLocalizations l10n) async {
    final coral = AppColors.rooAdaptive(context);
    var snoozeM = _snoozeMinutes;
    var maxCount = _maxSnoozeCount;
    var shrinking = _shrinkingSnoozeEnabled;
    var rampSec = _gradualDuration;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheetSurface(context),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final previewSeq = Alarm.shrinkingPreviewSequence(
              baseMinutes: snoozeM,
              maxCount: maxCount,
            ).map((m) => '${m}m').join(' → ');

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.scrimHandle(ctx),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.tr('roo_row_snooze'),
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(ctx),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _snoozeMinutes = snoozeM;
                              _maxSnoozeCount = maxCount;
                              _shrinkingSnoozeEnabled = shrinking;
                              _gradualDuration = rampSec;
                            });
                            Navigator.pop(ctx);
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: coral,
                            minimumSize: const Size(48, 44),
                          ),
                          child: Text(
                            l10n.tr('done'),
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.tr('roo_snooze_length'),
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textPrimary(ctx),
                          ),
                        ),
                        Text(
                          '${snoozeM}m',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: coral,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: snoozeM.toDouble(),
                      min: 3,
                      max: 20,
                      divisions: 17,
                      activeColor: coral,
                      onChanged: (v) =>
                          setSheetState(() => snoozeM = v.round()),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.tr('roo_max_snoozes'),
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textPrimary(ctx),
                          ),
                        ),
                        Text(
                          maxCount == 0
                              ? l10n.tr('unlimited')
                              : '${maxCount}x',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: coral,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: maxCount.toDouble(),
                      min: 0,
                      max: 5,
                      divisions: 5,
                      activeColor: coral,
                      onChanged: (v) =>
                          setSheetState(() => maxCount = v.round()),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.tr('roo_shrinking_snooze'),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textPrimary(ctx),
                                ),
                              ),
                              if (shrinking)
                                Text(
                                  previewSeq,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: coral,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        OpenCanvasRooSwitch(
                          value: shrinking,
                          onChanged: (v) => setSheetState(() => shrinking = v),
                        ),
                      ],
                    ),
                    if (_gradualVolume) ...[
                      const SizedBox(height: 8),
                      const OpenCanvasHairline(),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l10n.tr('roo_fade_in_duration'),
                            style: TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textPrimary(ctx),
                            ),
                          ),
                          Text(
                            '${rampSec}s',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: coral,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: rampSec.clamp(15, 120).toDouble(),
                        min: 15,
                        max: 120,
                        divisions: 7,
                        activeColor: coral,
                        onChanged: (v) =>
                            setSheetState(() => rampSec = v.round()),
                      ),
                    ],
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
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final soundProvider = Provider.of<SoundProvider>(context);
    final use24 = settingsProvider.use24Hour;
    final globalChallenge = settingsProvider.globalChallengeProfile;
    final canvasBg = AppColors.openCanvas(context);
    final coral = AppColors.rooAdaptive(context);
    final serenAccent = AppColors.serenAdaptive(context);

    final previewAlarm = _buildAlarmModel(l10n);
    final ringsInText = previewAlarm.formatRingsIn(
      DateTime.now(),
      isIndonesian: l10n.isIndonesian,
    );

    final activeChallenge = _resolvedChallenge(globalChallenge);
    final gateLabel = activeChallenge.isEnabled
        ? switch (activeChallenge.type) {
            ChallengeType.math => l10n.tr('roo_gate_math'),
            ChallengeType.memory => l10n.tr('roo_gate_memory'),
            ChallengeType.typing => l10n.tr('roo_gate_typing'),
          }
        : l10n.tr('roo_toggle_gate');
    final serenActive =
        _serenAwakeningHandoff != SerenAwakeningHandoffMode.none;

    final rawSoundName = soundProvider
        .getSoundDisplayName(_sound)
        .replaceAll(' (Default)', '')
        .trim();
    final soundSummary = '$rawSoundName · ${(_volume * 100).round()}%';
    final snoozeSummary = _shrinkingSnoozeEnabled
        ? '${_snoozeMinutes}m · ${l10n.tr('roo_snooze_shrinking_short')}'
        : (_maxSnoozeCount == 0
            ? '${_snoozeMinutes}m'
            : '${_snoozeMinutes}m · ${_maxSnoozeCount}x');

    return Scaffold(
      key: const Key('alarm_edit_screen'),
      backgroundColor: canvasBg,
      appBar: AppBar(
        backgroundColor: canvasBg,
        title: Text(
          widget.initialAlarm == null
              ? l10n.tr('new_alarm')
              : l10n.tr('roo_p5_edit_alarm'),
        ),
        actions: [
          TextButton(
            key: const Key('alarm_edit_save_btn'),
            onPressed: _saveAlarm,
            style: TextButton.styleFrom(
              foregroundColor: coral,
              minimumSize: const Size(56, 48),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: Text(
              l10n.tr('save'),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: coral,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // -------------------------------------------------------
                    // 2. Bare Inline Rolling Scroll-Wheel Time Picker
                    // -------------------------------------------------------
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
                      child: Column(
                        children: [
                          _buildBareRollingTimePicker(context, use24: use24),
                          const SizedBox(height: 8),
                          Text(
                            ringsInText,
                            key: const Key('alarm_edit_rings_in_caption'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: coral,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // -------------------------------------------------------
                    // 3. Compact Two-Line Recurrence Zone (Bare Canvas)
                    // -------------------------------------------------------
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                      child: _buildTwoLineRecurrenceZone(context, l10n, coral),
                    ),

                    // -------------------------------------------------------
                    // 4. 4 Petite Soft-Tinted Icon Toggles Row
                    // -------------------------------------------------------
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _PetiteIconToggle(
                            toggleKey: const Key('alarm_toggle_vibrate'),
                            icon: Icons.vibration_rounded,
                            label: l10n.tr('roo_toggle_vibrate'),
                            isActive: _vibration,
                            activeColor: coral,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _vibration = !_vibration);
                            },
                          ),
                          _PetiteIconToggle(
                            toggleKey: const Key('alarm_toggle_fade_in'),
                            icon: Icons.trending_up_rounded,
                            label: l10n.tr('roo_toggle_fade_in'),
                            isActive: _gradualVolume,
                            activeColor: coral,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _gradualVolume = !_gradualVolume);
                            },
                          ),
                          _PetiteIconToggle(
                            toggleKey: const Key('alarm_toggle_gate'),
                            icon: Icons.psychology_outlined,
                            label: gateLabel,
                            isActive: activeChallenge.isEnabled,
                            activeColor: coral,
                            onTap: () =>
                                _openChallengeSheet(l10n, globalChallenge),
                          ),
                          _PetiteIconToggle(
                            toggleKey: const Key('alarm_toggle_seren'),
                            icon: Icons.spa_outlined,
                            label: 'Seren',
                            isActive: serenActive,
                            activeColor: serenAccent,
                            onTap: () => _openSerenSheet(l10n),
                          ),
                        ],
                      ),
                    ),

                    // -------------------------------------------------------
                    // 5. Strictly 3 Flat Hairline Rows
                    // -------------------------------------------------------
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const OpenCanvasHairline(indent: 24, endIndent: 24),
                          _FlatHairlineRow(
                            rowKey: const Key('alarm_row_label'),
                            title: l10n.tr('roo_row_label'),
                            value: _title.trim().isEmpty
                                ? l10n.tr('roo_p5_alarm_fallback_title')
                                : _title.trim(),
                            onTap: () => _openLabelSheet(l10n),
                          ),
                          const OpenCanvasHairline(indent: 24, endIndent: 24),
                          _FlatHairlineRow(
                            rowKey: const Key('alarm_row_sound'),
                            title: l10n.tr('roo_row_sound'),
                            value: soundSummary,
                            onTap: () async {
                              final result = await SoundPickerSheet.show(
                                context,
                                currentSoundId: _sound,
                                currentSoundFilePath: _soundFilePath,
                                initialVolume: _volume,
                              );
                              if (result != null && mounted) {
                                setState(() {
                                  _sound = result.soundId;
                                  _soundFilePath = result.soundFilePath;
                                  _volume = result.volume;
                                });
                              }
                            },
                          ),
                          const OpenCanvasHairline(indent: 24, endIndent: 24),
                          _FlatHairlineRow(
                            rowKey: const Key('alarm_row_snooze'),
                            title: l10n.tr('roo_row_snooze'),
                            value: snoozeSummary,
                            onTap: () => _openSnoozeSheet(l10n),
                          ),
                          const OpenCanvasHairline(indent: 24, endIndent: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBareRollingTimePicker(
    BuildContext context, {
    required bool use24,
  }) {
    const double wheelHeight = 148;
    const double itemExtent = 46;
    final textPrimary = AppColors.textPrimary(context);
    final textMuted = AppColors.textMuted(context);

    return SizedBox(
      key: const Key('alarm_bare_time_wheel'),
      height: wheelHeight,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Strictly two 0.5dp horizontal hairline guides (no box around wheel)
          IgnorePointer(
            child: SizedBox(
              height: itemExtent,
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OpenCanvasHairline(indent: 28, endIndent: 28),
                  OpenCanvasHairline(indent: 28, endIndent: 28),
                ],
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Hour drum
              SizedBox(
                width: 72,
                child: ListWheelScrollView.useDelegate(
                  controller: _hourWheelCtrl,
                  itemExtent: itemExtent,
                  perspective: 0.003,
                  diameterRatio: 1.5,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (idx) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (use24) {
                        _hour = ((idx % 24) + 24) % 24;
                      } else {
                        final h12 = (((idx % 12) + 12) % 12) + 1; // 1..12
                        final isPm = _hour >= 12;
                        _hour = isPm
                            ? (h12 == 12 ? 12 : h12 + 12)
                            : (h12 == 12 ? 0 : h12);
                      }
                    });
                  },
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: _kLoopBase * 2,
                    builder: (ctx, idx) {
                      final int val = use24
                          ? (((idx % 24) + 24) % 24)
                          : ((((idx % 12) + 12) % 12) + 1);
                      final bool active = use24
                          ? val == _hour
                          : val == (_hour % 12 == 0 ? 12 : _hour % 12);
                      return Center(
                        child: Text(
                          val.toString().padLeft(2, '0'),
                          style: TextStyle(
                            fontSize: active ? 36 : 20,
                            fontWeight:
                                active ? FontWeight.w500 : FontWeight.w400,
                            color: active
                                ? textPrimary
                                : textMuted.withValues(alpha: 0.48),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  ':',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w400,
                    color: textPrimary,
                  ),
                ),
              ),
              // Minute drum
              SizedBox(
                width: 72,
                child: ListWheelScrollView.useDelegate(
                  controller: _minuteWheelCtrl,
                  itemExtent: itemExtent,
                  perspective: 0.003,
                  diameterRatio: 1.5,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (idx) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _minute = ((idx % 60) + 60) % 60;
                    });
                  },
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: _kLoopBase * 2,
                    builder: (ctx, idx) {
                      final val = ((idx % 60) + 60) % 60;
                      final active = val == _minute;
                      return Center(
                        child: Text(
                          val.toString().padLeft(2, '0'),
                          style: TextStyle(
                            fontSize: active ? 36 : 20,
                            fontWeight:
                                active ? FontWeight.w500 : FontWeight.w400,
                            color: active
                                ? textPrimary
                                : textMuted.withValues(alpha: 0.48),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (!use24) ...[
                const SizedBox(width: 10),
                SizedBox(
                  width: 52,
                  child: ListWheelScrollView.useDelegate(
                    controller: _ampmWheelCtrl,
                    itemExtent: itemExtent,
                    perspective: 0.003,
                    diameterRatio: 1.5,
                    physics: const FixedExtentScrollPhysics(),
                    onSelectedItemChanged: (idx) {
                      HapticFeedback.selectionClick();
                      setState(() {
                        final wantPm = idx == 1;
                        final h12 = _hour % 12;
                        _hour = wantPm ? h12 + 12 : h12;
                      });
                    },
                    childDelegate: ListWheelChildListDelegate(
                      children: [
                        for (final p in const ['AM', 'PM'])
                          Center(
                            child: Text(
                              p,
                              style: TextStyle(
                                fontSize:
                                    ((p == 'PM') == (_hour >= 12)) ? 20 : 15,
                                fontWeight: ((p == 'PM') == (_hour >= 12))
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: ((p == 'PM') == (_hour >= 12))
                                    ? textPrimary
                                    : textMuted.withValues(alpha: 0.48),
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
        ],
      ),
    );
  }

  Widget _buildTwoLineRecurrenceZone(
    BuildContext context,
    AppLocalizations l10n,
    Color coral,
  ) {
    final letters = l10n.isIndonesian
        ? const ['S', 'S', 'R', 'K', 'J', 'S', 'M']
        : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    final presets = <(ScheduleType, String)>[
      (ScheduleType.oneTime, l10n.tr('once')),
      (ScheduleType.weekdays, l10n.tr('roo_preset_weekdays')),
      (ScheduleType.weekends, l10n.tr('roo_preset_weekends')),
      (ScheduleType.daily, l10n.tr('roo_preset_every_day')),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Line 1: Plain weekday letters with tiny 4dp coral dot beneath active days
        Row(
          children: List.generate(7, (i) {
            final day = i + 1;
            final isActive = _selectedDays.contains(day);
            return Expanded(
              child: InkWell(
                key: Key('alarm_day_letter_$day'),
                borderRadius: BorderRadius.circular(24),
                onTap: () => _toggleDay(day),
                child: SizedBox(
                  height: 48,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        letters[i],
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight:
                              isActive ? FontWeight.w600 : FontWeight.w400,
                          color: isActive
                              ? AppColors.textPrimary(context)
                              : AppColors.textMuted(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isActive ? coral : Colors.transparent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
        // Line 2: Quiet 11.5sp borderless text presets
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            for (var i = 0; i < presets.length; i++) ...[
              InkWell(
                key: Key('alarm_preset_${presets[i].$1.name}'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => _applyPreset(presets[i].$1),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 36),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 8,
                    ),
                    child: Text(
                      presets[i].$2,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: _scheduleType == presets[i].$1
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: _scheduleType == presets[i].$1
                            ? coral
                            : AppColors.textMuted(context),
                      ),
                    ),
                  ),
                ),
              ),
              if (i < presets.length - 1)
                Text(
                  '·',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted(context),
                  ),
                ),
            ],
          ],
        ),
      ],
    );
  }
}

class _PetiteIconToggle extends StatelessWidget {
  final Key? toggleKey;
  final IconData icon;
  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;

  const _PetiteIconToggle({
    this.toggleKey,
    required this.icon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fillColor = isActive
        ? activeColor.withValues(alpha: 0.13)
        : AppColors.inactiveIconFill(context);
    final glyphColor = isActive ? activeColor : AppColors.textMuted(context);

    return Semantics(
      button: true,
      toggled: isActive,
      label: label,
      child: InkWell(
        key: toggleKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 64, minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 35,
                  height: 35,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: fillColor,
                  ),
                  child: Icon(icon, size: 18, color: glyphColor),
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isActive ? FontWeight.w500 : FontWeight.w400,
                    color: isActive
                        ? AppColors.textPrimary(context)
                        : AppColors.textMuted(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FlatHairlineRow extends StatelessWidget {
  final Key? rowKey;
  final String title;
  final String value;
  final VoidCallback onTap;

  const _FlatHairlineRow({
    this.rowKey,
    required this.title,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: rowKey,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 49),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary(context),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.textMuted(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
