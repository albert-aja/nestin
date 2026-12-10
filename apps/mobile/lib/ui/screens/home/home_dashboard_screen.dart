import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/alarm.dart';
import '../../../data/models/calendar_event.dart';
import '../../../data/models/dashboard_config.dart';
import '../../../data/models/journal_entry.dart';
import '../../../data/models/reminder.dart';
import '../../../data/models/task_item.dart';
import '../../../data/services/weather_service.dart';
import '../../../providers/alarm_provider.dart';
import '../../../providers/automation_provider.dart';
import '../../../providers/before_you_go_provider.dart';
import '../../../providers/calendar_provider.dart';
import '../../../providers/dashboard_provider.dart';
import '../../../providers/device_control_provider.dart';
import '../../../providers/hydration_provider.dart';
import '../../../providers/journal_provider.dart';
import '../../../providers/reminder_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/task_provider.dart';
import '../echo/gratitude_jar_screen.dart';
import '../../widgets/hydration_settings_sheet.dart';
import '../../widgets/nestin_wordmark.dart';
import '../../widgets/oem_warning_banner.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../alarms/alarm_edit_screen.dart';
import '../alarms/alarms_list_screen.dart';
import '../automation/automation_hub_screen.dart';
import '../nest/bird_house_shared.dart';
import '../nest/roo_house_screen.dart';
import '../scout/before_you_go_screen.dart';
import '../scout/phone_modes_screen.dart';
import '../search/universal_search_screen.dart';
import '../settings/settings_screen.dart';

/// Alive Open-Canvas Sanctuary Dashboard:
/// 1. Top-bleed time-of-day atmospheric sky wash with sunlit Hero greeting,
///    live weather/briefing line, and unboxed day-cycle companion bird.
/// 2. Single atmospheric focal card: Next Alarm with layered dawn treetop wash
///    and high-contrast `View alarm` pill button.
/// 3. Unboxed 4-column Glance Strip (Tasks, Water, BeforeYouGo, Mood).
/// 4. Unboxed hairline `Today` agenda using `SanctuaryHairlineRow`.
class HomeDashboardScreen extends StatefulWidget {
  final void Function(int tab, [int? subTab]) onNavigateTab;

  /// Optional deterministic clock override for widget tests.
  final DateTime? clockOverride;

  /// Bottom clearance reserving breathing room above the floating pill dock.
  final double bottomOverlayClearance;

  const HomeDashboardScreen({
    super.key,
    required this.onNavigateTab,
    this.clockOverride,
    this.bottomOverlayClearance = 56.0,
  });

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  late Timer _ticker;
  late DateTime _now;
  WeatherInfo? _weatherInfo;
  WeatherProviderInterface? _weatherService;

