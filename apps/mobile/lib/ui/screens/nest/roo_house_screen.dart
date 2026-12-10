import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/alarm.dart';
import '../../../providers/alarm_provider.dart';
import '../../../providers/calendar_provider.dart';
import '../../../providers/reminder_provider.dart';
import '../../../providers/routine_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/task_provider.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../alarms/alarm_edit_screen.dart';
import '../alarms/alarms_list_screen.dart';
import '../discipline/digital_discipline_screen.dart';
import '../reminders/reminders_list_screen.dart';
import '../time/calendar_screen.dart';
import '../time/tasks_screen.dart';
import '../timers/timers_screen.dart';
import 'bird_house_shared.dart';

/// Roo's House — Alive Open-Canvas Sanctuary for Time, Planning, Habits & Digital Discipline.
class RooHouseScreen extends StatelessWidget {
  static const Color rooColor = AppColors.rooCrimson;

  const RooHouseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = AppColors.isDark(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final alarmProvider = tryWatchProvider<AlarmProvider>(context);
    final taskProvider = tryWatchProvider<TaskProvider>(context);
    final routineProvider = tryWatchProvider<RoutineProvider>(context);
    final calendarProvider = tryWatchProvider<CalendarProvider>(context);
    final reminderProvider = tryWatchProvider<ReminderProvider>(context);
    final settingsProvider = tryWatchProvider<SettingsProvider>(context);

    final rooAccent = AppColors.rooAdaptive(context);
    final now = DateTime.now();
    final nextAlarm = alarmProvider?.nextUpcomingAlarm;
    final activeAlarms =
        alarmProvider?.alarms.where((a) => a.isEnabled).length ?? 0;
    final todayTasksCount = taskProvider?.tasksDueToday(now).length ?? 0;
    final routinesCount = routineProvider?.routines.length ?? 0;
    final todayEventsCount = calendarProvider?.eventsForDate(now).length ?? 0;
    final pendingRemindersCount =
        reminderProvider?.pendingReminders.length ?? 0;

    return Scaffold(
      key: const Key('roo_house_screen'),
      backgroundColor: AppColors.scaffoldBg(context),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AtmosphericSkyWash.domain(
              tint: AppColors.roo,
              darkTint: AppColors.rooLight,
            ),
          ),
          SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                SanctuaryHouseHeader(
                  backButtonKey: const Key('roo_house_back_btn'),
                  title: l10n.tr('house_roo_title'),
                  subtitle: l10n.tr('nest_roo_subtitle'),
                  brandUpperLabel: l10n.tr('brand_nestin_upper'),
                ),
                const SizedBox(height: 26),

                // Tier 1+2: Next Alarm Focal Card + Perched Roo Sprite
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _buildNextAlarmHero(
                      context,
                      l10n: l10n,
                      alarm: nextAlarm,
                      now: now,
                      use24Hour: settingsProvider?.use24Hour ?? true,
                      alarmProvider: alarmProvider,
                      rooAccent: rooAccent,
                      isDark: isDark,
                      disableAnimations: disableAnimations,
                    ),
                    SanctuaryPerchedBird(
                      birdKey: const Key('roo_perched_mascot'),
                      assetPath: nextAlarm != null
                          ? 'assets/mascots/sprites/roo/alarm.png'
                          : 'assets/mascots/sprites/roo/quiet_day.png',
                      fallbackIcon: Icons.alarm_rounded,
                      fallbackColor: rooAccent,
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                _buildMiniRhythmStrip(
                  context,
                  l10n: l10n,
                  activeAlarms: activeAlarms,
                  todayTasksCount: todayTasksCount,
                  routinesCount: routinesCount,
                  rooAccent: rooAccent,
                ),

                const SizedBox(height: 22),

                Padding(
                  padding: const EdgeInsets.only(left: 2, bottom: 8),
                  child: Text(
                    l10n.tr('house_roo_section'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ),

                SanctuaryHairlineRow(
                  rowKey: const Key('roo_tool_alarms'),
                  icon: Icons.alarm_outlined,
                  iconColor: rooAccent,
                  title: l10n.tr('tab_alarms'),
                  trailingValue: l10n.tr(
                    'house_roo_alarms_sub',
                    {'count': activeAlarms},
                  ),
                  trailingTabular: true,
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AlarmsListScreen(),
                    ),
                  ),
                ),
                SanctuaryHairlineRow(
                  rowKey: const Key('roo_tool_tasks_routines'),
                  icon: Icons.check_circle_outline_rounded,
                  iconColor: AppColors.sageAdaptive(context),
                  title: l10n.tr('house_roo_tasks_routines'),
                  trailingValue: l10n.tr(
                    'house_roo_tasks_routines_sub',
                    {'tasks': todayTasksCount, 'routines': routinesCount},
                  ),
                  trailingTabular: true,
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const RooTasksRoutinesScreen(),
                    ),
                  ),
                ),
                SanctuaryHairlineRow(
                  rowKey: const Key('roo_tool_calendar'),
                  icon: Icons.calendar_today_outlined,
                  iconColor: AppColors.scoutAdaptive(context),
                  title: l10n.tr('tab_calendar'),
                  trailingValue: l10n.tr(
                    'house_roo_calendar_sub',
                    {'count': todayEventsCount},
                  ),
                  trailingTabular: true,
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CalendarScreen(),
                    ),
                  ),
                ),
                SanctuaryHairlineRow(
                  rowKey: const Key('roo_tool_reminders'),
                  icon: Icons.notifications_none_rounded,
                  iconColor: rooAccent,
                  title: l10n.tr('tab_reminders'),
                  trailingValue: l10n.tr(
                    'house_roo_reminders_sub',
                    {'count': pendingRemindersCount},
                  ),
                  trailingTabular: true,
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const RemindersListScreen(),
                    ),
                  ),
                ),
                SanctuaryHairlineRow(
                  rowKey: const Key('roo_tool_timers'),
                  icon: Icons.timer_outlined,
                  iconColor: rooAccent,
                  title: l10n.tr('house_roo_timers_title'),
                  trailingValue: l10n.tr('house_roo_timers_sub'),
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const TimersScreen(),
                    ),
                  ),
                ),
                SanctuaryHairlineRow(
                  rowKey: const Key('roo_tool_discipline'),
                  icon: Icons.phonelink_lock_outlined,
                  iconColor: rooAccent,
                  title: l10n.tr('house_roo_discipline_title'),
                  trailingValue: l10n.tr('house_roo_discipline_sub'),
                  showDivider: false,
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DigitalDisciplineScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniRhythmStrip(
    BuildContext context, {
    required AppLocalizations l10n,
    required int activeAlarms,
    required int todayTasksCount,
    required int routinesCount,
    required Color rooAccent,
  }) {
    final hairlineColor = AppColors.hairline(context);
    return Row(
      key: const Key('roo_mini_rhythm_strip'),
      children: [
        Expanded(
          child: _RhythmMetricCell(
            value: '$activeAlarms',
            label: l10n.tr('house_roo_strip_alarms'),
            accent: rooAccent,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const AlarmsListScreen(),
              ),
            ),
          ),
        ),
        Container(width: 0.5, height: 30, color: hairlineColor),
        Expanded(
          child: _RhythmMetricCell(
            value: '$todayTasksCount',
            label: l10n.tr('house_roo_strip_tasks'),
            accent: AppColors.sageAdaptive(context),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const RooTasksRoutinesScreen(),
              ),
            ),
          ),
        ),
        Container(width: 0.5, height: 30, color: hairlineColor),
        Expanded(
          child: _RhythmMetricCell(
            value: '$routinesCount',
            label: l10n.tr('house_roo_strip_routines'),
            accent: AppColors.scoutAdaptive(context),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const RooTasksRoutinesScreen(initialIndex: 1),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNextAlarmHero(
    BuildContext context, {
    required AppLocalizations l10n,
    required Alarm? alarm,
    required DateTime now,
    required bool use24Hour,
    required AlarmProvider? alarmProvider,
    required Color rooAccent,
    required bool isDark,
    required bool disableAnimations,
  }) {
    return Container(
      key: const Key('roo_house_hero_card'),
      decoration: AppColors.sanctuaryHeroForRoo(context, radius: 22),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: CustomPaint(
          painter: AtmosphericBackdropPainter(
            style: AtmosphericBackdropStyle.rooSunrise,
            isDark: isDark,
            disableAnimations: disableAnimations,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 88),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      BirdStatusPill(
                        pillKey: const Key('roo_hero_next_alarm_pill'),
                        label: l10n.tr('house_roo_hero_label'),
                        dotColor: rooAccent,
                        onTintedHero: true,
                      ),
                      if (alarm != null)
                        BirdStatusPill(
                          pillKey: const Key('roo_hero_category_pill'),
                          label: l10n.categoryName(alarm.category.type),
                          dotColor: alarm.category.color,
                          onTintedHero: true,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (alarm != null) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          alarm.formattedTime(use24Hour: use24Hour),
                          style: TextStyle(
                            fontSize: 34,
                            height: 1.08,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.9,
                            color: AppColors.textPrimary(context),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      if (alarmProvider != null)
                        SizedBox(
                          height: 48,
                          child: Switch.adaptive(
                            key: const Key('roo_hero_alarm_toggle'),
                            value: alarm.isEnabled,
                            activeThumbColor: Colors.white,
                            activeTrackColor: rooAccent,
                            onChanged: (val) {
                              HapticFeedback.lightImpact();
                              alarmProvider.toggleAlarm(alarm.id, val);
                            },
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${alarm.title} · ${alarm.timeUntilNext(now)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary(context),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ] else ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 76),
                    child: Text(
                      l10n.tr('no_upcoming_alarms_set'),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.tr('set_an_alarm_to_keep_your'),
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('roo_hero_add_alarm_btn'),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AlarmEditScreen(),
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: rooAccent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        icon: const Icon(Icons.add_alarm_rounded, size: 17),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            l10n.tr('add_alarm'),
                            maxLines: 1,
                            softWrap: false,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (alarm != null && alarmProvider != null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextButton.icon(
                          key: const Key('roo_hero_test_ring_btn'),
                          onPressed: () => alarmProvider.triggerAlarm(alarm),
                          style: TextButton.styleFrom(
                            backgroundColor: AppColors.tintedHeroSecondaryPillBg(
                              context,
                              rooAccent,
                            ),
                            foregroundColor:
                                AppColors.tintedHeroSecondaryPillFg(context),
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          icon: Icon(
                            Icons.play_arrow_rounded,
                            size: 17,
                            color: rooAccent,
                          ),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              l10n.tr('test_ring'),
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color:
                                    AppColors.tintedHeroSecondaryPillFg(context),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RhythmMetricCell extends StatelessWidget {
  final String value;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  const _RhythmMetricCell({
    required this.value,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: accent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
