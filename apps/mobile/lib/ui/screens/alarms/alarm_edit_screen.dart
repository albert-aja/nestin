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
import '../../../data/services/audio_service.dart';
import '../../../providers/alarm_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/sound_provider.dart';
import '../../widgets/alarm_next_ring_snackbar.dart';
import '../../widgets/sanctuary_roo_controls.dart';
import 'sound_picker_sheet.dart';

class AlarmEditScreen extends StatefulWidget {
  final Alarm? initialAlarm;

  const AlarmEditScreen({super.key, this.initialAlarm});

  @override
  State<AlarmEditScreen> createState() => _AlarmEditScreenState();
}

class _AlarmEditScreenState extends State<AlarmEditScreen> {
  late int _hour;
  late int _minute;
  late TextEditingController _titleController;
  late TextEditingController _descController;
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
    _titleController = TextEditingController(
      text: a?.title ?? AppLocalizations.current.tr('roo_p5_alarm_default_title'),
    );
    _descController = TextEditingController(text: a?.description ?? '');
    _category =
        a?.category ?? AlarmCategory.fromType(AlarmCategoryType.wakeUp);
    _scheduleType = a?.schedule.type ?? ScheduleType.weekdays;
    _selectedDays = Set.from(a?.schedule.selectedDays ?? {1, 2, 3, 4, 5});

    _sound = a?.sound ?? 'rooster_dawn';
    _soundFilePath = a?.soundFilePath;
    _volume = a?.volume ?? 0.85;
    _gradualVolume = a?.gradualVolume ?? true;
    _gradualDuration = a?.gradualDurationSeconds ?? 60;
    _vibration = a?.vibration ?? true;

    _snoozeMinutes = a?.snoozeMinutes ?? 9;
    _maxSnoozeCount = a?.maxSnoozeCount ?? 3;
    _shrinkingSnoozeEnabled = a?.shrinkingSnoozeEnabled ?? false;

