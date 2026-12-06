import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../core/l10n/app_localizations.dart';
import '../data/models/alarm.dart';
import '../data/models/alarm_category.dart';
import '../data/models/alarm_schedule.dart';
import '../data/models/challenge_profile.dart';
import '../data/services/storage_service.dart';
import '../data/services/audio_service.dart';
import '../data/services/notification_service.dart';
import '../data/services/widget_sync_service.dart';
import 'seren_relaxation_provider.dart';

class AlarmProvider extends ChangeNotifier {
  final StorageService _storageService;
  final AudioService _audioService;
  final NotificationService _notificationService;

  List<Alarm> _alarms = [];
  Alarm? _ringingAlarm;
  bool _pendingForceChallengeModal = false;
  SerenAwakeningHandoffMode _lastTriggeredAwakeningHandoff =
      SerenAwakeningHandoffMode.none;
  Timer? _scheduleWatcherTimer;
  StreamSubscription<NotificationResponse>? _notifActionSub;
  StreamSubscription<Map<String, dynamic>>? _nativeEventSub;

  AlarmProvider(
    this._storageService,
    this._audioService,
    this._notificationService,
  ) {
    _loadAlarms();
    _attachNotificationAndNativeListeners();
    _startScheduleWatcher();
  }

  List<Alarm> get alarms => List.unmodifiable(_alarms);
  Alarm? get ringingAlarm => _ringingAlarm;
  bool get pendingForceChallengeModal => _pendingForceChallengeModal;
  SerenAwakeningHandoffMode get lastTriggeredAwakeningHandoff =>
      _lastTriggeredAwakeningHandoff;

  void clearPendingForceChallengeModal() {
    if (_pendingForceChallengeModal) {
      _pendingForceChallengeModal = false;
      notifyListeners();
    }
  }

  void _attachNotificationAndNativeListeners() {
    try {
      _notifActionSub =
          _notificationService.actionResponseStream.listen(_onNotifAction);
    } catch (_) {}

    _nativeEventSub = WidgetSyncService.instance.nativeAlarmTimerEvents
        .listen(_onNativeEvent);

    unawaited(_checkInitialNativeLaunch());
  }

  Future<void> _checkInitialNativeLaunch() async {
    final initial = await WidgetSyncService.instance.consumeInitialRingingLaunch();
    if (initial != null) {
      _onNativeEvent(initial);
    }
  }

  void _onNotifAction(NotificationResponse response) {
    final actionId = response.actionId;
    if (actionId == null || actionId.isEmpty) return;

    String? alarmId;
    final payload = response.payload ?? '';
    if (payload.startsWith('alarm|')) {
      alarmId = payload.substring('alarm|'.length);
    } else if (_ringingAlarm != null) {
      alarmId = _ringingAlarm!.id;
    }
    if (alarmId == null || alarmId.isEmpty) return;

    if (actionId == NotificationService.actionAlarmSnooze) {
      unawaited(snoozeAlarm(alarmId));
    } else if (actionId == NotificationService.actionAlarmDismiss) {
      final target = _findAlarm(alarmId) ?? _ringingAlarm;
      if (target != null && _alarmHasActiveChallenge(target)) {
        unawaited(triggerAlarm(target, forceOpenChallenge: true));
      } else {
        unawaited(dismissAlarm(alarmId));
      }
    } else if (actionId == NotificationService.actionAlarmSolveToDismiss) {
      final target = _findAlarm(alarmId) ?? _ringingAlarm;
      if (target != null) {
        unawaited(triggerAlarm(target, forceOpenChallenge: true));
      }
    }
  }

  void _onNativeEvent(Map<String, dynamic> event) {
    final kind = event['event'] as String?;
    final id = event['id'] as String? ?? '';
    if (kind == 'alarmRinging') {
      final openChallenge = event['openChallenge'] as bool? ?? false;
      final matched = _findAlarm(id) ?? nextUpcomingAlarm ?? _alarms.firstOrNull;
      if (matched != null) {
        unawaited(triggerAlarm(matched, forceOpenChallenge: openChallenge));
      }
    } else if (kind == 'alarmSnooze' && id.isNotEmpty) {
      unawaited(snoozeAlarm(id));
    } else if (kind == 'alarmDismiss' && id.isNotEmpty) {
      final target = _findAlarm(id) ?? _ringingAlarm;
      if (target != null && _alarmHasActiveChallenge(target)) {
        unawaited(triggerAlarm(target, forceOpenChallenge: true));
      } else {
        unawaited(dismissAlarm(id));
      }
    }
  }

