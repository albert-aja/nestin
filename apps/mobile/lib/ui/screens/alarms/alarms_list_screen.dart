import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/alarm.dart';
import '../../../data/models/alarm_schedule.dart';
import '../../../providers/alarm_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../widgets/alarm_next_ring_snackbar.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/sanctuary_roo_controls.dart';
import 'alarm_edit_screen.dart';

class AlarmsListScreen extends StatelessWidget {
  const AlarmsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final alarmProvider = Provider.of<AlarmProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final alarms = alarmProvider.alarms;
    final nextAlarm = alarmProvider.nextUpcomingAlarm;
    final now = DateTime.now();
    final isEmbeddedInTab = DefaultTabController.maybeOf(context) != null;
    final rooAccent = AppColors.rooAdaptive(context);

    return Scaffold(
      key: const Key('alarms_list_screen'),
      appBar: isEmbeddedInTab
          ? null
          : AppBar(
              title: Text(l10n.tr('metric_alarms')),
              actions: [
                IconButton(
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: const Icon(Icons.add_rounded, size: 24),
                  tooltip: l10n.tr('new_alarm'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AlarmEditScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 4),
              ],
            ),
      body: alarms.isEmpty
          ? _buildEmptyState(context, l10n)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                _buildNextAlarmSummaryHero(
                  context,
                  l10n: l10n,
                  nextAlarm: nextAlarm,
                  provider: alarmProvider,
                  use24Hour: settingsProvider.use24Hour,
                  now: now,
                ),
                const SizedBox(height: 20),
                for (var i = 0; i < alarms.length; i++) ...[
                  _buildAlarmCard(
                    context,
                    l10n: l10n,
                    alarm: alarms[i],
                    provider: alarmProvider,
                    settingsProvider: settingsProvider,
                    now: now,
                  ),
                  if (i < alarms.length - 1) const SizedBox(height: 12),
                ],
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const AlarmEditScreen()),
          );
        },
        backgroundColor: rooAccent,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add_alarm_rounded, color: Colors.white),
        label: Text(
          l10n.tr('new_alarm'),
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  /// 1-Hero Color Rule: Single top summary card with pale blush-terracotta wash.
  Widget _buildNextAlarmSummaryHero(
    BuildContext context, {
    required AppLocalizations l10n,
    required Alarm? nextAlarm,
    required AlarmProvider provider,
    required bool use24Hour,
    required DateTime now,
  }) {
    final rooAccent = AppColors.rooAdaptive(context);

    if (nextAlarm == null) {
      return SanctuaryCard(
        cardKey: const Key('alarms_next_summary_hero'),
        heroAccent: AppColors.roo,
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr('roo_p5_all_alarms_paused'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.tr('roo_p5_all_alarms_paused_sub'),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 54,
              height: 54,
              child: Image.asset(
                'assets/mascots/sprites/roo/quiet_day.png',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  Icons.alarm_off_rounded,
                  size: 30,
                  color: rooAccent,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final countdown = nextAlarm.timeUntilNext(now);

    return SanctuaryCard(
      cardKey: const Key('alarms_next_summary_hero'),
      heroAccent: AppColors.roo,
      padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => AlarmEditScreen(initialAlarm: nextAlarm),
          ),
        );
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tr('roo_p5_next_alarm_hero_label'),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  nextAlarm.formattedTime(use24Hour: use24Hour),
                  style: TextStyle(
                    fontSize: 28,
                    height: 1.08,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.6,
                    color: AppColors.textPrimary(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${nextAlarm.title} · $countdown',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  key: const Key('alarms_hero_test_ring_btn'),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    provider.triggerAlarm(nextAlarm);
                  },
                  borderRadius: BorderRadius.circular(999),
                  child: ConstrainedBox(
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 40),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: rooAccent.withValues(
                          alpha: AppColors.isDark(context) ? 0.22 : 0.14,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.play_arrow_rounded,
                            size: 16,
                            color: rooAccent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            l10n.tr('test_ring'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 60,
            height: 60,
            child: Image.asset(
              'assets/mascots/sprites/roo/alarm.png',
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Icon(
                Icons.alarm_on_rounded,
                size: 32,
                color: rooAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlarmCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required Alarm alarm,
    required AlarmProvider provider,
    required SettingsProvider settingsProvider,
    required DateTime now,
  }) {
    final rooAccent = AppColors.rooAdaptive(context);
    final challenge =
        alarm.effectiveChallenge(settingsProvider.globalChallengeProfile);
    final hasSerenHandoff =
        alarm.serenAwakeningHandoff != SerenAwakeningHandoffMode.none;

    return SanctuaryCard(
      cardKey: Key('alarm_card_${alarm.id}'),
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 8),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => AlarmEditScreen(initialAlarm: alarm),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Borderless pills + White-on-Terracotta Switch
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    CategoryBadge(category: alarm.category, compact: true),
                    if (challenge.isEnabled)
                      SanctuaryDotPill(
                        dotColor: AppColors.twillAdaptive(context),
                        leadingIcon: Icons.psychology_rounded,
                        label: challenge.typeLabel,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                      ),
                    if (hasSerenHandoff)
                      SanctuaryDotPill(
                        dotColor: AppColors.serenAdaptive(context),
                        leadingIcon: Icons.spa_outlined,
                        label: 'Seren',
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                height: 48,
                child: Center(
                  child: Switch(
                    value: alarm.isEnabled,
                    activeThumbColor: Colors.white,
                    activeTrackColor: rooAccent,
                    onChanged: (val) {
                      HapticFeedback.lightImpact();
                      provider.toggleAlarm(alarm.id, val);
                      if (val) {
                        showAlarmNextRingSnackBar(
                          context,
                          alarm.copyWith(isEnabled: true),
                        );
                      } else {
                        ScaffoldMessenger.maybeOf(context)
                            ?.hideCurrentSnackBar();
                      }
                    },
                  ),
                ),
              ),
            ],
          ),

          // Clock Time (25sp w600 tabular) & Countdown
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                alarm.formattedTime(use24Hour: settingsProvider.use24Hour),
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.5,
                  color: alarm.isEnabled
                      ? AppColors.textPrimary(context)
                      : AppColors.textSecondary(context),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (alarm.isEnabled) ...[
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    alarm.timeUntilNext(now),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: rooAccent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),

          // Title & Understated Weekday Dots
          Row(
            children: [
              Expanded(
                child: Text(
                  alarm.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: alarm.isEnabled
                        ? AppColors.textPrimary(context)
                        : AppColors.textSecondary(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildWeekdayDots(context, l10n, alarm, rooAccent),
            ],
          ),
          const SizedBox(height: 6),

          // Subtle Action Row: Test Ring, Duplicate, Delete
          Row(
            children: [
              TextButton.icon(
                onPressed: () => provider.triggerAlarm(alarm),
                icon: Icon(
                  Icons.play_arrow_rounded,
                  size: 16,
                  color: rooAccent,
                ),
                label: Text(
                  l10n.tr('test_ring'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: rooAccent,
                  ),
                ),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
              const Spacer(),
              IconButton(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                icon: Icon(
                  Icons.copy_rounded,
                  size: 17,
                  color: AppColors.textSecondary(context),
                ),
                tooltip: l10n.tr('duplicate'),
                onPressed: () => provider.duplicateAlarm(alarm.id),
              ),
              IconButton(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: rooAccent,
                ),
                tooltip: l10n.tr('delete'),
                onPressed: () => provider.deleteAlarm(alarm.id),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeekdayDots(
    BuildContext context,
    AppLocalizations l10n,
    Alarm alarm,
    Color rooAccent,
  ) {
    final schedule = alarm.schedule;
    if (schedule.type == ScheduleType.oneTime) {
      return Text(
        l10n.tr('roo_p5_sched_once'),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary(context),
        ),
      );
    }

    final activeDays = switch (schedule.type) {
      ScheduleType.daily => const {1, 2, 3, 4, 5, 6, 7},
      ScheduleType.weekdays => const {1, 2, 3, 4, 5},
      ScheduleType.weekends => const {6, 7},
      ScheduleType.customDays => schedule.selectedDays,
      ScheduleType.oneTime => const <int>{},
    };

    final labels = [
      l10n.tr('roo_p5_weekday_mon'),
      l10n.tr('roo_p5_weekday_tue'),
      l10n.tr('roo_p5_weekday_wed'),
      l10n.tr('roo_p5_weekday_thu'),
      l10n.tr('roo_p5_weekday_fri'),
      l10n.tr('roo_p5_weekday_sat'),
      l10n.tr('roo_p5_weekday_sun'),
    ];

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(7, (idx) {
        final day = idx + 1;
        final isActive = activeDays.contains(day);
        return Padding(
          padding: const EdgeInsets.only(left: 3),
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive
                  ? rooAccent.withValues(
                      alpha: alarm.isEnabled ? 0.18 : 0.08,
                    )
                  : Colors.transparent,
            ),
            alignment: Alignment.center,
            child: Text(
              labels[idx],
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                color: isActive
                    ? (alarm.isEnabled
                        ? rooAccent
                        : AppColors.textSecondary(context))
                    : AppColors.textMuted(context),
              ),
            ),
          ),
        );
      }),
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
              width: 96,
              height: 96,
              child: Image.asset(
                'assets/mascots/sprites/roo/quiet_day.png',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  Icons.alarm_off_rounded,
                  size: 48,
                  color: AppColors.rooAdaptive(context),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.tr('no_alarms_configured'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.tr('tap_the_button_below_to_create'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
