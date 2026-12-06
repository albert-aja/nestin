import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../../core/l10n/app_localizations.dart';
import '../models/alarm_schedule.dart';
import '../models/before_you_go.dart';
import '../models/medication_item.dart';
import '../models/medication_snooze.dart';
import 'storage_service.dart';

/// Top-level background notification action entry point invoked by Android/iOS
/// when an action with `showsUserInterface: false` is tapped while the app
/// isolate is inactive.
@pragma('vm:entry-point')
Future<void> nestinNotificationTapBackground(
  NotificationResponse response,
) async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.handleBackgroundNotificationAction(response);
}

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  static bool _tzInitialized = false;

  final StreamController<String> _payloadController =
      StreamController<String>.broadcast();
  Stream<String> get payloadStream => _payloadController.stream;

  final StreamController<NotificationResponse> _actionResponseController =
      StreamController<NotificationResponse>.broadcast();
  Stream<NotificationResponse> get actionResponseStream =>
      _actionResponseController.stream;

  static const String actionMedicationSnooze15m = 'medication_snooze_15m';
  static const String medicationCategoryId = 'nestin_medication_category';
  static const Duration medicationSnoozeDuration = Duration(minutes: 15);

  static const String actionDepartureMarkAllReady = 'departure_mark_all_ready';
  static const String actionDepartureSnooze5m = 'departure_snooze_5m';
  static const String departureCategoryId = 'nestin_departure_category';
  static const Duration departureSnoozeDuration =
      DepartureSnooze.defaultSnoozeDuration;

  static const String actionAlarmSnooze = 'alarm_action_snooze';
  static const String actionAlarmDismiss = 'alarm_action_dismiss';
  static const String actionAlarmSolveToDismiss = 'alarm_action_solve_dismiss';

  static const String actionTimerPauseResume = 'timer_action_pause_resume';
  static const String actionTimerAdd1m = 'timer_action_add_1m';
  static const String actionTimerStop = 'timer_action_stop';

  static const String pomodoroOngoingChannelId = 'nestin_pomodoro_ongoing_channel';
  static const int pomodoroOngoingNotificationId = 7770;
  static const String timerOngoingChannelId = 'nestin_timer_ongoing_channel';

  static const String alarmChannelId = 'nestin_alarm_channel';
  static const String alarmChannelName = 'Nestin Alarms';
  static const String alarmChannelDesc = 'Critical full-screen alerts for wake up and events';

  static const String reminderChannelId = 'nestin_reminder_channel';
  static const String reminderChannelName = 'Nestin Reminders';
  static const String reminderChannelDesc = 'Contextual alerts for tasks and activities';

  static const String timerChannelId = 'nestin_timer_channel';
  static const String timerChannelName = 'Nestin Timers';
  static const String timerChannelDesc = 'Notifications when countdown timers reach zero';

  static const String wellnessChannelId = 'nestin_wellness_channel';
  static const String wellnessChannelName = 'Nestin Wellness & Hydration';
  static const String wellnessChannelDesc = 'Gentle hydration and wellness companion reminders from Seren';

  static const String medicationChannelId = 'nestin_medication_channel';
  static const String medicationChannelName = 'Nestin Medication & Dosage';
  static const String medicationChannelDesc = 'Dose reminders, meal instructions, and refill warnings';

  static const String geofenceChannelId = 'nestin_geofence_channel';
  static const String geofenceChannelName = 'Scout Location Reminders';
  static const String geofenceChannelDesc = 'Arrival and departure alerts when reaching or leaving saved places';

  static const String departureChannelId = 'nestin_departure_channel';
  static const String departureChannelName = 'Scout BeforeYouGo Heads-Up';
  static const String departureChannelDesc =
      'Pre-departure alerts reminding you to review your BeforeYouGo checklist';

  static void ensureTimezonesInitialized() {
    if (_tzInitialized) return;
    try {
      tz.initializeTimeZones();
    } catch (_) {}
    _tzInitialized = true;
  }

  /// Routes foreground notification taps and quick action button presses.
  void handleNotificationResponse(NotificationResponse response) {
    if (response.actionId != null && response.actionId!.isNotEmpty) {
      _actionResponseController.add(response);
      return;
    }
    if (response.payload != null && response.payload!.isNotEmpty) {
      _payloadController.add(response.payload!);
    }
  }

  Future<void> init() async {
    if (_initialized) return;

    ensureTimezonesInitialized();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    final darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      notificationCategories: [
        DarwinNotificationCategory(
          medicationCategoryId,
          actions: [
            DarwinNotificationAction.plain(
              actionMedicationSnooze15m,
              AppLocalizations.current.tr('notif_action_snooze_15m'),
            ),
          ],
        ),
        DarwinNotificationCategory(
          departureCategoryId,
          actions: [
            DarwinNotificationAction.plain(
              actionDepartureMarkAllReady,
              AppLocalizations.current.tr('notif_action_mark_all_ready'),
            ),
            DarwinNotificationAction.plain(
              actionDepartureSnooze5m,
              AppLocalizations.current.tr('notif_action_snooze_5m'),
            ),
          ],
        ),
      ],
    );

    final initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: handleNotificationResponse,
      onDidReceiveBackgroundNotificationResponse:
          nestinNotificationTapBackground,
    );

    // Request Android 13+ notification permissions
    final androidImplementation = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidImplementation != null) {
      await androidImplementation.requestNotificationsPermission();
      await androidImplementation.requestExactAlarmsPermission();
    }

    _initialized = true;
  }

  /// Requests OS notification permission explicitly (e.g., when opting in to daily Inspiration).
  Future<bool> requestPermissions() async {
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return (await android.requestNotificationsPermission()) ?? true;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return (await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            )) ??
            true;
      }
    } catch (_) {}
    return true;
  }

  static List<AndroidNotificationAction> _buildAlarmActions({
    required int snoozeMinutes,
    required bool canSnooze,
    required bool hasChallenge,
    String? snoozeLabel,
    String? dismissLabel,
    String? solveLabel,
  }) {
    final l10n = AppLocalizations.current;
    final actions = <AndroidNotificationAction>[];
    if (canSnooze) {
      actions.add(
        AndroidNotificationAction(
          actionAlarmSnooze,
          snoozeLabel ??
              l10n.tr('roo_notif_snooze_xm', {'mins': snoozeMinutes}),
          showsUserInterface: false,
          cancelNotification: true,
        ),
      );
    }
    if (hasChallenge) {
      actions.add(
        AndroidNotificationAction(
          actionAlarmSolveToDismiss,
          solveLabel ?? l10n.tr('roo_notif_solve_to_dismiss'),
          showsUserInterface: true,
          cancelNotification: false,
        ),
      );
    } else {
      actions.add(
        AndroidNotificationAction(
          actionAlarmDismiss,
          dismissLabel ?? l10n.tr('dismiss'),
          showsUserInterface: false,
          cancelNotification: true,
        ),
      );
    }
    return actions;
  }

  Future<void> showAlarmNotification({
    required int id,
    required String title,
    required String body,
    String? alarmId,
    int snoozeMinutes = 9,
    bool canSnooze = true,
    bool hasChallenge = false,
    String? snoozeLabel,
    String? dismissLabel,
    String? solveLabel,
  }) async {
    final l10n = AppLocalizations.current;
    final androidDetails = AndroidNotificationDetails(
      alarmChannelId,
      l10n.tr('notif_channel_alarm_name'),
      channelDescription: l10n.tr('notif_channel_alarm_desc'),
      importance: Importance.max,
      priority: Priority.max,
      ongoing: true,
      autoCancel: false,
      fullScreenIntent: true,
      playSound: true,
      enableVibration: true,
      category: AndroidNotificationCategory.alarm,
      actions: _buildAlarmActions(
        snoozeMinutes: snoozeMinutes,
        canSnooze: canSnooze,
        hasChallenge: hasChallenge,
        snoozeLabel: snoozeLabel,
        dismissLabel: dismissLabel,
        solveLabel: solveLabel,
      ),
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentSound: true,
      presentBadge: true,
      sound: 'default',
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: alarmId != null ? 'alarm|$alarmId' : 'alarm_$id',
    );
  }

  Future<void> scheduleAlarmNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? alarmId,
    int snoozeMinutes = 9,
    bool canSnooze = true,
    bool hasChallenge = false,
    String? snoozeLabel,
    String? dismissLabel,
    String? solveLabel,
  }) async {
    try {
      final l10n = AppLocalizations.current;
      final tzTime = tz.TZDateTime.from(scheduledDate, tz.local);

      final androidDetails = AndroidNotificationDetails(
        alarmChannelId,
        l10n.tr('notif_channel_alarm_name'),
        channelDescription: l10n.tr('notif_channel_alarm_desc'),
        importance: Importance.max,
        priority: Priority.max,
        ongoing: true,
        autoCancel: false,
        fullScreenIntent: true,
        playSound: true,
        enableVibration: true,
        category: AndroidNotificationCategory.alarm,
        actions: _buildAlarmActions(
          snoozeMinutes: snoozeMinutes,
          canSnooze: canSnooze,
          hasChallenge: hasChallenge,
          snoozeLabel: snoozeLabel,
          dismissLabel: dismissLabel,
          solveLabel: solveLabel,
        ),
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
        presentBadge: true,
      );

      final details = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
      );

      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzTime,
        notificationDetails: details,
        payload: alarmId != null ? 'alarm|$alarmId' : 'alarm_$id',
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (_) {
      // In case exact alarm permission is restricted on specific test devices
    }
  }

  Future<void> scheduleReminderNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    try {
      final l10n = AppLocalizations.current;
      final tzTime = tz.TZDateTime.from(scheduledDate, tz.local);

      final androidDetails = AndroidNotificationDetails(
        reminderChannelId,
        l10n.tr('notif_channel_reminder_name'),
        channelDescription: l10n.tr('notif_channel_reminder_desc'),
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        playSound: true,
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      );

      final details = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
      );

      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzTime,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {}
  }

  Future<void> showTimerCompleteNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    final l10n = AppLocalizations.current;
    final androidDetails = AndroidNotificationDetails(
      timerChannelId,
      l10n.tr('notif_channel_timer_name'),
      channelDescription: l10n.tr('notif_channel_timer_desc'),
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
    );
  }

  /// Silent ongoing chronometer notification for active Pomodoro focus/break sessions.
  Future<void> showPomodoroOngoingNotification({
    required String title,
    required String body,
    required DateTime endAt,
  }) async {
    if (!_initialized) return;
    try {
      final androidDetails = AndroidNotificationDetails(
        pomodoroOngoingChannelId,
        'Pomodoro Countdown',
        channelDescription: 'Silent live countdown for active focus sessions',
        importance: Importance.low,
        priority: Priority.low,
        silent: true,
        playSound: false,
        enableVibration: false,
        ongoing: true,
        onlyAlertOnce: true,
        autoCancel: false,
        usesChronometer: true,
        chronometerCountDown: true,
        when: endAt.millisecondsSinceEpoch,
        category: AndroidNotificationCategory.progress,
      );
      const darwinDetails = DarwinNotificationDetails(
        presentAlert: false,
        presentSound: false,
        presentBadge: false,
      );
      await _plugin.show(
        id: pomodoroOngoingNotificationId,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: androidDetails,
          iOS: darwinDetails,
        ),
        payload: 'nestin://timers?tab=0',
      );
    } catch (_) {}
  }

  Future<void> cancelPomodoroOngoingNotification() async {
    await cancel(pomodoroOngoingNotificationId);
  }

  static int customTimerOngoingId(String timerId) =>
      780000 + (timerId.hashCode & 0xFFFF);

  static int customTimerAlertId(String timerId) =>
      790000 + (timerId.hashCode & 0xFFFF);

  /// Ongoing countdown notification for an active Custom Timer with inline
  /// Pause/Resume, +1m, and Stop actions.
  Future<void> showCustomTimerOngoingNotification({
    required String timerId,
    required String title,
    required String body,
    required bool isPaused,
    DateTime? endAt,
    required String pauseResumeLabel,
    required String add1mLabel,
    required String stopLabel,
  }) async {
    if (!_initialized) return;
    try {
      final showChronometer = !isPaused && endAt != null;
      final androidDetails = AndroidNotificationDetails(
        timerOngoingChannelId,
        'Active Timers',
        channelDescription: 'Live countdown and controls for running timers',
        importance: Importance.low,
        priority: Priority.low,
        silent: true,
        playSound: false,
        enableVibration: false,
        ongoing: true,
        onlyAlertOnce: true,
        autoCancel: false,
        usesChronometer: showChronometer,
        chronometerCountDown: showChronometer,
        when: showChronometer ? endAt.millisecondsSinceEpoch : null,
        category: AndroidNotificationCategory.progress,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(
            actionTimerPauseResume,
            pauseResumeLabel,
            showsUserInterface: false,
            cancelNotification: false,
          ),
          AndroidNotificationAction(
            actionTimerAdd1m,
            add1mLabel,
            showsUserInterface: false,
            cancelNotification: false,
          ),
          AndroidNotificationAction(
            actionTimerStop,
            stopLabel,
            showsUserInterface: false,
            cancelNotification: true,
          ),
        ],
      );
      const darwinDetails = DarwinNotificationDetails(
        presentAlert: false,
        presentSound: false,
      );
      await _plugin.show(
        id: customTimerOngoingId(timerId),
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: androidDetails,
          iOS: darwinDetails,
        ),
        payload: 'timer|$timerId',
      );
    } catch (_) {}
  }

  Future<void> cancelCustomTimerOngoingNotification(String timerId) async {
    await cancel(customTimerOngoingId(timerId));
  }

  /// High-priority full-screen alert notification when a Custom Timer reaches 00:00.
  Future<void> showTimerEndAlertNotification({
    required String timerId,
    required String title,
    required String body,
    required String add1mLabel,
    required String stopLabel,
  }) async {
    if (!_initialized) return;
    try {
      final l10n = AppLocalizations.current;
      final androidDetails = AndroidNotificationDetails(
        timerChannelId,
        l10n.tr('notif_channel_timer_name'),
        channelDescription: l10n.tr('notif_channel_timer_desc'),
        importance: Importance.max,
        priority: Priority.max,
        ongoing: true,
        autoCancel: false,
        fullScreenIntent: true,
        playSound: true,
        enableVibration: true,
        category: AndroidNotificationCategory.alarm,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(
            actionTimerAdd1m,
            add1mLabel,
            showsUserInterface: false,
            cancelNotification: true,
          ),
          AndroidNotificationAction(
            actionTimerStop,
            stopLabel,
            showsUserInterface: false,
            cancelNotification: true,
          ),
        ],
      );
      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      );
      await _plugin.show(
        id: customTimerAlertId(timerId),
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: androidDetails,
          iOS: darwinDetails,
        ),
        payload: 'timer_ring|$timerId',
      );
    } catch (_) {}
  }

  Future<void> cancelTimerEndAlertNotification(String timerId) async {
    await cancel(customTimerAlertId(timerId));
  }

  Future<void> showWellnessNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      final l10n = AppLocalizations.current;
      final androidDetails = AndroidNotificationDetails(
        wellnessChannelId,
        l10n.tr('notif_channel_wellness_name'),
        channelDescription: l10n.tr('notif_channel_wellness_desc'),
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        playSound: true,
        enableVibration: true,
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      );

      final details = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
      );

      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (_) {}
  }

  Future<void> scheduleWellnessNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
  }) async {
    try {
      final l10n = AppLocalizations.current;
      final tzTime = tz.TZDateTime.from(scheduledDate, tz.local);

      final androidDetails = AndroidNotificationDetails(
        wellnessChannelId,
        l10n.tr('notif_channel_wellness_name'),
        channelDescription: l10n.tr('notif_channel_wellness_desc'),
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        playSound: true,
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      );

      final details = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
      );

      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzTime,
        notificationDetails: details,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {
      // In case exact alarm permission is restricted on specific test devices
    }
  }

  static NotificationDetails _medicationNotificationDetails({
    bool includeSnoozeAction = true,
  }) {
    final l10n = AppLocalizations.current;
    final androidDetails = AndroidNotificationDetails(
      medicationChannelId,
      l10n.tr('notif_channel_medication_name'),
      channelDescription: l10n.tr('notif_channel_medication_desc'),
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      actions: includeSnoozeAction
          ? <AndroidNotificationAction>[
              AndroidNotificationAction(
                actionMedicationSnooze15m,
                l10n.tr('notif_action_snooze_15m'),
                showsUserInterface: false,
                cancelNotification: true,
              ),
            ]
          : null,
    );

    final darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      categoryIdentifier: includeSnoozeAction ? medicationCategoryId : null,
    );

    return NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );
  }

  Future<void> scheduleMedicationNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
    bool includeSnoozeAction = true,
  }) async {
    try {
      ensureTimezonesInitialized();
      final tzTime = tz.TZDateTime.from(scheduledDate, tz.local);

      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzTime,
        notificationDetails: _medicationNotificationDetails(
          includeSnoozeAction: includeSnoozeAction,
        ),
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {}
  }

  /// Displays a medication alert immediately (useful for manual previews).
  Future<void> showMedicationNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    bool includeSnoozeAction = true,
  }) async {
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _medicationNotificationDetails(
          includeSnoozeAction: includeSnoozeAction,
        ),
        payload: payload,
      );
    } catch (_) {}
  }

  /// Schedules a snoozed dose alert and returns the persisted [MedicationSnooze].
  Future<MedicationSnooze> scheduleMedicationSnooze({
    required MedicationItem med,
    required String timeString,
    List<MedicationSnooze> existingSnoozes = const [],
    Duration duration = medicationSnoozeDuration,
    int? dismissNotificationId,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final snoozeUntil = now.add(duration);
    final dateKey = MedicationSnooze.formatDateKey(now);

    var prevCount = 0;
    for (final existing in existingSnoozes) {
      if (existing.medicationId == med.id &&
          existing.timeString == timeString &&
          existing.dateKey == dateKey) {
        prevCount = existing.snoozeCount;
        break;
      }
    }

    final entry = MedicationSnooze(
      medicationId: med.id,
      timeString: timeString,
      dateKey: dateKey,
      snoozedUntil: snoozeUntil,
      snoozeCount: prevCount + 1,
    );

    if (dismissNotificationId != null) {
      await cancel(dismissNotificationId);
    }
    await cancel(
      MedicationSnooze.regularDoseNotificationId(med.id, timeString, 0),
    );

    final l10n = AppLocalizations.current;
    final mealAdvice = med.mealInstruction != MealInstruction.anytime
        ? ' • ${med.mealInstruction.label}'
        : '';
    final snoozeId = MedicationSnooze.snoozedDoseNotificationId(
      med.id,
      timeString,
      dateKey,
    );

    await scheduleMedicationNotification(
      id: snoozeId,
      title: l10n.tr('seren_snoozed_m', {'duration_inMinutes': duration.inMinutes, 'med_name': med.name}),
      body: l10n.tr('take_tap_snooze_15m_again_if', {'med_dosageString': med.dosageString, 'mealAdvice': mealAdvice}),
      scheduledDate: snoozeUntil,
      payload: MedicationSnooze.buildDosePayload(med.id, timeString),
    );

    return entry;
  }

  /// Handles 1-tap notification actions when the app runs in the background.
  static Future<bool> handleBackgroundNotificationAction(
    NotificationResponse response, {
    StorageService? storageOverride,
    NotificationService? notificationOverride,
    DateTime? nowOverride,
  }) async {
    switch (response.actionId) {
      case actionMedicationSnooze15m:
        return _handleBackgroundMedicationSnooze(
          response,
          storageOverride: storageOverride,
          notificationOverride: notificationOverride,
          nowOverride: nowOverride,
        );
      case actionDepartureMarkAllReady:
      case actionDepartureSnooze5m:
        return _handleBackgroundDepartureAction(
          response,
          storageOverride: storageOverride,
          notificationOverride: notificationOverride,
          nowOverride: nowOverride,
        );
      case actionAlarmSnooze:
      case actionAlarmDismiss:
        return _handleBackgroundAlarmAction(
          response,
          storageOverride: storageOverride,
          notificationOverride: notificationOverride,
          nowOverride: nowOverride,
        );
      default:
        return false;
    }
  }

  static Future<bool> _handleBackgroundAlarmAction(
    NotificationResponse response, {
    StorageService? storageOverride,
    NotificationService? notificationOverride,
    DateTime? nowOverride,
  }) async {
    final payload = response.payload ?? '';
    if (!payload.startsWith('alarm|')) return false;
    final alarmId = payload.substring('alarm|'.length);
    if (alarmId.isEmpty) return false;

    ensureTimezonesInitialized();
    final storage = storageOverride ?? await StorageService.init();
    final notif = notificationOverride ?? NotificationService();
    final now = nowOverride ?? DateTime.now();

    final alarms = storage.loadAlarms();
    final idx = alarms.indexWhere((a) => a.id == alarmId);
    if (idx == -1) return false;
    final alarm = alarms[idx];

    if (response.id != null) {
      await notif.cancel(response.id!);
    }
    await notif.cancel(alarm.id.hashCode);

    if (response.actionId == actionAlarmSnooze) {
      final mins = alarm.nextSnoozeMinutes;
      final snoozeTarget = now.add(Duration(minutes: mins));
      final updated = alarm.copyWith(
        snoozeCount: alarm.snoozeCount + 1,
        snoozeUntil: snoozeTarget,
        updatedAt: now,
      );
      alarms[idx] = updated;
      await storage.saveAlarms(alarms);
      final canSnoozeAgain = updated.maxSnoozeCount == 0 ||
          updated.snoozeCount < updated.maxSnoozeCount;
      await notif.scheduleAlarmNotification(
        id: updated.id.hashCode,
        alarmId: updated.id,
        title: updated.title,
        body: AppLocalizations.current.tr(
          'nestin_alarm',
          {'alarm_formattedTime': updated.formattedTime()},
        ),
        scheduledDate: snoozeTarget,
        snoozeMinutes: updated.nextSnoozeMinutes,
        canSnooze: canSnoozeAgain,
      );
      return true;
    }

    if (response.actionId == actionAlarmDismiss) {
      alarms[idx] = alarm.copyWith(
        isEnabled: alarm.schedule.type == ScheduleType.oneTime
            ? false
            : alarm.isEnabled,
        clearSnoozeUntil: true,
        snoozeCount: 0,
        updatedAt: now,
      );
      await storage.saveAlarms(alarms);
      return true;
    }
    return false;
  }

  static Future<bool> _handleBackgroundMedicationSnooze(
    NotificationResponse response, {
    StorageService? storageOverride,
    NotificationService? notificationOverride,
    DateTime? nowOverride,
  }) async {
    final parsed = MedicationSnooze.parseDosePayload(response.payload);
    if (parsed == null) return false;

    ensureTimezonesInitialized();
    final storage = storageOverride ?? await StorageService.init();
    await storage.reloadPrefs();
    AppLocalizations.currentLanguage = storage.loadPreferences().language;

    MedicationItem? med;
    for (final item in storage.loadMedications()) {
      if (item.id == parsed.medicationId && item.isActive) {
        med = item;
        break;
      }
    }
    if (med == null) return false;

    final now = nowOverride ?? DateTime.now();
    final currentSnoozes = storage.loadMedicationSnoozes();
    final notif = notificationOverride ?? NotificationService();
    final entry = await notif.scheduleMedicationSnooze(
      med: med,
      timeString: parsed.timeString,
      existingSnoozes: currentSnoozes,
      dismissNotificationId: response.id,
      nowOverride: now,
    );

    final pruned = MedicationSnooze.mergeAndPrune(currentSnoozes, entry, now);

    await storage.saveMedicationSnoozes(pruned);
    return true;
  }

  static Future<bool> _handleBackgroundDepartureAction(
    NotificationResponse response, {
    StorageService? storageOverride,
    NotificationService? notificationOverride,
    DateTime? nowOverride,
  }) async {
    ensureTimezonesInitialized();
    final storage = storageOverride ?? await StorageService.init();
    await storage.reloadPrefs();
    AppLocalizations.currentLanguage = storage.loadPreferences().language;
    final now = nowOverride ?? DateTime.now();

    var presets = storage.loadDeparturePresets();
    if (presets.isEmpty) {
      presets = DeparturePreset.seedDefaults(now);
    }
    final fallbackPresetId =
        storage.loadActiveDeparturePresetId() ?? presets.first.id;
    final parsed = DepartureSnooze.parseActionPayload(
      response.payload,
      fallbackPresetId: fallbackPresetId,
    );
    if (parsed == null) return false;

    final events = storage.loadDepartureEvents();
    final currentSnoozes = storage.loadDepartureSnoozes();
    final notif = notificationOverride ?? NotificationService();

    if (response.actionId == actionDepartureMarkAllReady) {
      final result = DepartureSnooze.applyMarkAllReady(
        presets: presets,
        events: events,
        snoozes: currentSnoozes,
        presetId: parsed.presetId,
        eventId: parsed.eventId,
        now: now,
      );
      if (result == null) return false;

      await notif.cancelDepartureActiveAlerts(
        clearedEventIds: result.clearedEventIds,
        events: result.events,
        dismissNotificationId: response.id,
        now: now,
      );
      await storage.saveDeparturePresets(result.presets);
      await storage.saveDepartureEvents(result.events);
      await storage.saveDepartureSnoozes(result.snoozes);
      return true;
    }

    final target = DepartureSnooze.resolveSnoozeTarget(
      presets: presets,
      events: events,
      eventId: parsed.eventId,
      presetId: parsed.presetId,
    );
    if (target == null) return false;

    final entry = await notif.scheduleDepartureSnooze(
      eventId: target.eventId,
      preset: target.preset,
      titleLabel: target.titleLabel,
      existingSnoozes: currentSnoozes,
      dismissNotificationId: response.id,
      nowOverride: now,
    );
    final merged = DepartureSnooze.mergeAndPrune(currentSnoozes, entry, now);
    await storage.saveDepartureSnoozes(merged);
    return true;
  }

  Future<void> showGeofenceNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      final l10n = AppLocalizations.current;
      final androidDetails = AndroidNotificationDetails(
        geofenceChannelId,
        l10n.tr('notif_channel_geofence_name'),
        channelDescription: l10n.tr('notif_channel_geofence_desc'),
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      final details = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
      );

      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (_) {}
  }

  @visibleForTesting
  static NotificationDetails buildDepartureNotificationDetails({
    bool includeInlineActions = true,
  }) {
    final l10n = AppLocalizations.current;
    final androidDetails = AndroidNotificationDetails(
      departureChannelId,
      l10n.tr('notif_channel_departure_name'),
      channelDescription: l10n.tr('notif_channel_departure_desc'),
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      actions: includeInlineActions
          ? <AndroidNotificationAction>[
              AndroidNotificationAction(
                actionDepartureMarkAllReady,
                l10n.tr('notif_action_mark_all_ready'),
                showsUserInterface: false,
                cancelNotification: true,
              ),
              AndroidNotificationAction(
                actionDepartureSnooze5m,
                l10n.tr('notif_action_snooze_5m'),
                showsUserInterface: false,
                cancelNotification: true,
              ),
            ]
          : null,
    );

    final darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      categoryIdentifier: includeInlineActions ? departureCategoryId : null,
    );

    return NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );
  }

  static const String wellbeingChannelId = 'nestin_wellbeing_channel';
  static const String wellbeingChannelName = 'Roo Digital Discipline';
  static const String wellbeingChannelDesc =
      'App Fast, Focus Lock, daily usage limit warnings, and Phone Mode state alerts';

  static const String automationChannelId = 'nestin_automation_channel';
  static const String automationChannelName = 'Nestin Automations';
  static const String automationChannelDesc =
      'Local cross-module automation confirmations and status alerts';

  static const String readingChannelId = 'nestin_reading_channel';
  static const String readingChannelName = 'Pippin Reading Nudge';
  static const String readingChannelDesc =
      'Optional evening daily reading page goal & streak reminders from Pippin';

  static NotificationDetails get _readingNotificationDetails {
    final l10n = AppLocalizations.current;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        readingChannelId,
        l10n.tr('notif_channel_reading_name'),
        channelDescription: l10n.tr('notif_channel_reading_desc'),
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        playSound: true,
        enableVibration: true,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  static NotificationDetails get _wellbeingNotificationDetails {
    final l10n = AppLocalizations.current;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        wellbeingChannelId,
        l10n.tr('notif_channel_wellbeing_name'),
        channelDescription: l10n.tr('notif_channel_wellbeing_desc'),
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  static NotificationDetails get _automationNotificationDetails {
    final l10n = AppLocalizations.current;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        automationChannelId,
        l10n.tr('notif_channel_automation_name'),
        channelDescription: l10n.tr('notif_channel_automation_desc'),
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        playSound: true,
        enableVibration: false,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  /// Displays a Roo Digital Discipline or Scout Phone Mode status notification.
  Future<void> showWellbeingNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _wellbeingNotificationDetails,
        payload: payload,
      );
    } catch (_) {}
  }

  /// Displays an Automation Engine notification or pending confirmation alert.
  Future<void> showAutomationNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _automationNotificationDetails,
        payload: payload,
      );
    } catch (_) {}
  }

  /// Schedules a Scout BeforeYouGo pre-departure push notification.
  Future<void> scheduleDepartureNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
    bool includeInlineActions = true,
  }) async {
    try {
      ensureTimezonesInitialized();
      final tzTime = tz.TZDateTime.from(scheduledDate, tz.local);

      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzTime,
        notificationDetails: buildDepartureNotificationDetails(
          includeInlineActions: includeInlineActions,
        ),
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {}
  }

  /// Displays a Scout BeforeYouGo notification immediately (useful for manual previews).
  Future<void> showDepartureNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    bool includeInlineActions = true,
  }) async {
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: buildDepartureNotificationDetails(
          includeInlineActions: includeInlineActions,
        ),
        payload: payload,
      );
    } catch (_) {}
  }

  /// Schedules a 5-minute snoozed BeforeYouGo heads-up notification.
  Future<DepartureSnooze> scheduleDepartureSnooze({
    required String eventId,
    required DeparturePreset preset,
    required String titleLabel,
    List<DepartureSnooze> existingSnoozes = const [],
    Duration duration = departureSnoozeDuration,
    int? dismissNotificationId,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final snoozeUntil = now.add(duration);
    final dateKey = DepartureEvent.formatDateKey(now);

    var prevCount = 0;
    for (final existing in existingSnoozes) {
      if (existing.eventId == eventId && existing.dateKey == dateKey) {
        prevCount = existing.snoozeCount;
        break;
      }
    }

    final entry = DepartureSnooze(
      eventId: eventId,
      presetId: preset.id,
      dateKey: dateKey,
      snoozedUntil: snoozeUntil,
      snoozeCount: prevCount + 1,
    );

    if (dismissNotificationId != null) {
      await cancel(dismissNotificationId);
    }

    final content = DepartureSnooze.buildSnoozedContent(
      titleLabel: titleLabel,
      preset: preset,
      duration: duration,
    );

    await scheduleDepartureNotification(
      id: DepartureSnooze.snoozedNotificationId(eventId, dateKey),
      title: content.title,
      body: content.body,
      scheduledDate: snoozeUntil,
      payload: DepartureSnooze.buildPayload(eventId, preset.id),
      includeInlineActions: true,
    );

    return entry;
  }

  /// Cancels the active shade alert, any today snoozes, and today's slot 0 alert
  /// if it falls on [now]'s calendar day.
  Future<void> cancelDepartureActiveAlerts({
    required Set<String> clearedEventIds,
    required List<DepartureEvent> events,
    int? dismissNotificationId,
    required DateTime now,
  }) async {
    if (dismissNotificationId != null) {
      await cancel(dismissNotificationId);
    }
    final todayKey = DepartureEvent.formatDateKey(now);
    for (final evId in clearedEventIds) {
      await cancel(DepartureSnooze.snoozedNotificationId(evId, todayKey));
      for (final ev in events) {
        if (ev.id == evId) {
          final next = ev.nextNotificationAfter(now);
          if (next != null && DepartureEvent.formatDateKey(next) == todayKey) {
            await cancel(DepartureSnooze.regularNotificationId(evId, 0));
          }
          break;
        }
      }
    }
  }

  /// Schedules Pippin's optional evening reading goal & streak nudge.
  Future<void> scheduleReadingNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
  }) async {
    try {
      ensureTimezonesInitialized();
      final tzTime = tz.TZDateTime.from(scheduledDate, tz.local);

      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzTime,
        notificationDetails: _readingNotificationDetails,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {}
  }

  /// Displays a Pippin reading notification immediately (useful for manual previews).
  Future<void> showReadingNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _readingNotificationDetails,
        payload: payload,
      );
    } catch (_) {}
  }

  static const String inspirationChannelId = 'nestin_inspiration_daily';
  static const String inspirationChannelName = 'Daily Inspiration';
  static const String inspirationChannelDesc =
      'Optional daily inspirational quotes from Nestin';
  static const int dailyInspirationNotificationId = 94001;
  static const int inspirationPreviewNotificationId = 94002;

  NotificationDetails get _inspirationNotificationDetails {
    final l10n = AppLocalizations.current;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        inspirationChannelId,
        l10n.tr('notif_channel_inspiration_name'),
        channelDescription: l10n.tr('notif_channel_inspiration_desc'),
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        playSound: true,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      ),
    );
  }

  /// Schedules or updates the optional daily Inspiration notification.
  /// Only invoked when the user has explicitly opted in.
  Future<void> scheduleDailyInspirationNotification({
    required int hour,
    required int minute,
    required String title,
    required String body,
    String frequency = 'DAILY',
    String? quoteId,
  }) async {
    try {
      ensureTimezonesInitialized();
      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );
      if (!scheduled.isAfter(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      if (frequency == 'WEEKDAYS') {
        while (scheduled.weekday == DateTime.saturday ||
            scheduled.weekday == DateTime.sunday) {
          scheduled = scheduled.add(const Duration(days: 1));
        }
      } else if (frequency == 'WEEKLY') {
        while (scheduled.weekday != DateTime.monday) {
          scheduled = scheduled.add(const Duration(days: 1));
        }
      }

      final payload = quoteId != null && quoteId.isNotEmpty
          ? 'nestin://inspiration?quoteId=$quoteId'
          : 'nestin://inspiration';

      await _plugin.zonedSchedule(
        id: dailyInspirationNotificationId,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: _inspirationNotificationDetails,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: frequency == 'WEEKLY'
            ? DateTimeComponents.dayOfWeekAndTime
            : DateTimeComponents.time,
      );
    } catch (_) {}
  }

  Future<void> cancelDailyInspirationNotification() async {
    await cancel(dailyInspirationNotificationId);
  }

  Future<void> showInspirationPreviewNotification({
    required String title,
    required String body,
    String? quoteId,
  }) async {
    try {
      final payload = quoteId != null && quoteId.isNotEmpty
          ? 'nestin://inspiration?quoteId=$quoteId'
          : 'nestin://inspiration';
      await _plugin.show(
        id: inspirationPreviewNotificationId,
        title: title,
        body: body,
        notificationDetails: _inspirationNotificationDetails,
        payload: payload,
      );
    } catch (_) {}
  }

  Future<void> cancel(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (_) {}
  }

  Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