  Alarm? _findAlarm(String id) {
    for (final a in _alarms) {
      if (a.id == id) return a;
    }
    return null;
  }

  bool _alarmHasActiveChallenge(Alarm alarm) {
    final globalChallenge =
        _storageService.loadPreferences().globalChallengeProfile;
    return alarm.effectiveChallenge(globalChallenge).isEnabled;
  }

  void _loadAlarms() {
    _alarms = _storageService.loadAlarms();
    if (_alarms.isEmpty) {
      _alarms = [
        Alarm(
          id: const Uuid().v4(),
          title: 'Sunrise Wake-Up',
          description: 'Start the day with high energy',
          hour: 7,
          minute: 0,
          isEnabled: true,
          category: AlarmCategory.fromType(AlarmCategoryType.wakeUp),
          schedule: AlarmSchedule.weekdays(),
          sound: 'rooster_dawn',
          volume: 0.85,
          gradualVolume: true,
          gradualDurationSeconds: 60,
          vibration: true,
          snoozeMinutes: 9,
          maxSnoozeCount: 3,
          challengeInherited: true,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        Alarm(
          id: const Uuid().v4(),
          title: 'Daily Team Sync',
          description: 'Standup and sprint review',
          hour: 9,
          minute: 30,
          isEnabled: true,
          category: AlarmCategory.fromType(AlarmCategoryType.work),
          schedule: AlarmSchedule.weekdays(),
          sound: 'bell_chime',
          volume: 0.75,
          gradualVolume: false,
          vibration: true,
          snoozeMinutes: 5,
          maxSnoozeCount: 2,
          challengeInherited: false,
          challengeOverride: const WakeUpChallengeProfile(
            id: 'meeting_sync',
            isEnabled: false,
          ),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      ];
      _save();
    } else {
      _rescheduleNotifications();
      WidgetSyncService.instance.syncNextAlarm(nextUpcomingAlarm);
    }
  }

  Future<void> _save() async {
    await _storageService.saveAlarms(_alarms);
    _rescheduleNotifications();
    WidgetSyncService.instance.syncNextAlarm(nextUpcomingAlarm);
    notifyListeners();
  }

  void rescheduleNotifications() => _rescheduleNotifications();

  void _rescheduleNotifications() {
    final now = DateTime.now();
    final l10n = AppLocalizations.current;
    final globalChallenge =
        _storageService.loadPreferences().globalChallengeProfile;

    for (int i = 0; i < _alarms.length; i++) {
      final alarm = _alarms[i];
      if (!alarm.isEnabled) {
        _notificationService.cancel(alarm.id.hashCode);
        unawaited(WidgetSyncService.instance.cancelNativeAlarmClock(alarm.id));
        continue;
      }

      final next = alarm.nextOccurrence(now);
      final snoozeMins = alarm.nextSnoozeMinutes;
      final canSnooze =
          alarm.maxSnoozeCount == 0 || alarm.snoozeCount < alarm.maxSnoozeCount;
      final hasChallenge = alarm.effectiveChallenge(globalChallenge).isEnabled;
      final bodyText = l10n.tr(
        'nestin_alarm',
        {'alarm_formattedTime': alarm.formattedTime()},
      );
      final snoozeLabel = l10n.tr('roo_notif_snooze_xm', {'mins': snoozeMins});
      final dismissLabel = l10n.tr('dismiss');
      final solveLabel = l10n.tr('roo_notif_solve_to_dismiss');

      unawaited(
        WidgetSyncService.instance.scheduleNativeAlarmClock(
          id: alarm.id,
          triggerAt: next,
          title: alarm.title,
          body: bodyText,
          snoozeMinutes: snoozeMins,
          canSnooze: canSnooze,
          hasChallenge: hasChallenge,
          snoozeLabel: snoozeLabel,
          dismissLabel: dismissLabel,
          solveLabel: solveLabel,
        ),
      );

      _notificationService.scheduleAlarmNotification(
        id: alarm.id.hashCode,
        alarmId: alarm.id,
        title: alarm.title,
        body: bodyText,
        scheduledDate: next,
        snoozeMinutes: snoozeMins,
        canSnooze: canSnooze,
        hasChallenge: hasChallenge,
        snoozeLabel: snoozeLabel,
        dismissLabel: dismissLabel,
        solveLabel: solveLabel,
      );
    }
  }

  /// Calculates the nearest upcoming alarm among all enabled alarms
  Alarm? get nextUpcomingAlarm {
    final enabled = _alarms.where((a) => a.isEnabled).toList();
    if (enabled.isEmpty) return null;

    final now = DateTime.now();
    enabled
        .sort((a, b) => a.nextOccurrence(now).compareTo(b.nextOccurrence(now)));
    return enabled.first;
  }

  int indexOfAlarm(String id) => _alarms.indexWhere((a) => a.id == id);

  Future<void> addAlarm(Alarm alarm) async {
    _alarms.add(alarm);
    await _save();
  }

  Future<void> updateAlarm(Alarm alarm) async {
    final index = _alarms.indexWhere((a) => a.id == alarm.id);
    if (index != -1) {
      _alarms[index] = alarm.copyWith(updatedAt: DateTime.now());
      await _save();
    }
  }

  Future<void> restoreAlarm(Alarm snapshot, {int? index}) async {
    final existingIdx = _alarms.indexWhere((a) => a.id == snapshot.id);
    if (existingIdx != -1) {
      _alarms[existingIdx] = snapshot;
    } else if (index != null && index >= 0 && index <= _alarms.length) {
      _alarms.insert(index, snapshot);
    } else {
      _alarms.add(snapshot);
    }
    await _save();
  }

  Future<void> toggleAlarm(String id, bool isEnabled) async {
    final index = _alarms.indexWhere((a) => a.id == id);
    if (index != -1) {
      _alarms[index] = _alarms[index].copyWith(
        isEnabled: isEnabled,
        clearSnoozeUntil: !isEnabled,
        snoozeCount: isEnabled ? _alarms[index].snoozeCount : 0,
        updatedAt: DateTime.now(),
      );
      await _save();
    }
  }

  Future<void> duplicateAlarm(String id) async {
    final existing = _alarms.firstWhere((a) => a.id == id);
    final duplicated = existing.copyWith(
      id: const Uuid().v4(),
      title: '${existing.title} (Copy)',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _alarms.add(duplicated);
    await _save();
  }

  Future<void> deleteAlarm(String id) async {
    _alarms.removeWhere((a) => a.id == id);
    _notificationService.cancel(id.hashCode);
    unawaited(WidgetSyncService.instance.cancelNativeAlarmClock(id));
    await _save();
  }

  /// Trigger active alarm screen and audio playback
  Future<void> triggerAlarm(
    Alarm alarm, {
    bool forceOpenChallenge = false,
  }) async {
    final alreadyRingingSame = _ringingAlarm?.id == alarm.id;
    _ringingAlarm = alarm;
    if (forceOpenChallenge) {
      _pendingForceChallengeModal = true;
    }
    notifyListeners();

    await WidgetSyncService.instance.setAlarmLockScreenMode(true);

    if (!alreadyRingingSame) {
      await _audioService.startAlarm(
        soundId: alarm.sound,
        customFilePath: alarm.soundFilePath,
        targetVolume: alarm.volume,
        gradualVolume: alarm.gradualVolume,
        gradualDurationSeconds: alarm.gradualDurationSeconds,
      );
    }

    final l10n = AppLocalizations.current;
    final snoozeMins = alarm.nextSnoozeMinutes;
    final canSnooze =
        alarm.maxSnoozeCount == 0 || alarm.snoozeCount < alarm.maxSnoozeCount;
    final hasChallenge = _alarmHasActiveChallenge(alarm);

    await _notificationService.showAlarmNotification(
      id: alarm.id.hashCode,
      alarmId: alarm.id,
      title: alarm.title,
      body: l10n.tr(
        'time_to_wake_up',
        {'alarm_description': alarm.description},
      ),
      snoozeMinutes: snoozeMins,
      canSnooze: canSnooze,
      hasChallenge: hasChallenge,
      snoozeLabel: l10n.tr('roo_notif_snooze_xm', {'mins': snoozeMins}),
      dismissLabel: l10n.tr('dismiss'),
      solveLabel: l10n.tr('roo_notif_solve_to_dismiss'),
    );
  }

  /// Snoozes the currently ringing alarm
  Future<void> snoozeAlarm(String alarmId) async {
    final index = _alarms.indexWhere((a) => a.id == alarmId);
    if (index != -1) {
      final alarm = _alarms[index];
      final newSnoozeCount = alarm.snoozeCount + 1;
      final nextMinutes = alarm.nextSnoozeMinutes;
      final snoozeTarget = DateTime.now().add(
        Duration(minutes: nextMinutes),
      );

      _alarms[index] = alarm.copyWith(
        snoozeCount: newSnoozeCount,
        snoozeUntil: snoozeTarget,
        updatedAt: DateTime.now(),
      );
      await _save();
    }

    await _audioService.stop();
    await _notificationService.cancel(alarmId.hashCode);
    await WidgetSyncService.instance
        .cancelNativeRingingNotification(alarmId: alarmId);
    await WidgetSyncService.instance.setAlarmLockScreenMode(false);
    _ringingAlarm = null;
    _pendingForceChallengeModal = false;
    notifyListeners();
  }

  /// Dismisses the currently ringing alarm and optionally launches the configured
  /// (or overridden) Seren Peaceful Awakening Handoff.
  Future<void> dismissAlarm(
    String alarmId, {
    SerenRelaxationProvider? serenRelaxationProvider,
    SerenAwakeningHandoffMode? overrideHandoffMode,
  }) async {
    SerenAwakeningHandoffMode effectiveHandoff = overrideHandoffMode ??
        _ringingAlarm?.serenAwakeningHandoff ??
        SerenAwakeningHandoffMode.none;

    final index = _alarms.indexWhere((a) => a.id == alarmId);
    if (index != -1) {
      final alarm = _alarms[index];
      if (overrideHandoffMode == null) {
        effectiveHandoff = alarm.serenAwakeningHandoff;
      }
      if (alarm.schedule.type == ScheduleType.oneTime) {
        _alarms[index] = alarm.copyWith(
          isEnabled: false,
          clearSnoozeUntil: true,
          snoozeCount: 0,
          updatedAt: DateTime.now(),
        );
      } else {
        _alarms[index] = alarm.copyWith(
          clearSnoozeUntil: true,
          snoozeCount: 0,
          updatedAt: DateTime.now(),
        );
      }
      await _save();
    }

    await _audioService.stop();
    await _notificationService.cancel(alarmId.hashCode);
    await WidgetSyncService.instance
        .cancelNativeRingingNotification(alarmId: alarmId);
    await WidgetSyncService.instance.setAlarmLockScreenMode(false);
    _ringingAlarm = null;
    _pendingForceChallengeModal = false;
    _lastTriggeredAwakeningHandoff = effectiveHandoff;
    notifyListeners();

    if (serenRelaxationProvider != null &&
        effectiveHandoff != SerenAwakeningHandoffMode.none) {
      await serenRelaxationProvider
          .launchMorningAwakeningHandoff(effectiveHandoff);
    }
  }

  void _startScheduleWatcher() {
    _scheduleWatcherTimer?.cancel();
    _scheduleWatcherTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (_ringingAlarm != null) return;
      final now = DateTime.now();
      for (final alarm in _alarms) {
        if (!alarm.isEnabled) continue;

        final next = alarm.nextOccurrence(now);
        final diff = next.difference(now).abs();
        if (diff.inSeconds <= 20) {
          triggerAlarm(alarm);
          break;
        }
      }
    });
  }

  @override
  void dispose() {
    _scheduleWatcherTimer?.cancel();
    _notifActionSub?.cancel();
    _nativeEventSub?.cancel();
    super.dispose();
  }
}