  @override
  void initState() {
    super.initState();
    _now = widget.clockOverride ?? DateTime.now();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && widget.clockOverride == null) {
        setState(() {
          _now = DateTime.now();
        });
      }
    });
    _attachWeatherService();
    _loadWeather();
  }

  @override
  void didUpdateWidget(covariant HomeDashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.clockOverride != oldWidget.clockOverride) {
      _now = widget.clockOverride ?? DateTime.now();
    }
  }

  void _attachWeatherService() {
    final resolved = tryReadProvider<WeatherProviderInterface>(context) ??
        LocalWeatherService();
    if (identical(_weatherService, resolved)) return;
    final prev = _weatherService;
    if (prev is LocalWeatherService) {
      prev.removeWeatherListener(_onWeatherServiceUpdated);
    }
    _weatherService = resolved;
    if (resolved is LocalWeatherService) {
      resolved.addWeatherListener(_onWeatherServiceUpdated);
    }
  }

  void _onWeatherServiceUpdated() {
    if (mounted) _loadWeather();
  }

  Future<void> _loadWeather() async {
    final service = _weatherService ?? LocalWeatherService();
    final info = await service.getCurrentWeather();
    if (mounted) {
      setState(() {
        _weatherInfo = info;
      });
    }
  }

  @override
  void dispose() {
    final service = _weatherService;
    if (service is LocalWeatherService) {
      service.removeWeatherListener(_onWeatherServiceUpdated);
    }
    _ticker.cancel();
    super.dispose();
  }

  DateTime get _currentNow => widget.clockOverride ?? _now;

  String _greeting(AppLocalizations l10n) =>
      l10n.greetingForHour(_currentNow.hour);

  static ({
    String birdAsset,
    Color fallbackAccent,
    IconData fallbackIcon,
  }) _dayCycleConfig(BuildContext context, int hour) {
    if (hour >= 5 && hour < 12) {
      return (
        birdAsset: 'assets/mascots/sprites/roo/morning.png',
        fallbackAccent: AppColors.rooAdaptive(context),
        fallbackIcon: Icons.alarm_rounded,
      );
    }
    if (hour >= 12 && hour < 17) {
      return (
        birdAsset: 'assets/mascots/sprites/scout/greet.png',
        fallbackAccent: AppColors.scoutAdaptive(context),
        fallbackIcon: Icons.explore_rounded,
      );
    }
    if (hour >= 17 && hour < 21) {
      return (
        birdAsset: 'assets/mascots/sprites/echo/unwind.png',
        fallbackAccent: AppColors.echoAdaptive(context),
        fallbackIcon: Icons.auto_stories_rounded,
      );
    }
    return (
      birdAsset: 'assets/mascots/sprites/seren/peace.png',
      fallbackAccent: AppColors.serenAdaptive(context),
      fallbackIcon: Icons.nights_stay_rounded,
    );
  }

  BoxDecoration _surfaceCardDecoration(
    BuildContext context, {
    double radius = 22,
    Color? heroWash,
  }) {
    return BoxDecoration(
      color: heroWash ?? AppColors.cardSurface(context),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: AppColors.whisperCardShadow(context),
    );
  }

  JournalEntry? _todayMoodEntry(JournalProvider journalProvider) {
    final now = _currentNow;
    for (final entry in journalProvider.journalEntries) {
      if (entry.date.year == now.year &&
          entry.date.month == now.month &&
          entry.date.day == now.day) {
        return entry;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = _currentNow;
    final alarmProvider = Provider.of<AlarmProvider>(context);
    final reminderProvider = Provider.of<ReminderProvider>(context);
    final settingsProvider = Provider.of<SettingsProvider>(context);
    final calendarProvider = Provider.of<CalendarProvider>(context);
    final taskProvider = Provider.of<TaskProvider>(context);
    final journalProvider = Provider.of<JournalProvider>(context);
    final dashboardProvider = Provider.of<DashboardProvider>(context);
    final hydrationProvider = tryWatchProvider<HydrationProvider>(context);
    final bygProvider = tryWatchProvider<BeforeYouGoProvider>(context);

    final config = dashboardProvider.config;
    final nextAlarm = alarmProvider.nextUpcomingAlarm;
    final pendingReminders = reminderProvider.pendingReminders;
    final todayTasks = taskProvider.tasksDueToday(now);
    final todayEvents = calendarProvider.eventsForDate(now);
    final activeWeather = bygProvider?.currentWeather ?? _weatherInfo;
    final todayMood = _todayMoodEntry(journalProvider);

    final showAgendaOrTasks = config.showTodayAgenda || config.showTodayTasks;

    return Scaffold(
      key: const Key('home_dashboard_screen'),
      backgroundColor: AppColors.scaffoldBg(context),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AtmosphericSkyWash.timeOfDay(hour: now.hour),
          ),
          SafeArea(
            bottom: false,
            child: RefreshIndicator(
              color: AppColors.primaryAdaptive(context),
              backgroundColor: AppColors.cardSurface(context),
              onRefresh: () async {
                await HapticFeedback.mediumImpact();
                await _loadWeather();
                if (mounted && widget.clockOverride == null) {
                  setState(() {
                    _now = DateTime.now();
                  });
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.accent,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(l10n.tr('today_refreshed')),
                        ],
                      ),
                      duration: const Duration(seconds: 1),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Minimal Open-Canvas Top Bar: Nestin wordmark + Search & Settings
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                      child: Row(
                        children: [
                          const Expanded(
                            child: NestinWordmark(
                              textKey: Key('dashboard_brand_title'),
                              fontSize: 22,
                            ),
                          ),
                          IconButton(
                            key: const Key('dashboard_search_btn'),
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            icon: Icon(
                              Icons.search_rounded,
                              size: 22,
                              color: AppColors.textPrimary(context),
                            ),
                            tooltip: l10n.tr('universal_search'),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const UniversalSearchScreen(),
                                ),
                              );
                            },
                          ),
                          IconButton(
                            key: const Key('dashboard_settings_btn'),
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            icon: Icon(
                              Icons.settings_outlined,
                              size: 22,
                              color: AppColors.textPrimary(context),
                            ),
                            tooltip: l10n.tr('settings'),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const SettingsScreen(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    // Conditional Safety Banners (shown ONLY when actively triggered)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: OemWarningBanner(),
                    ),
                    _buildImmediateSystemAlertBanner(context, l10n),

                    // =============================================================
                    // TIER 1+2: Open-Canvas Sunlit Top Hero (Greeting + Bird)
                    // =============================================================
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                      child: _buildOpenCanvasHero(
                        context,
                        l10n: l10n,
                        config: config,
                        nextAlarm: nextAlarm,
                        todayTasks: todayTasks,
                        todayEvents: todayEvents,
                        weather: activeWeather,
                      ),
                    ),

                    // =============================================================
                    // TIER 1 FOCAL CARD: Next Alarm (Dawn Treetops Backdrop)
                    // =============================================================
                    if (config.showNextAlarm)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
                        child: _buildNextAlarmHero(
                          context,
                          nextAlarm,
                          settingsProvider,
                        ),
                      ),

                    // =============================================================
                    // UNBOXED 4-COLUMN GLANCE STRIP
                    // =============================================================
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 22),
                      child: _buildGlanceStrip(
                        context,
                        l10n: l10n,
                        todayTasks: todayTasks,
                        hydrationProvider: hydrationProvider,
                        bygProvider: bygProvider,
                        journalProvider: journalProvider,
                        todayMood: todayMood,
                      ),
                    ),

                    // =============================================================
                    // TIER 3: Unboxed Hairline `Today` Agenda
                    // =============================================================
                    if (showAgendaOrTasks)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                        child: _buildTodayAgendaSection(
                          context,
                          l10n: l10n,
                          config: config,
                          events: todayEvents,
                          reminders: pendingReminders,
                          tasks: todayTasks,
                          taskProvider: taskProvider,
                          settingsProvider: settingsProvider,
                        ),
                      ),

                    // Bottom breathing room cleanly clearing the floating pill dock
                    SizedBox(
                      height: math.max(108.0, widget.bottomOverlayClearance),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // CONDITIONAL SAFETY ALERT (Phone Mode / Pending Automation Confirmation)
  // ===========================================================================
  Widget _buildImmediateSystemAlertBanner(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final dc = tryWatchProvider<DeviceControlProvider>(context);
    final auto = tryWatchProvider<AutomationProvider>(context);
    final activeMode = dc?.activePhoneMode;
    final pendingCount = auto?.pendingConfirmations.length ?? 0;

    if (activeMode == null && pendingCount == 0) {
      return const SizedBox.shrink();
    }

    final accent = activeMode != null
        ? Color(activeMode.colorValue)
        : AppColors.warning;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
      child: InkWell(
        key: const Key('dashboard_system_alert_banner'),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => activeMode != null
                  ? const PhoneModesScreen()
                  : const AutomationHubScreen(),
            ),
          );
        },
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: _surfaceCardDecoration(context, radius: 18),
          child: Row(
            children: [
              Icon(
                activeMode != null
                    ? Icons.shield_moon_rounded
                    : Icons.auto_awesome_rounded,
                color: accent,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activeMode != null
                          ? l10n.tr(
                              'dash_mode_active_title',
                              {'name': activeMode.name},
                            )
                          : l10n.tr(
                              'dash_auto_confirm_title',
                              {'count': pendingCount},
                            ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      activeMode != null
                          ? l10n.tr('dash_mode_active_sub')
                          : l10n.tr('dash_auto_confirm_sub'),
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
              if (activeMode != null)
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: () => dc!.endActivePhoneMode(),
                  child: Text(l10n.tr('dash_end_action')),
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary(context),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // OPEN-CANVAS SUNLIT TOP HERO (Greeting + Live Weather + Unboxed Bird)
  // ===========================================================================
  Widget _buildOpenCanvasHero(
    BuildContext context, {
    required AppLocalizations l10n,
    required DashboardConfig config,
    required Alarm? nextAlarm,
    required List<TaskItem> todayTasks,
    required List<CalendarEvent> todayEvents,
    required WeatherInfo? weather,
  }) {
    final isDark = AppColors.isDark(context);
    final dateFormatted = l10n.formatDate(_currentNow, 'EEEE, MMM d');
    final showWeatherInline = weather != null && config.showWeather;
    final weatherLine = showWeatherInline
        ? '${weather.condition} · ${weather.temperatureCelsius.round()}°C · ${weather.locationName}'
        : dateFormatted;
    final dayCycle = _dayCycleConfig(context, _currentNow.hour);
    final birdAsset = dayCycle.birdAsset;
    final fallbackAccent = dayCycle.fallbackAccent;
    final fallbackIcon = dayCycle.fallbackIcon;

    return Row(
      key: const Key('dashboard_greeting_strip'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _greeting(l10n),
                key: const Key('dashboard_greeting_title'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 27,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  color: AppColors.textPrimary(context),
                ),
              ),
              const SizedBox(height: 2),
              InkWell(
                key: const Key('dashboard_morning_briefing_btn'),
                onTap: () {
                  HapticFeedback.selectionClick();
                  _showBriefingDialog(
                    context,
                    nextAlarm,
                    todayTasks,
                    todayEvents,
                    weather,
                  );
                },
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: 1.0,
                    child: Text(
                      weatherLine,
                      key: const Key('dashboard_weather_byg_strip'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondary(context),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          key: const Key('dashboard_hero_bird_sprite'),
          width: 86,
          height: 86,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Positioned(
                bottom: 4,
                child: Container(
                  width: 50,
                  height: 10,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.08),
                  ),
                ),
              ),
              Image.asset(
                birdAsset,
                width: 84,
                height: 84,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  fallbackIcon,
                  size: 44,
                  color: fallbackAccent,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // TIER 1 FOCAL CARD: Next Alarm (Borderless 22dp + Dawn Treetops Backdrop)
  // ===========================================================================
  Widget _buildNextAlarmHero(
    BuildContext context,
    Alarm? alarm,
    SettingsProvider settingsProvider,
  ) {
    final l10n = context.l10n;
    final isDark = AppColors.isDark(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final rooAccent = AppColors.rooAdaptive(context);
    final pillBg = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final pillFg = isDark ? AppColors.darkCanvas : AppColors.lightCard;
    final cardDecoration = AppColors.sanctuaryHeroForRoo(context, radius: 22);

    if (alarm == null) {
      return Container(
        key: const Key('dashboard_next_alarm_hero'),
        decoration: cardDecoration,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: CustomPaint(
            painter: AtmosphericBackdropPainter(
              style: AtmosphericBackdropStyle.dawnTreetops,
              isDark: isDark,
              disableAnimations: disableAnimations,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tr('dash_next_alarm_upper'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.8,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.tr('no_upcoming_alarms_set'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          l10n.tr('set_an_alarm_to_keep_your'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    key: const Key('dashboard_set_alarm_btn'),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AlarmEditScreen(),
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: pillBg,
                      foregroundColor: pillFg,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      l10n.tr('dash_set_alarm_cta'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: pillFg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final countdown = alarm.timeUntilNext(_currentNow);
    final subtitleText = '${alarm.title} · $countdown';

    return Container(
      key: const Key('dashboard_next_alarm_hero'),
      decoration: cardDecoration,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AlarmsListScreen(),
                ),
              );
            },
            borderRadius: BorderRadius.circular(22),
            child: CustomPaint(
              painter: AtmosphericBackdropPainter(
                style: AtmosphericBackdropStyle.dawnTreetops,
                isDark: isDark,
                disableAnimations: disableAnimations,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.tr('dash_next_alarm_upper'),
                      key: const Key('dashboard_next_alarm_caption'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                        color: rooAccent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      alarm.formattedTime(
                        use24Hour: settingsProvider.use24Hour,
                      ),
                      key: const Key('dashboard_next_alarm_clock'),
                      style: TextStyle(
                        fontSize: 30,
                        height: 1.08,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.7,
                        color: AppColors.textPrimary(context),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitleText,
                      key: const Key('dashboard_alarm_countdown_subtitle'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondary(context),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const Key('dashboard_view_alarm_btn'),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AlarmsListScreen(),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: pillBg,
                        foregroundColor: pillFg,
                        elevation: 0,
                        minimumSize: const Size(48, 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        l10n.tr('dash_view_alarm'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: pillFg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // UNBOXED 4-COLUMN GLANCE STRIP (Tasks, Water, BeforeYouGo, Mood)
  // ===========================================================================
  Widget _buildGlanceStrip(
    BuildContext context, {
    required AppLocalizations l10n,
    required List<TaskItem> todayTasks,
    required HydrationProvider? hydrationProvider,
    required BeforeYouGoProvider? bygProvider,
    required JournalProvider journalProvider,
    required JournalEntry? todayMood,
  }) {
    final incompleteTasks = todayTasks.where((t) => !t.isCompleted).length;
    final tasksValue = incompleteTasks > 0
        ? l10n.tr('dash_glance_tasks_left', {'count': incompleteTasks})
        : l10n.tr('dash_glance_tasks_done');

    final waterValue = hydrationProvider != null
        ? '${hydrationProvider.glassesConsumed}/${hydrationProvider.dailyGoalGlasses}'
        : '0/8';

    final preset = bygProvider?.activePreset;
    final bygValue = preset != null
        ? '${preset.checkedCount}/${preset.totalCount}'
        : l10n.tr('dash_glance_byg_ready');

    final moodValue = todayMood != null
        ? _localizedMoodLabel(l10n, todayMood.mood)
        : l10n.tr('dash_glance_mood_empty');

    return Row(
      key: const Key('dashboard_glance_strip'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _GlanceStripItem(
            itemKey: const Key('dashboard_glance_tasks'),
            icon: Icons.check_circle_outline_rounded,
            iconColor: AppColors.rooAdaptive(context),
            label: l10n.tr('dash_glance_tasks'),
            value: tasksValue,
            tabularValue: true,
            onTap: () => widget.onNavigateTab(1, 3),
          ),
        ),
        Expanded(
          child: _GlanceStripItem(
            itemKey: const Key('dashboard_glance_water'),
            icon: Icons.water_drop_outlined,
            iconColor: AppColors.serenAdaptive(context),
            label: l10n.tr('dash_glance_water'),
            value: waterValue,
            valueKey: const Key('dashboard_hydration_counter'),
            tabularValue: true,
            onTap: () => HydrationSettingsSheet.show(context),
          ),
        ),
        Expanded(
          child: _GlanceStripItem(
            itemKey: const Key('dashboard_glance_byg'),
            icon: Icons.backpack_outlined,
            iconColor: AppColors.scoutAdaptive(context),
            label: l10n.tr('dash_glance_byg'),
            value: bygValue,
            tabularValue: true,
            onTap: () => BeforeYouGoScreen.push(context),
          ),
        ),
        Expanded(
          child: _GlanceStripItem(
            itemKey: const Key('dashboard_glance_mood'),
            icon: Icons.sentiment_satisfied_alt_outlined,
            iconColor: AppColors.echoAdaptive(context),
            label: l10n.tr('dash_glance_mood'),
            value: moodValue,
            tabularValue: false,
            onTap: () => _showQuickMoodSheet(context, journalProvider),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // TIER 3: Unboxed Hairline `Today` Agenda
  // ===========================================================================
  Widget _buildTodayAgendaSection(
    BuildContext context, {
    required AppLocalizations l10n,
    required DashboardConfig config,
    required List<CalendarEvent> events,
    required List<Reminder> reminders,
    required List<TaskItem> tasks,
    required TaskProvider taskProvider,
    required SettingsProvider settingsProvider,
  }) {
    final visibleEvents =
        config.showTodayAgenda ? events : const <CalendarEvent>[];
    final visibleReminders =
        config.showTodayAgenda ? reminders : const <Reminder>[];
    final visibleTasks = config.showTodayTasks ? tasks : const <TaskItem>[];

    const maxItems = 5;
    final reservedForTasks = visibleTasks.isEmpty
        ? 0
        : (visibleTasks.length >= 2 ? 2 : visibleTasks.length);
    final agendaBudget = maxItems - reservedForTasks;
    final takenEvents = visibleEvents.take(agendaBudget).toList();
    final remBudget = agendaBudget - takenEvents.length;
    final takenReminders = visibleReminders.take(remBudget).toList();
    final taskBudget = maxItems - takenEvents.length - takenReminders.length;
    final takenTasks = visibleTasks.take(taskBudget).toList();

    final items = <_TodayItem>[
      for (final e in takenEvents) _TodayItem.event(e),
      for (final r in takenReminders) _TodayItem.reminder(r),
      for (final t in takenTasks) _TodayItem.task(t),
    ];

    return Column(
      key: const Key('dashboard_agenda_tasks_section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.tr('dash_today_section'),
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
            InkWell(
              key: const Key('dashboard_agenda_view_all_btn'),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RooHouseScreen(),
                ),
              ),
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.tr('dash_view_all'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 17,
                        color: AppColors.textSecondary(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 19,
                  color: AppColors.textSecondary(context),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.tr('dash_today_clear'),
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < items.length; i++)
                _buildTodayRow(
                  context,
                  item: items[i],
                  showDivider: i < items.length - 1,
                  taskProvider: taskProvider,
                  settingsProvider: settingsProvider,
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildTodayRow(
    BuildContext context, {
    required _TodayItem item,
    required bool showDivider,
    required TaskProvider taskProvider,
    required SettingsProvider settingsProvider,
  }) {
    if (item.event != null) {
      final event = item.event!;
      return SanctuaryHairlineRow(
        icon: Icons.event_outlined,
        iconColor: AppColors.scoutAdaptive(context),
        title: event.title,
        subtitle: event.location,
        trailingValue: event.formattedTime(),
        trailingTabular: true,
        showDivider: showDivider,
        dividerIndent: 40,
        onTap: () => widget.onNavigateTab(1, 2),
      );
    }
    if (item.reminder != null) {
      final reminder = item.reminder!;
      return SanctuaryHairlineRow(
        icon: Icons.notifications_none_rounded,
        iconColor: AppColors.rooAdaptive(context),
        title: reminder.title,
        trailingValue: reminder.formattedDueTime(
          use24Hour: settingsProvider.use24Hour,
        ),
        trailingTabular: true,
        showDivider: showDivider,
        dividerIndent: 40,
        onTap: () => widget.onNavigateTab(1, 1),
      );
    }

    final task = item.task!;
    final checkAccent = AppColors.primaryAdaptive(context);
    return SanctuaryHairlineRow(
      rowKey: Key('dashboard_task_row_${task.id}'),
      padding: const EdgeInsets.symmetric(vertical: 4),
      leading: Semantics(
        button: true,
        checked: task.isCompleted,
        label: task.title,
        child: InkWell(
          key: Key('dashboard_task_checkbox_${task.id}'),
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            HapticFeedback.lightImpact();
            taskProvider.toggleTaskCompletion(task.id);
          },
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 21,
                height: 21,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: task.isCompleted ? checkAccent : Colors.transparent,
                  border: Border.all(
                    color: task.isCompleted
                        ? checkAccent
                        : AppColors.textSecondary(context)
                            .withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                child: task.isCompleted
                    ? const Icon(
                        Icons.check_rounded,
                        size: 13,
                        color: Colors.white,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
      title: task.title,
      strikethroughTitle: task.isCompleted,
      trailing: Padding(
        padding: const EdgeInsets.only(right: 4),
        child: Semantics(
          label: task.localizedPriorityLabel,
          child: Tooltip(
            message: task.localizedPriorityLabel,
            child: Container(
              key: Key('dashboard_task_priority_dot_${task.id}'),
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: task.priorityColor,
              ),
            ),
          ),
        ),
      ),
      showDivider: showDivider,
      dividerIndent: 48,
      onTap: () {
        HapticFeedback.lightImpact();
        taskProvider.toggleTaskCompletion(task.id);
      },
    );
  }

  Future<void> _logQuickMood(
    BuildContext context,
    JournalProvider provider,
    JournalMood moodEnum,
    String label,
  ) async {
    final l10n = context.l10n;
    final now = _currentNow;
    final entry = JournalEntry(
      id: const Uuid().v4(),
      title: l10n.tr('mood_check', {'label': label}),
      content: l10n.tr(
        'logged_mood_during_everyday_reflection',
        {'emoji': moodEnum.emoji, 'label': label},
      ),
      date: now,
      mood: moodEnum,
      tags: [l10n.tr('reflection'), label],
      createdAt: now,
      updatedAt: now,
    );
    await provider.addJournalEntry(entry);
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          l10n.tr('logged_feeling_to_diary', {
            'emoji': '',
            'label': label,
          }).trim(),
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
    if (JournalProvider.isLowOrToughMood(moodEnum)) {
      await GratitudeJarScreen.push(
        context,
        triggeredByMood: moodEnum,
        autoShake: true,
      );
    }
  }

  String _localizedMoodLabel(AppLocalizations l10n, JournalMood mood) {
    return switch (mood) {
      JournalMood.great => l10n.tr('great_2'),
      JournalMood.good => l10n.tr('good'),
      JournalMood.neutral => l10n.tr('neutral'),
      JournalMood.low => l10n.tr('low_2'),
      JournalMood.tough => l10n.tr('tough'),
    };
  }

  void _showQuickMoodSheet(
    BuildContext context,
    JournalProvider provider,
  ) {
    final l10n = context.l10n;
    const moods = [
      JournalMood.great,
      JournalMood.good,
      JournalMood.neutral,
      JournalMood.low,
      JournalMood.tough,
    ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.sheetSurface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppColors.scrimHandle(sheetCtx),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Icon(
                      Icons.auto_stories_outlined,
                      size: 20,
                      color: AppColors.echoAdaptive(sheetCtx),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('how_are_you_feeling_right_now'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(sheetCtx),
                        ),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        widget.onNavigateTab(3, 0);
                      },
                      child: Text(l10n.tr('dash_open_diary')),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: moods.map((moodEnum) {
                    final label = _localizedMoodLabel(l10n, moodEnum);
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: InkWell(
                          key: Key('dashboard_mood_option_${moodEnum.name}'),
                          borderRadius: BorderRadius.circular(16),
                          onTap: () async {
                            HapticFeedback.mediumImpact();
                            Navigator.of(sheetCtx).pop();
                            await _logQuickMood(
                              context,
                              provider,
                              moodEnum,
                              label,
                            );
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 72),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.elevatedSurface(sheetCtx),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _PastelMoodFace(
                                  mood: moodEnum,
                                  size: 30,
                                  isSelected: false,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary(sheetCtx),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ===========================================================================
  // MORNING BRIEFING DIALOG (Preserved)
  // ===========================================================================
  void _showBriefingDialog(
    BuildContext context,
    Alarm? nextAlarm,
    List<TaskItem> tasks,
    List<CalendarEvent> events,
    WeatherInfo? weather,
  ) {
    final l10n = context.l10n;
    final now = _currentNow;
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final accentInk = AppColors.adaptive(
          ctx,
          dark: AppColors.accent,
          light: AppColors.twillDark,
        );
        return AlertDialog(
          backgroundColor: AppColors.cardSurface(ctx),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              Icon(Icons.wb_twilight_rounded, color: accentInk, size: 24),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  l10n.tr('daily_briefing'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.tr('good_day_here_is_your_snapshot', {
                  'l10n_d': l10n.formatDate(now, 'EEEE, MMM d'),
                  'l10n_MMM': l10n.formatDate(now, 'EEEE, d MMM'),
                }),
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary(ctx),
                ),
              ),
              const SizedBox(height: 14),
              if (weather != null) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.cloud_outlined, size: 18, color: accentInk),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.tr('weather_c', {
                          'weather_toInt': weather.temperatureCelsius.toInt(),
                          'weather_condition': weather.condition,
                          'weather_advice': weather.advice,
                        }),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.alarm_rounded,
                    size: 18,
                    color: AppColors.rooAdaptive(ctx),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      nextAlarm != null
                          ? l10n.tr('next_alarm_at', {
                              'nextAlarm_title': nextAlarm.title,
                              'nextAlarm_formattedTime':
                                  nextAlarm.formattedTime(),
                            })
                          : l10n.tr('no_alarms_currently_scheduled_for_today'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.checklist_rounded,
                    size: 18,
                    color: AppColors.catWork,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.tr('tasks_pending_items_due_today', {
                        'tasks_length': tasks.length,
                      }),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.event_available_rounded,
                    size: 18,
                    color: AppColors.catPersonal,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.tr('agenda_events_scheduled_in_calendar', {
                        'events_length': events.length,
                      }),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size(48, 48),
                shape: const StadiumBorder(),
              ),
              child: Text(
                l10n.tr('ready_for_the_day'),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GlanceStripItem extends StatelessWidget {
  final Key itemKey;
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Key? valueKey;
  final bool tabularValue;
  final VoidCallback onTap;

  const _GlanceStripItem({
    required this.itemKey,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.valueKey,
    this.tabularValue = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: itemKey,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 21, color: iconColor),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                key: valueKey,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary(context),
                  fontFeatures:
                      tabularValue ? const [FontFeature.tabularFigures()] : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayItem {
  final CalendarEvent? event;
  final Reminder? reminder;
  final TaskItem? task;

  const _TodayItem._({this.event, this.reminder, this.task});

  factory _TodayItem.event(CalendarEvent e) => _TodayItem._(event: e);
  factory _TodayItem.reminder(Reminder r) => _TodayItem._(reminder: r);
  factory _TodayItem.task(TaskItem t) => _TodayItem._(task: t);
}

/// Custom flat, desaturated pastel circle face for Mood check-ins (zero glossy OS emojis).
class _PastelMoodFace extends StatelessWidget {
  final JournalMood mood;
  final double size;
  final bool isSelected;

  const _PastelMoodFace({
    required this.mood,
    required this.size,
    required this.isSelected,
  });

  static Color accentForMood(JournalMood mood) {
    return switch (mood) {
      JournalMood.great => AppColors.pippin,
      JournalMood.good => AppColors.primary,
      JournalMood.neutral => AppColors.twill,
      JournalMood.low => AppColors.scout,
      JournalMood.tough => AppColors.roo,
    };
  }

  static Color fillForMood(JournalMood mood, {required bool isDark}) {
    final accent = accentForMood(mood);
    if (isDark) {
      return Color.lerp(AppColors.darkCard, accent, 0.28)!;
    }
    return switch (mood) {
      JournalMood.great => AppColors.pippinWash,
      JournalMood.good => const Color(0xFFE9F0E2),
      JournalMood.neutral => AppColors.twillWash,
      JournalMood.low => AppColors.scoutWash,
      JournalMood.tough => AppColors.rooWash,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final accent = accentForMood(mood);
    final fill = fillForMood(mood, isDark: isDark);
    final strokeColor = isDark
        ? Color.lerp(AppColors.darkTextPrimary, accent, 0.35)!
        : Color.lerp(AppColors.lightTextPrimary, accent, 0.45)!;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: size + (isSelected ? 4 : 0),
      height: size + (isSelected ? 4 : 0),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: isSelected
            ? Border.all(color: accent, width: 1.6)
            : null,
      ),
      child: Center(
        child: CustomPaint(
          size: Size.square(size),
          painter: _PastelMoodFacePainter(
            mood: mood,
            fillColor: fill,
            featureColor: strokeColor,
          ),
        ),
      ),
    );
  }
}

class _PastelMoodFacePainter extends CustomPainter {
  final JournalMood mood;
  final Color fillColor;
  final Color featureColor;

  const _PastelMoodFacePainter({
    required this.mood,
    required this.fillColor,
    required this.featureColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final circlePaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, circlePaint);

    final strokeWidth = (size.width * 0.072).clamp(1.3, 2.2);
    final featurePaint = Paint()
      ..color = featureColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final eyeFill = Paint()
      ..color = featureColor
      ..style = PaintingStyle.fill;

    final eyeY = size.height * 0.40;
    final leftEyeX = size.width * 0.35;
    final rightEyeX = size.width * 0.65;
    final eyeR = (size.width * 0.055).clamp(1.2, 2.2);

    if (mood == JournalMood.great) {
      final arcR = size.width * 0.085;
      canvas.drawArc(
        Rect.fromCircle(center: Offset(leftEyeX, eyeY + 1), radius: arcR),
        math.pi * 1.15,
        math.pi * 0.7,
        false,
        featurePaint,
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset(rightEyeX, eyeY + 1), radius: arcR),
        math.pi * 1.15,
        math.pi * 0.7,
        false,
        featurePaint,
      );
    } else {
      canvas.drawCircle(Offset(leftEyeX, eyeY), eyeR, eyeFill);
      canvas.drawCircle(Offset(rightEyeX, eyeY), eyeR, eyeFill);
    }

    final mouthY = size.height * 0.60;
    final mouthHalfW = size.width * 0.17;
    final path = Path();
    switch (mood) {
      case JournalMood.great:
        path.moveTo(center.dx - mouthHalfW * 1.1, mouthY - 1);
        path.quadraticBezierTo(
          center.dx,
          mouthY + size.height * 0.16,
          center.dx + mouthHalfW * 1.1,
          mouthY - 1,
        );
        break;
      case JournalMood.good:
        path.moveTo(center.dx - mouthHalfW, mouthY);
        path.quadraticBezierTo(
          center.dx,
          mouthY + size.height * 0.11,
          center.dx + mouthHalfW,
          mouthY,
        );
        break;
      case JournalMood.neutral:
        path.moveTo(center.dx - mouthHalfW * 0.9, mouthY + 1);
        path.lineTo(center.dx + mouthHalfW * 0.9, mouthY + 1);
        break;
      case JournalMood.low:
        path.moveTo(center.dx - mouthHalfW * 0.9, mouthY + 3);
        path.quadraticBezierTo(
          center.dx,
          mouthY - size.height * 0.07,
          center.dx + mouthHalfW * 0.9,
          mouthY + 3,
        );
        break;
      case JournalMood.tough:
        path.moveTo(center.dx - mouthHalfW, mouthY + 4);
        path.quadraticBezierTo(
          center.dx,
          mouthY - size.height * 0.11,
          center.dx + mouthHalfW,
          mouthY + 4,
        );
        break;
    }
    canvas.drawPath(path, featurePaint);
  }

  @override
  bool shouldRepaint(covariant _PastelMoodFacePainter oldDelegate) {
    return oldDelegate.mood != mood ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.featureColor != featureColor;
  }
}