    _challengeInherited = a?.challengeInherited ?? true;
    final override = a?.challengeOverride;
    _challengeEnabled = override?.isEnabled ?? true;
    _challengeType = override?.type ?? ChallengeType.math;
    _challengeDifficulty = override?.difficulty ?? ChallengeDifficulty.easy;
    _questionsCount = override?.questionsCount ?? 3;
    _allowSnoozeDuringChallenge = override?.allowSnoozeDuringChallenge ?? true;
    _serenAwakeningHandoff =
        a?.serenAwakeningHandoff ?? SerenAwakeningHandoffMode.none;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour, minute: _minute),
    );
    if (picked != null) {
      setState(() {
        _hour = picked.hour;
        _minute = picked.minute;
      });
    }
  }

  Alarm _buildAlarmModel(AppLocalizations l10n) {
    AlarmSchedule schedule;
    if (_scheduleType == ScheduleType.customDays) {
      schedule = AlarmSchedule.customDays(_selectedDays);
    } else if (_scheduleType == ScheduleType.weekdays) {
      schedule = AlarmSchedule.weekdays();
    } else if (_scheduleType == ScheduleType.daily) {
      schedule = AlarmSchedule.daily();
    } else {
      schedule = AlarmSchedule.oneTime();
    }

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
      title: _titleController.text.trim().isEmpty
          ? l10n.tr('roo_p5_alarm_fallback_title')
          : _titleController.text.trim(),
      description: _descController.text.trim(),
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

  InputDecoration _warmInputDecoration(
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

  Widget _sectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary(context),
        ),
      ),
    );
  }

  IconData _handoffIcon(SerenAwakeningHandoffMode mode) {
    return switch (mode) {
      SerenAwakeningHandoffMode.none => Icons.alarm_off_rounded,
      SerenAwakeningHandoffMode.peacefulMorningSoundscape =>
        Icons.music_note_rounded,
      SerenAwakeningHandoffMode.gentleMorningBreath => Icons.air_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final alarmProvider = Provider.of<AlarmProvider>(context, listen: false);
    final globalProfile = settingsProvider.globalChallengeProfile;
    final rooAccent = AppColors.rooAdaptive(context);
    final serenAccent = AppColors.serenAdaptive(context);
    final isDark = AppColors.isDark(context);

    final formattedHour = _hour.toString().padLeft(2, '0');
    final formattedMinute = _minute.toString().padLeft(2, '0');

    final scheduleChoices = <(ScheduleType, String)>[
      (ScheduleType.oneTime, l10n.tr('roo_p5_sched_once')),
      (ScheduleType.daily, l10n.tr('roo_p5_sched_daily')),
      (ScheduleType.weekdays, l10n.tr('roo_p5_sched_weekdays')),
      (ScheduleType.customDays, l10n.tr('roo_p5_sched_custom')),
    ];

    return Scaffold(
      key: const Key('alarm_edit_screen'),
      appBar: AppBar(
        title: Text(
          widget.initialAlarm == null
              ? l10n.tr('new_alarm')
              : l10n.tr('roo_p5_edit_alarm'),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _saveAlarm,
              icon: const Icon(Icons.check_rounded, size: 17),
              label: Text(
                l10n.tr('save'),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: rooAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(48, 38),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: const StadiumBorder(),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ===============================================================
            // 1. HERO CARD: Time & Recurrence Weekday Pills (1-Hero Rule)
            // ===============================================================
            SanctuaryCard(
              heroAccent: AppColors.roo,
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
              child: Column(
                children: [
                  InkWell(
                    onTap: _pickTime,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      child: Column(
                        children: [
                          Text(
                            l10n.tr('roo_p5_tap_change_time'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$formattedHour:$formattedMinute',
                            style: TextStyle(
                              fontSize: 48,
                              height: 1.05,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -1.2,
                              color: AppColors.textPrimary(context),
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: scheduleChoices.map((item) {
                      final (type, label) = item;
                      final selected = _scheduleType == type;
                      return ChoiceChip(
                        selected: selected,
                        showCheckmark: false,
                        label: Text(
                          label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.w400,
                            color: selected
                                ? Colors.white
                                : AppColors.textPrimary(context),
                          ),
                        ),
                        backgroundColor:
                            isDark ? AppColors.darkRecessed : AppColors.lightCard,
                        selectedColor: rooAccent,
                        side: BorderSide.none,
                        shape: const StadiumBorder(),
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _scheduleType = type);
                        },
                      );
                    }).toList(),
                  ),
                  if (_scheduleType == ScheduleType.customDays) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        for (int day = 1; day <= 7; day++)
                          Expanded(
                            child: _buildDayToggle(
                              context,
                              l10n,
                              day,
                              rooAccent,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ===============================================================
            // 2. Label, Category & Sound Card (Neutral #FFFFFF / #222120)
            // ===============================================================
            _sectionHeader(context, l10n.tr('roo_p5_alarm_label_sound')),
            SanctuaryCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _titleController,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: _warmInputDecoration(
                      context,
                      label: l10n.tr('roo_p5_alarm_title_field'),
                      prefixIcon: Icons.label_outline_rounded,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _descController,
                    style: const TextStyle(fontSize: 13.5),
                    decoration: _warmInputDecoration(
                      context,
                      label: l10n.tr('roo_p5_alarm_notes_field'),
                      prefixIcon: Icons.notes_rounded,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.tr('roo_p5_category_label'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 8),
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
                            avatar: Icon(
                              cat.icon,
                              size: 15,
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
                            backgroundColor: AppColors.recessedSurface(context),
                            selectedColor: cat.color,
                            side: BorderSide.none,
                            shape: const StadiumBorder(),
                            onSelected: (selected) {
                              if (selected) {
                                setState(() => _category = cat);
                              }
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Consumer<SoundProvider>(
                    builder: (context, soundProvider, _) {
                      final soundName =
                          soundProvider.getSoundDisplayName(_sound);
                      final isCustom = _soundFilePath != null ||
                          _sound.startsWith('custom_');
                      final toneColor = isCustom
                          ? AppColors.twillAdaptive(context)
                          : rooAccent;

                      return InkWell(
                        onTap: () async {
                          final result = await SoundPickerSheet.show(
                            context,
                            currentSoundId: _sound,
                            currentSoundFilePath: _soundFilePath,
                          );
                          if (result != null) {
                            setState(() {
                              _sound = result.soundId;
                              _soundFilePath = result.soundFilePath;
                            });
                          }
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.recessedSurface(context),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: toneColor.withValues(
                                    alpha: isDark ? 0.18 : 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  isCustom
                                      ? Icons.audio_file_rounded
                                      : Icons.music_note_rounded,
                                  color: toneColor,
                                  size: 19,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            soundName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  AppColors.textPrimary(context),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        SanctuaryDotPill(
                                          dotColor: toneColor,
                                          label: isCustom
                                              ? l10n.tr('roo_p5_sound_custom')
                                              : l10n.tr('roo_p5_sound_built_in'),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      l10n.tr('roo_p5_sound_tap_hint'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                icon: Icon(
                                  Icons.play_circle_fill_rounded,
                                  size: 26,
                                  color: rooAccent,
                                ),
                                tooltip: l10n.tr('roo_p5_preview_tone'),
                                onPressed: () {
                                  AudioService().previewTone(
                                    _sound,
                                    _volume,
                                    customFilePath: _soundFilePath,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ===============================================================
            // 3. Volume, Ramp & Smart Shrinking Snooze Card (Neutral)
            // ===============================================================
            _sectionHeader(context, l10n.tr('roo_p5_volume_snooze_section')),
            SanctuaryCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.volume_up_rounded,
                        size: 18,
                        color: AppColors.textSecondary(context),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.tr('roo_p5_volume_pct', {
                          'pct': (_volume * 100).round(),
                        }),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary(context),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _volume,
                    min: 0.1,
                    max: 1.0,
                    divisions: 9,
                    activeColor: rooAccent,
                    onChanged: (val) => setState(() => _volume = val),
                  ),
                  SwitchListTile(
                    title: Text(
                      l10n.tr('roo_p5_gradual_ramp'),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      l10n.tr('roo_p5_gradual_ramp_sub', {
                        'secs': _gradualDuration,
                      }),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                    value: _gradualVolume,
                    activeThumbColor: Colors.white,
                    activeTrackColor: rooAccent,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) => setState(() => _gradualVolume = val),
                  ),
                  SwitchListTile(
                    title: Text(
                      l10n.tr('roo_p5_vibration'),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    value: _vibration,
                    activeThumbColor: Colors.white,
                    activeTrackColor: rooAccent,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) => setState(() => _vibration = val),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          isExpanded: true,
                          initialValue: _snoozeMinutes,
                          decoration: _warmInputDecoration(
                            context,
                            label: l10n.tr('roo_p5_snooze_length'),
                          ),
                          items: [5, 9, 10, 15].map((m) {
                            return DropdownMenuItem(
                              value: m,
                              child: Text(
                                l10n.tr('roo_p5_x_minutes', {'mins': m}),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _snoozeMinutes = val);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          isExpanded: true,
                          initialValue: _maxSnoozeCount,
                          decoration: _warmInputDecoration(
                            context,
                            label: l10n.tr('roo_p5_max_snoozes'),
                          ),
                          items: [1, 2, 3, 5, 0].map((count) {
                            return DropdownMenuItem(
                              value: count,
                              child: Text(
                                count == 0
                                    ? l10n.tr('roo_p5_unlimited')
                                    : l10n.tr(
                                        'roo_p5_x_times',
                                        {'count': count},
                                      ),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _maxSnoozeCount = val);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    key: const Key('alarm_shrinking_snooze_switch'),
                    contentPadding: EdgeInsets.zero,
                    value: _shrinkingSnoozeEnabled,
                    activeThumbColor: Colors.white,
                    activeTrackColor: rooAccent,
                    onChanged: (val) {
                      setState(() => _shrinkingSnoozeEnabled = val);
                    },
                    title: Text(
                      l10n.tr('smart_shrinking_snooze_title'),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: _shrinkingSnoozeEnabled
                        ? Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: SanctuaryDotPill(
                                dotColor: rooAccent,
                                tabular: true,
                                label: l10n.tr(
                                  'smart_shrinking_snooze_preview',
                                  {
                                    'sequence': Alarm.shrinkingPreviewSequence(
                                      baseMinutes: _snoozeMinutes,
                                      maxCount: _maxSnoozeCount,
                                    ).map((m) => '${m}m').join(' → '),
                                  },
                                ),
                              ),
                            ),
                          )
                        : Text(
                            l10n.tr('smart_shrinking_snooze_desc'),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ===============================================================
            // 4. Wake-Up Challenge Gate Card (Neutral)
            // ===============================================================
            _sectionHeader(context, l10n.tr('roo_p5_challenge_gate_title')),
            SanctuaryCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr('roo_p5_challenge_gate_sub'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  RadioGroup<bool>(
                    groupValue: _challengeInherited,
                    onChanged: (val) {
                      setState(() => _challengeInherited = val ?? true);
                    },
                    child: Column(
                      children: [
                        RadioListTile<bool>(
                          title: Text(
                            l10n.tr('roo_p5_challenge_inherit'),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            l10n.tr('roo_p5_challenge_inherit_sub', {
                              'type': globalProfile.typeLabel,
                              'difficulty': globalProfile.difficultyLabel,
                              'count': globalProfile.questionsCount,
                            }),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                          value: true,
                          activeColor: rooAccent,
                          contentPadding: EdgeInsets.zero,
                        ),
                        RadioListTile<bool>(
                          title: Text(
                            l10n.tr('roo_p5_challenge_custom'),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            l10n.tr('roo_p5_challenge_custom_sub'),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                          value: false,
                          activeColor: rooAccent,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                  ),
                  if (!_challengeInherited) ...[
                    const SizedBox(height: 8),
                    SwitchListTile(
                      title: Text(
                        l10n.tr('roo_p5_challenge_enable'),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      value: _challengeEnabled,
                      activeThumbColor: Colors.white,
                      activeTrackColor: rooAccent,
                      contentPadding: EdgeInsets.zero,
                      onChanged: (val) =>
                          setState(() => _challengeEnabled = val),
                    ),
                    if (_challengeEnabled) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<ChallengeType>(
                        isExpanded: true,
                        initialValue: _challengeType,
                        decoration: _warmInputDecoration(
                          context,
                          label: l10n.tr('roo_p5_challenge_type_field'),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: ChallengeType.math,
                            child: Text(l10n.tr('roo_p5_challenge_math')),
                          ),
                          DropdownMenuItem(
                            value: ChallengeType.memory,
                            child: Text(l10n.tr('roo_p5_challenge_memory')),
                          ),
                          DropdownMenuItem(
                            value: ChallengeType.typing,
                            child: Text(l10n.tr('roo_p5_challenge_typing')),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _challengeType = val);
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<ChallengeDifficulty>(
                        isExpanded: true,
                        initialValue: _challengeDifficulty,
                        decoration: _warmInputDecoration(
                          context,
                          label: l10n.tr('roo_p5_difficulty_field'),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: ChallengeDifficulty.easy,
                            child: Text(l10n.tr('roo_p5_diff_easy')),
                          ),
                          DropdownMenuItem(
                            value: ChallengeDifficulty.medium,
                            child: Text(l10n.tr('roo_p5_diff_medium')),
                          ),
                          DropdownMenuItem(
                            value: ChallengeDifficulty.hard,
                            child: Text(l10n.tr('roo_p5_diff_hard')),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _challengeDifficulty = val);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<int>(
                        isExpanded: true,
                        initialValue: _questionsCount,
                        decoration: _warmInputDecoration(
                          context,
                          label: l10n.tr('roo_p5_rounds_field'),
                        ),
                        items: [1, 2, 3, 5].map((cnt) {
                          return DropdownMenuItem(
                            value: cnt,
                            child: Text(
                              cnt == 1
                                  ? l10n.tr('roo_p5_round_one')
                                  : l10n.tr(
                                      'roo_p5_rounds_many',
                                      {'count': cnt},
                                    ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _questionsCount = val);
                          }
                        },
                      ),
                      SwitchListTile(
                        title: Text(
                          l10n.tr('roo_p5_allow_snooze_challenge'),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        value: _allowSnoozeDuringChallenge,
                        activeThumbColor: Colors.white,
                        activeTrackColor: rooAccent,
                        contentPadding: EdgeInsets.zero,
                        onChanged: (val) => setState(
                          () => _allowSnoozeDuringChallenge = val,
                        ),
                      ),
                    ],
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () {
                          setState(() => _challengeInherited = true);
                        },
                        icon: const Icon(Icons.restart_alt_rounded, size: 17),
                        label: Text(l10n.tr('roo_p5_reset_inherit')),
                        style: TextButton.styleFrom(
                          foregroundColor: rooAccent,
                          minimumSize: const Size(48, 40),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ===============================================================
            // 5. Seren Peaceful Awakening Handoff Card (Neutral + Periwinkle)
            // ===============================================================
            _sectionHeader(context, l10n.tr('alarm_handoff_section_title')),
            SanctuaryCard(
              key: const ValueKey('alarm_seren_handoff_card'),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr('alarm_handoff_section_subtitle'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Column(
                    children: [
                      for (final mode in SerenAwakeningHandoffMode.values) ...[
                        InkWell(
                          key: ValueKey('alarm_edit_handoff_${mode.name}'),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _serenAwakeningHandoff = mode);
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: _serenAwakeningHandoff == mode
                                  ? serenAccent.withValues(
                                      alpha: isDark ? 0.18 : 0.12,
                                    )
                                  : AppColors.recessedSurface(context),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _handoffIcon(mode),
                                  size: 18,
                                  color: _serenAwakeningHandoff == mode
                                      ? serenAccent
                                      : AppColors.textSecondary(context),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l10n.tr(mode.labelKey),
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight:
                                              _serenAwakeningHandoff == mode
                                                  ? FontWeight.w600
                                                  : FontWeight.w500,
                                          color: AppColors.textPrimary(context),
                                        ),
                                      ),
                                      if (mode.descriptionKey != null) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          l10n.tr(mode.descriptionKey!),
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.textSecondary(
                                              context,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _serenAwakeningHandoff == mode
                                        ? serenAccent
                                        : Colors.transparent,
                                    border: Border.all(
                                      color: _serenAwakeningHandoff == mode
                                          ? serenAccent
                                          : AppColors.textSecondary(context)
                                              .withValues(alpha: 0.45),
                                      width: 1.6,
                                    ),
                                  ),
                                  child: _serenAwakeningHandoff == mode
                                      ? const Icon(
                                          Icons.check_rounded,
                                          size: 13,
                                          color: Colors.white,
                                        )
                                      : null,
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
            ),
            const SizedBox(height: 20),

            // Secondary Test Ring Preview Button
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                key: const Key('alarm_edit_test_ring_btn'),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  alarmProvider.triggerAlarm(_buildAlarmModel(l10n));
                },
                icon: Icon(Icons.play_arrow_rounded, size: 18, color: rooAccent),
                label: Text(
                  l10n.tr('test_ring'),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.cardSurface(context),
                  foregroundColor: AppColors.textPrimary(context),
                  elevation: 0,
                  shape: const StadiumBorder(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayToggle(
    BuildContext context,
    AppLocalizations l10n,
    int day,
    Color rooAccent,
  ) {
    final dayLabels = [
      l10n.tr('roo_p5_weekday_mon'),
      l10n.tr('roo_p5_weekday_tue'),
      l10n.tr('roo_p5_weekday_wed'),
      l10n.tr('roo_p5_weekday_thu'),
      l10n.tr('roo_p5_weekday_fri'),
      l10n.tr('roo_p5_weekday_sat'),
      l10n.tr('roo_p5_weekday_sun'),
    ];
    final isSelected = _selectedDays.contains(day);
    final isDark = AppColors.isDark(context);

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          if (isSelected) {
            _selectedDays.remove(day);
          } else {
            _selectedDays.add(day);
          }
        });
      },
      borderRadius: BorderRadius.circular(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 42, minHeight: 48),
        child: Center(
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isSelected
                  ? rooAccent
                  : (isDark ? AppColors.darkRecessed : AppColors.lightCard),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              dayLabels[day - 1],
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isSelected
                    ? Colors.white
                    : AppColors.textSecondary(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
