import 'dart:async';
import 'dart:convert';
import 'package:flutter/scheduler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../core/l10n/app_localizations.dart';
import '../data/models/countdown_timer.dart';
import '../data/models/focus_session_log.dart';
import '../data/services/storage_service.dart';
import '../data/services/notification_service.dart';
import '../data/services/audio_service.dart';
import '../data/services/ambient_sound_service.dart';
import '../data/services/widget_sync_service.dart';
import '../domain/wellbeing/focus_lock_bridge.dart';

class TimerProvider extends ChangeNotifier {
  static const String _keyPomodoroSettings = 'nestin_pomodoro_settings_v1';

  final StorageService _storageService;
  final NotificationService _notificationService;
  final AudioService _audioService;
  final AmbientSoundService _ambientSoundService;
  FocusLockCoordinator? _focusLockCoordinator;

  // Regular Countdown Timers
  List<CountdownTimer> _timers = [];
  CountdownTimer? _ringingTimer;
  String? _focusedCustomTimerId;
  Timer? _ticker;
  StreamSubscription<NotificationResponse>? _notifActionSub;
  StreamSubscription<Map<String, dynamic>>? _nativeEventSub;

  // Screen visibility tracking for the in-app floating mini-timer pill
  bool _disposed = false;
  bool _isTimersScreenMounted = false;
  int _activeTimersTabSegment = 0; // 0 = Pomodoro, 1 = Custom Timers
  bool _chipDismissedForCurrentRun = false;
  final Set<Object> _overlayExclusionTokens = <Object>{};

  // Pomodoro Focus Engine State
  FocusPhase _pomodoroPhase = FocusPhase.work;
  int _pomodoroCycle = 1; // 1 to _pomodoroSessionsPerRound
  int _pomodoroSessionsPerRound = 4;
  int _pomodoroWorkDurationSeconds = 25 * 60;
  int _pomodoroShortBreakSeconds = 5 * 60;
  int _pomodoroLongBreakSeconds = 15 * 60;
  late int _pomodoroRemainingSeconds;
  bool _isPomodoroRunning = false;
  bool _isPomodoroPaused = false;
  bool _autoStartNextCycle = false;
  bool _silentCountdownNotification = true;
  String _pomodoroTaskLabel = 'Focus Sprint';
  AmbientSoundType _selectedAmbientSound = AmbientSoundType.none;
  double _ambientVolume = 0.5;

  // Focus History Logs
  List<FocusSessionLog> _focusLogs = [];

  TimerProvider(
    this._storageService,
    this._notificationService,
    this._audioService, [
    AmbientSoundService? ambientSoundService,
    FocusLockCoordinator? focusLockCoordinator,
  ])  : _ambientSoundService = ambientSoundService ?? AmbientSoundService(),
        _focusLockCoordinator = focusLockCoordinator {
    _loadPomodoroSettings();
    _pomodoroRemainingSeconds = _pomodoroWorkDurationSeconds;
    _loadTimers();
    _loadFocusLogs();
    _attachNotificationAndNativeListeners();
    _startTicker();
  }

  void attachFocusLockCoordinator(FocusLockCoordinator? coordinator) {
    _focusLockCoordinator = coordinator;
  }

  // --- Getters ---

  List<CountdownTimer> get timers => List.unmodifiable(_timers);
  List<CountdownTimer> get activeRunningTimers =>
      _timers.where((t) => t.isRunning).toList();
  List<CountdownTimer> get activeTickingTimers =>
      _timers.where((t) => t.isRunning && !t.isPaused).toList();
  CountdownTimer? get ringingTimer => _ringingTimer;
  String? get focusedCustomTimerId => _focusedCustomTimerId;
  bool get isFloatingChipDismissedForRun => _chipDismissedForCurrentRun;

  CountdownTimer? get focusedCustomTimer {
    final id = _focusedCustomTimerId;
    if (id == null) return null;
    for (final t in _timers) {
      if (t.id == id) return t;
    }
    return null;
  }

  bool get isTimersScreenMounted => _isTimersScreenMounted;
  int get activeTimersTabSegment => _activeTimersTabSegment;

  /// True ONLY when an active Pomodoro or Custom Timer is actively ticking
  /// (`isRunning && !isPaused`), not dismissed for the current run, and its
  /// full-screen view or excluded screen is not currently open.
  bool get shouldShowFloatingMiniPill {
    if (_ringingTimer != null) return false;
    if (_overlayExclusionTokens.isNotEmpty) return false;
    if (_chipDismissedForCurrentRun) return false;
    final pomodoroTicking = _isPomodoroRunning && !_isPomodoroPaused;
    if (pomodoroTicking) {
      if (!_isTimersScreenMounted || _activeTimersTabSegment != 0) {
        return true;
      }
    }
    final tickingCustom = activeTickingTimers;
    if (tickingCustom.isNotEmpty) {
      final viewingFocusedCustom = _isTimersScreenMounted &&
          _activeTimersTabSegment == 1 &&
          _focusedCustomTimerId != null &&
          tickingCustom.any((t) => t.id == _focusedCustomTimerId);
      if (!viewingFocusedCustom) {
        return true;
      }
    }
    return false;
  }

  // Pomodoro Getters
  FocusPhase get pomodoroPhase => _pomodoroPhase;
  int get pomodoroCycle => _pomodoroCycle;
  int get pomodoroSessionsPerRound => _pomodoroSessionsPerRound;
  int get pomodoroWorkMinutes => _pomodoroWorkDurationSeconds ~/ 60;
  int get pomodoroShortBreakMinutes => _pomodoroShortBreakSeconds ~/ 60;
  int get pomodoroLongBreakMinutes => _pomodoroLongBreakSeconds ~/ 60;
  int get pomodoroRemainingSeconds => _pomodoroRemainingSeconds;
  bool get isPomodoroRunning => _isPomodoroRunning;
  bool get isPomodoroPaused => _isPomodoroPaused;
  bool get autoStartNextCycle => _autoStartNextCycle;
  bool get silentCountdownNotification => _silentCountdownNotification;
  String get pomodoroTaskLabel => _pomodoroTaskLabel;
  AmbientSoundType get selectedAmbientSound => _selectedAmbientSound;
  double get ambientVolume => _ambientVolume;
  AmbientSoundService get ambientSoundService => _ambientSoundService;

  int get pomodoroTotalSeconds {
    switch (_pomodoroPhase) {
      case FocusPhase.work:
        return _pomodoroWorkDurationSeconds;
      case FocusPhase.shortBreak:
        return _pomodoroShortBreakSeconds;
      case FocusPhase.longBreak:
        return _pomodoroLongBreakSeconds;
    }
  }

  double get pomodoroProgress {
    if (pomodoroTotalSeconds <= 0) return 0.0;
    return (_pomodoroRemainingSeconds / pomodoroTotalSeconds).clamp(0.0, 1.0);
  }

  String formattedPomodoroRemaining() {
    final m = _pomodoroRemainingSeconds ~/ 60;
    final s = _pomodoroRemainingSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  // History & Metrics Getters
  List<FocusSessionLog> get focusLogs => List.unmodifiable(_focusLogs);

  int get todayFocusMinutes {
    final now = DateTime.now();
    return _focusLogs
        .where((l) =>
            l.phase == FocusPhase.work &&
            l.completedAt.year == now.year &&
            l.completedAt.month == now.month &&
            l.completedAt.day == now.day)
        .fold(0, (sum, item) => sum + item.durationMinutes);
  }

  int get todayCompletedPomodoros {
    final now = DateTime.now();
    return _focusLogs
        .where((l) =>
            l.phase == FocusPhase.work &&
            l.completedAt.year == now.year &&
            l.completedAt.month == now.month &&
            l.completedAt.day == now.day)
        .length;
  }

  int get totalCompletedPomodoros {
    return _focusLogs.where((l) => l.phase == FocusPhase.work).length;
  }

  int get totalFocusMinutes {
    return _focusLogs
        .where((l) => l.phase == FocusPhase.work)
        .fold(0, (sum, item) => sum + item.durationMinutes);
  }

  /// Updates screen foreground state for the floating mini-timer pill.
  void updateTimersScreenVisibility({
    required bool isMounted,
    int? tabSegment,
  }) {
    final nextTab = tabSegment ?? _activeTimersTabSegment;
    if (_isTimersScreenMounted == isMounted &&
        _activeTimersTabSegment == nextTab) {
      return;
    }
    _isTimersScreenMounted = isMounted;
    _activeTimersTabSegment = nextTab;
    notifyListeners();
  }

  void focusCustomTimer(String? timerId) {
    if (_focusedCustomTimerId == timerId) return;
    _focusedCustomTimerId = timerId;
    notifyListeners();
  }

  /// Hides the floating timer chip for the current timer run without pausing
  /// or stopping any running countdown. Resets automatically on the next new
  /// timer start (or once no timer remains active).
  void dismissFloatingTimerChipForRun() {
    if (_chipDismissedForCurrentRun) return;
    _chipDismissedForCurrentRun = true;
    notifyListeners();
  }

  /// Excludes the floating timer chip while an excluded full-screen route
  /// (e.g., `SplashScreen`, `MentalWellnessScreen`, `SerenBreathingScreen`)
  /// is active.
  void registerOverlayExclusion(Object token) {
    if (!_overlayExclusionTokens.add(token)) return;
    _notifyListenersSafely();
  }

  void unregisterOverlayExclusion(Object token) {
    if (!_overlayExclusionTokens.remove(token)) return;
    _notifyListenersSafely();
  }

  void _notifyListenersSafely() {
    if (_disposed) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) notifyListeners();
      });
      return;
    }
    notifyListeners();
  }

  void _resetChipDismissalIfIdle() {
    final hasAnyActive =
        (_isPomodoroRunning && !_isPomodoroPaused) ||
        activeTickingTimers.isNotEmpty;
    if (!hasAnyActive) {
      _chipDismissedForCurrentRun = false;
    }
  }

  // --- Initial Loading & Persistence ---

  void _loadPomodoroSettings() {
    try {
      final raw = _storageService.prefs.getString(_keyPomodoroSettings);
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final workM = (map['workMinutes'] as num?)?.toInt();
      final shortM = (map['shortBreakMinutes'] as num?)?.toInt();
      final longM = (map['longBreakMinutes'] as num?)?.toInt();
      final sessions = (map['sessionsPerRound'] as num?)?.toInt();
      if (workM != null && workM > 0) _pomodoroWorkDurationSeconds = workM * 60;
      if (shortM != null && shortM > 0) {
        _pomodoroShortBreakSeconds = shortM * 60;
      }
      if (longM != null && longM > 0) _pomodoroLongBreakSeconds = longM * 60;
      if (sessions != null && sessions >= 2 && sessions <= 8) {
        _pomodoroSessionsPerRound = sessions;
      }
      _autoStartNextCycle = map['autoStartNextCycle'] as bool? ?? false;
      _silentCountdownNotification =
          map['silentCountdownNotification'] as bool? ?? true;
    } catch (_) {}
  }

  Future<void> _savePomodoroSettings() async {
    try {
      await _storageService.prefs.setString(
        _keyPomodoroSettings,
        jsonEncode({
          'workMinutes': pomodoroWorkMinutes,
          'shortBreakMinutes': pomodoroShortBreakMinutes,
          'longBreakMinutes': pomodoroLongBreakMinutes,
          'sessionsPerRound': _pomodoroSessionsPerRound,
          'autoStartNextCycle': _autoStartNextCycle,
          'silentCountdownNotification': _silentCountdownNotification,
        }),
      );
    } catch (_) {}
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
    final payload = response.payload ?? '';
    String? timerId;
    if (payload.startsWith('timer|')) {
      timerId = payload.substring('timer|'.length);
    } else if (payload.startsWith('timer_ring|')) {
      timerId = payload.substring('timer_ring|'.length);
    } else if (_ringingTimer != null) {
      timerId = _ringingTimer!.id;
    }
    if (timerId == null || timerId.isEmpty) return;

    if (actionId == NotificationService.actionTimerPauseResume) {
      final t = _findTimer(timerId);
      if (t != null && t.isRunning) {
        if (t.isPaused) {
          unawaited(resumeTimer(timerId));
        } else {
          unawaited(pauseTimer(timerId));
        }
      }
    } else if (actionId == NotificationService.actionTimerAdd1m) {
      unawaited(addOneMinuteToTimer(timerId));
    } else if (actionId == NotificationService.actionTimerStop) {
      if (_ringingTimer?.id == timerId) {
        unawaited(stopRingingTimer(timerId));
      } else {
        unawaited(resetTimer(timerId));
      }
    }
  }

  void _onNativeEvent(Map<String, dynamic> event) {
    final kind = event['event'] as String?;
    final id = event['id'] as String? ?? '';
    if (kind == 'pomodoroAction') {
      final act = event['action'] as String? ?? '';
      if (act == 'togglePause') {
        if (_isPomodoroRunning) {
          unawaited(_isPomodoroPaused ? resumePomodoro() : pausePomodoro());
        }
      } else if (act == 'skip') {
        unawaited(skipPomodoroPhase());
      } else if (act == 'stop') {
        unawaited(resetPomodoro());
      }
      return;
    }
    if (kind == 'timerRinging') {
      final matched = _findTimer(id) ?? _timers.firstOrNull;
      if (matched != null) {
        unawaited(triggerRingingTimer(matched));
      }
    } else if (kind == 'timerAction' && id.isNotEmpty) {
      final act = event['action'] as String? ?? '';
      if (act == 'add1m') {
        unawaited(addOneMinuteToTimer(id));
      } else if (act == 'stop') {
        if (_ringingTimer?.id == id) {
          unawaited(stopRingingTimer(id));
        } else {
          unawaited(resetTimer(id));
        }
      } else if (act == 'togglePause') {
        final t = _findTimer(id);
        if (t != null && t.isRunning) {
          unawaited(t.isPaused ? resumeTimer(id) : pauseTimer(id));
        }
      }
    }
  }

  CountdownTimer? _findTimer(String id) {
    for (final t in _timers) {
      if (t.id == id) return t;
    }
    return null;
  }

  void _loadTimers() {
    _timers = _storageService.loadTimers();
    if (_timers.isEmpty) {
      _timers = [
        CountdownTimer(
          id: const Uuid().v4(),
          label: 'Pomodoro Sprint',
          totalSeconds: 25 * 60,
          remainingSeconds: 25 * 60,
        ),
        CountdownTimer(
          id: const Uuid().v4(),
          label: 'French Press Coffee',
          totalSeconds: 4 * 60,
          remainingSeconds: 4 * 60,
        ),
        CountdownTimer(
          id: const Uuid().v4(),
          label: 'Power Nap',
          totalSeconds: 20 * 60,
          remainingSeconds: 20 * 60,
        ),
      ];
      _save();
    }
  }

  void _loadFocusLogs() {
    _focusLogs = _storageService.loadFocusLogs();
  }

  Future<void> _save() async {
    await _storageService.saveTimers(_timers);
    notifyListeners();
  }

  // --- Unified 1-Second Ticker ---

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      bool stateChanged = false;

      // 1. Tick Countdown Timers
      for (int i = 0; i < _timers.length; i++) {
        final t = _timers[i];
        if (t.isRunning && !t.isPaused) {
          final nextRem = t.remainingSeconds - 1;

          if (nextRem <= 0) {
            _timers[i] = t.copyWith(
              remainingSeconds: 0,
              isRunning: false,
              isPaused: false,
            );
            stateChanged = true;
            _onTimerFinished(_timers[i]);
          } else {
            _timers[i] = t.copyWith(remainingSeconds: nextRem);
            stateChanged = true;
            unawaited(
              _syncCustomTimerBackgroundState(
                _timers[i],
                rescheduleAlarm: false,
              ),
            );
          }
        }
      }

      // 2. Tick Pomodoro Focus Timer
      if (_isPomodoroRunning && !_isPomodoroPaused) {
        if (_pomodoroRemainingSeconds > 0) {
          _pomodoroRemainingSeconds--;
          stateChanged = true;
          if (_pomodoroRemainingSeconds <= 0) {
            _onPomodoroPhaseFinished();
          } else {
            unawaited(_syncPomodoroOngoingNotification());
          }
        }
      }

      if (stateChanged) {
        notifyListeners();
      }
    });
  }

  void _onTimerFinished(CountdownTimer timer) {
    unawaited(_notificationService.cancelCustomTimerOngoingNotification(timer.id));
    unawaited(WidgetSyncService.instance.cancelNativeTimerClock(timer.id));
    unawaited(triggerRingingTimer(timer));
  }

  /// Triggers the full-screen bedside timer alert & audio chime.
  Future<void> triggerRingingTimer(CountdownTimer timer) async {
    final alreadyRingingSame = _ringingTimer?.id == timer.id;
    _ringingTimer = timer;
    if (_focusedCustomTimerId == timer.id) {
      _focusedCustomTimerId = null;
    }
    _resetChipDismissalIfIdle();
    notifyListeners();

    await WidgetSyncService.instance.setAlarmLockScreenMode(true);
    if (!alreadyRingingSame) {
      await _audioService.startAlarm(
        soundId: 'bell_chime',
        targetVolume: 0.85,
        gradualVolume: false,
        gradualDurationSeconds: 10,
      );
    }

    final l10n = AppLocalizations.current;
    await _notificationService.showTimerEndAlertNotification(
      timerId: timer.id,
      title: l10n.tr('timer_done', {'timer_label': timer.label}),
      body: l10n.tr(
        'your_countdown_of_is_complete',
        {'timer_formattedTotal': timer.formattedTotal()},
      ),
      add1mLabel: l10n.tr('roo_timer_add_1m'),
      stopLabel: l10n.tr('roo_timer_stop'),
    );
  }

  /// Stops the ringing Custom Timer alert and resets the timer back to totalSeconds.
  Future<void> stopRingingTimer([String? timerId]) async {
    final targetId = timerId ?? _ringingTimer?.id;
    if (targetId != null) {
      final idx = _timers.indexWhere((t) => t.id == targetId);
      if (idx != -1) {
        final t = _timers[idx];
        _timers[idx] = t.copyWith(
          remainingSeconds: t.totalSeconds,
          isRunning: false,
          isPaused: false,
        );
        await _storageService.saveTimers(_timers);
      }
      await _notificationService.cancelTimerEndAlertNotification(targetId);
      await WidgetSyncService.instance
          .cancelNativeRingingNotification(timerId: targetId);
      await WidgetSyncService.instance.cancelNativeTimerClock(targetId);
    }
    await _audioService.stop();
    await WidgetSyncService.instance.setAlarmLockScreenMode(false);
    _ringingTimer = null;
    _resetChipDismissalIfIdle();
    notifyListeners();
  }

  bool get _useNativeOngoingNotifications =>
      WidgetSyncService.instance.supportsNativeOngoingNotifications;

  Future<void> _cancelPomodoroOngoingNotifications() async {
    await WidgetSyncService.instance.cancelNativePomodoroOngoingNotification();
    await _notificationService.cancelPomodoroOngoingNotification();
  }

  Future<void> _syncPomodoroOngoingNotification() async {
    if (!_silentCountdownNotification || !_isPomodoroRunning) {
      await _cancelPomodoroOngoingNotifications();
      return;
    }
    final l10n = AppLocalizations.current;
    final totalSecs = pomodoroTotalSeconds;
    final elapsedSecs =
        (totalSecs - _pomodoroRemainingSeconds).clamp(0, totalSecs);
    final endAt = _isPomodoroPaused
        ? null
        : DateTime.now().add(Duration(seconds: _pomodoroRemainingSeconds));
    final title = _pomodoroPhase == FocusPhase.work
        ? l10n.tr('roo_pomodoro_notif_focusing', {'task': _pomodoroTaskLabel})
        : l10n.tr('roo_pomodoro_notif_break');
    final body = _isPomodoroPaused
        ? '${formattedPomodoroRemaining()} · ${l10n.tr('paused')}'
        : '${formattedPomodoroRemaining()} · $_pomodoroCycle/$_pomodoroSessionsPerRound';

    if (_useNativeOngoingNotifications) {
      await WidgetSyncService.instance.showNativePomodoroOngoingNotification(
        title: title,
        body: body,
        isPaused: _isPomodoroPaused,
        endAt: endAt,
        totalSeconds: totalSecs,
        elapsedSeconds: elapsedSecs,
        pauseResumeLabel:
            _isPomodoroPaused ? l10n.tr('resume') : l10n.tr('pause'),
        skipLabel: l10n.tr('skip'),
        stopLabel: l10n.tr('roo_timer_stop'),
      );
      return;
    }

    if (_isPomodoroPaused || endAt == null) {
      await _notificationService.cancelPomodoroOngoingNotification();
      return;
    }
    await _notificationService.showPomodoroOngoingNotification(
      title: title,
      body: body,
      endAt: endAt,
    );
  }

  Future<void> _syncCustomTimerBackgroundState(
    CountdownTimer timer, {
    bool rescheduleAlarm = true,
  }) async {
    final l10n = AppLocalizations.current;
    if (!timer.isRunning) {
      await WidgetSyncService.instance
          .cancelNativeCustomTimerOngoingNotification(timer.id);
      await _notificationService.cancelCustomTimerOngoingNotification(timer.id);
      if (rescheduleAlarm) {
        await WidgetSyncService.instance.cancelNativeTimerClock(timer.id);
      }
      return;
    }

    final endAt = timer.isPaused
        ? null
        : DateTime.now().add(Duration(seconds: timer.remainingSeconds));
    if (rescheduleAlarm) {
      if (endAt != null) {
        await WidgetSyncService.instance.scheduleNativeTimerClock(
          id: timer.id,
          triggerAt: endAt,
          title: l10n.tr('timer_done', {'timer_label': timer.label}),
          body: l10n.tr(
            'your_countdown_of_is_complete',
            {'timer_formattedTotal': timer.formattedTotal()},
          ),
          add1mLabel: l10n.tr('roo_timer_add_1m'),
          stopLabel: l10n.tr('roo_timer_stop'),
        );
      } else {
        await WidgetSyncService.instance.cancelNativeTimerClock(timer.id);
      }
    }

    final body = timer.isPaused
        ? '${timer.formattedRemaining()} · ${l10n.tr('paused')}'
        : timer.formattedRemaining();
    final pauseResumeLabel =
        timer.isPaused ? l10n.tr('resume') : l10n.tr('pause');
    final add1mLabel = l10n.tr('roo_timer_add_1m');
    final stopLabel = l10n.tr('roo_timer_stop');

    if (_useNativeOngoingNotifications) {
      final elapsedSecs =
          (timer.totalSeconds - timer.remainingSeconds).clamp(0, timer.totalSeconds);
      await WidgetSyncService.instance.showNativeCustomTimerOngoingNotification(
        timerId: timer.id,
        title: timer.label,
        body: body,
        isPaused: timer.isPaused,
        endAt: endAt,
        totalSeconds: timer.totalSeconds,
        elapsedSeconds: elapsedSecs,
        pauseResumeLabel: pauseResumeLabel,
        add1mLabel: add1mLabel,
        stopLabel: stopLabel,
      );
      return;
    }

    await _notificationService.showCustomTimerOngoingNotification(
      timerId: timer.id,
      title: timer.label,
      body: body,
      isPaused: timer.isPaused,
      endAt: endAt,
      pauseResumeLabel: pauseResumeLabel,
      add1mLabel: add1mLabel,
      stopLabel: stopLabel,
    );
  }

  Future<void> _onPomodoroPhaseFinished() async {
    _audioService.previewTone('bell_chime', 1.0);
    await _ambientSoundService.stop();
    await _cancelPomodoroOngoingNotifications();
    final l10n = AppLocalizations.current;

    if (_pomodoroPhase == FocusPhase.work) {
      final durationMins = _pomodoroWorkDurationSeconds ~/ 60;
      final log = FocusSessionLog(
        id: const Uuid().v4(),
        taskLabel: _pomodoroTaskLabel,
        durationMinutes: durationMins,
        phase: FocusPhase.work,
        completedAt: DateTime.now(),
        ambientSoundUsed: _selectedAmbientSound != AmbientSoundType.none
            ? _selectedAmbientSound.name
            : null,
      );
      _focusLogs.insert(0, log);
      await _storageService.saveFocusLogs(_focusLogs);

      _notificationService.showTimerCompleteNotification(
        id: 7771,
        title: l10n.tr('work_sprint_complete'),
        body: l10n.tr(
          'finished_min_of_take_a_well',
          {
            'durationMins': durationMins,
            '_pomodoroTaskLabel': _pomodoroTaskLabel,
          },
        ),
      );

      if (_pomodoroCycle >= _pomodoroSessionsPerRound) {
        _pomodoroPhase = FocusPhase.longBreak;
        _pomodoroRemainingSeconds = _pomodoroLongBreakSeconds;
        _pomodoroCycle = 1;
      } else {
        _pomodoroPhase = FocusPhase.shortBreak;
        _pomodoroRemainingSeconds = _pomodoroShortBreakSeconds;
      }
    } else {
      _notificationService.showTimerCompleteNotification(
        id: 7772,
        title: l10n.tr('break_finished'),
        body: l10n.tr(
          'ready_for_cycle_focus_session',
          {'_pomodoroCycle': _pomodoroCycle},
        ),
      );

      if (_pomodoroPhase == FocusPhase.shortBreak) {
        _pomodoroCycle++;
      }
      _pomodoroPhase = FocusPhase.work;
      _pomodoroRemainingSeconds = _pomodoroWorkDurationSeconds;
    }

    if (_autoStartNextCycle) {
      _isPomodoroRunning = true;
      _isPomodoroPaused = false;
      if (_pomodoroPhase == FocusPhase.work &&
          _selectedAmbientSound != AmbientSoundType.none) {
        await _ambientSoundService.play(
          _selectedAmbientSound,
          volume: _ambientVolume,
        );
      }
      await _syncPomodoroOngoingNotification();
    } else {
      _isPomodoroRunning = false;
      _isPomodoroPaused = false;
      _resetChipDismissalIfIdle();
    }

    await _focusLockCoordinator?.onPomodoroFocusPhaseChanged(
      phase: _pomodoroPhase.name,
      remaining: Duration(seconds: _pomodoroRemainingSeconds),
      isPaused: false,
    );
    if (_pomodoroPhase == FocusPhase.work && !_autoStartNextCycle) {
      await _focusLockCoordinator?.onPomodoroFocusEnded(
        reason: 'cycle_finished',
      );
    }
    notifyListeners();
  }

  // --- Pomodoro User Actions ---

  Future<void> startPomodoro() async {
    _chipDismissedForCurrentRun = false;
    _isPomodoroRunning = true;
    _isPomodoroPaused = false;
    if (_selectedAmbientSound != AmbientSoundType.none) {
      await _ambientSoundService.play(
        _selectedAmbientSound,
        volume: _ambientVolume,
      );
    }
    await _focusLockCoordinator?.onPomodoroFocusStarted(
      taskLabel: _pomodoroTaskLabel,
      phase: _pomodoroPhase.name,
      remaining: Duration(seconds: _pomodoroRemainingSeconds),
    );
    await _syncPomodoroOngoingNotification();
    notifyListeners();
  }

  Future<void> pausePomodoro() async {
    _isPomodoroPaused = true;
    await _ambientSoundService.pause();
    await _focusLockCoordinator?.onPomodoroFocusPaused();
    await _syncPomodoroOngoingNotification();
    notifyListeners();
  }

  Future<void> resumePomodoro() async {
    _isPomodoroPaused = false;
    if (_selectedAmbientSound != AmbientSoundType.none) {
      await _ambientSoundService.resume();
    }
    await _focusLockCoordinator?.onPomodoroFocusResumed(
      remaining: Duration(seconds: _pomodoroRemainingSeconds),
    );
    await _syncPomodoroOngoingNotification();
    notifyListeners();
  }

  Future<void> resetPomodoro() async {
    _isPomodoroRunning = false;
    _isPomodoroPaused = false;
    _pomodoroRemainingSeconds = pomodoroTotalSeconds;
    _resetChipDismissalIfIdle();
    await _ambientSoundService.stop();
    await _cancelPomodoroOngoingNotifications();
    await _focusLockCoordinator?.onPomodoroFocusEnded(reason: 'reset');
    notifyListeners();
  }

  Future<void> skipPomodoroPhase() async {
    await _ambientSoundService.stop();
    await _cancelPomodoroOngoingNotifications();
    if (_pomodoroPhase == FocusPhase.work) {
      if (_pomodoroCycle >= _pomodoroSessionsPerRound) {
        _pomodoroPhase = FocusPhase.longBreak;
        _pomodoroRemainingSeconds = _pomodoroLongBreakSeconds;
        _pomodoroCycle = 1;
      } else {
        _pomodoroPhase = FocusPhase.shortBreak;
        _pomodoroRemainingSeconds = _pomodoroShortBreakSeconds;
      }
    } else {
      if (_pomodoroPhase == FocusPhase.shortBreak) {
        _pomodoroCycle++;
      }
      _pomodoroPhase = FocusPhase.work;
      _pomodoroRemainingSeconds = _pomodoroWorkDurationSeconds;
    }
    _isPomodoroRunning = false;
    _isPomodoroPaused = false;
    _resetChipDismissalIfIdle();
    await _focusLockCoordinator?.onPomodoroFocusEnded(reason: 'phase_skipped');
    notifyListeners();
  }

  void setPomodoroTaskLabel(String label) {
    _pomodoroTaskLabel = label.trim().isEmpty ? 'Focus Sprint' : label.trim();
    if (_isPomodoroRunning && !_isPomodoroPaused) {
      unawaited(_syncPomodoroOngoingNotification());
    }
    notifyListeners();
  }

  Future<void> setAmbientSound(AmbientSoundType type) async {
    _selectedAmbientSound = type;
    if (_isPomodoroRunning && !_isPomodoroPaused) {
      await _ambientSoundService.play(type, volume: _ambientVolume);
    }
    notifyListeners();
  }

  Future<void> setAmbientVolume(double volume) async {
    _ambientVolume = volume.clamp(0.0, 1.0);
    await _ambientSoundService.setVolume(_ambientVolume);
    notifyListeners();
  }

  Future<void> setCustomPomodoroDurations({
    int? workMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? sessionsPerRound,
  }) async {
    if (workMinutes != null && workMinutes > 0) {
      _pomodoroWorkDurationSeconds = workMinutes * 60;
    }
    if (shortBreakMinutes != null && shortBreakMinutes > 0) {
      _pomodoroShortBreakSeconds = shortBreakMinutes * 60;
    }
    if (longBreakMinutes != null && longBreakMinutes > 0) {
      _pomodoroLongBreakSeconds = longBreakMinutes * 60;
    }
    if (sessionsPerRound != null &&
        sessionsPerRound >= 2 &&
        sessionsPerRound <= 8) {
      _pomodoroSessionsPerRound = sessionsPerRound;
      if (_pomodoroCycle > _pomodoroSessionsPerRound) {
        _pomodoroCycle = 1;
      }
    }

    if (!_isPomodoroRunning) {
      _pomodoroRemainingSeconds = pomodoroTotalSeconds;
    }
    await _savePomodoroSettings();
    notifyListeners();
  }

  Future<void> setAutoStartNextCycle(bool enabled) async {
    _autoStartNextCycle = enabled;
    await _savePomodoroSettings();
    notifyListeners();
  }

  Future<void> setSilentCountdownNotification(bool enabled) async {
    _silentCountdownNotification = enabled;
    await _savePomodoroSettings();
    await _syncPomodoroOngoingNotification();
    notifyListeners();
  }

  Future<void> deleteFocusLog(String id) async {
    _focusLogs.removeWhere((l) => l.id == id);
    await _storageService.saveFocusLogs(_focusLogs);
    notifyListeners();
  }

  Future<void> clearFocusLogs() async {
    _focusLogs.clear();
    await _storageService.saveFocusLogs(_focusLogs);
    notifyListeners();
  }

  Future<FocusSessionLog> recordFocusSessionLog(FocusSessionLog log) async {
    _focusLogs.insert(0, log);
    await _storageService.saveFocusLogs(_focusLogs);
    notifyListeners();
    return log;
  }

  Future<FocusSessionLog> recordPreFocusWarmup({
    required String warmupLabel,
    int durationMinutes = 3,
    bool startPomodoroSprint = false,
  }) async {
    final log = FocusSessionLog(
      id: const Uuid().v4(),
      taskLabel: warmupLabel.trim().isEmpty
          ? 'Brain Playground Warm-Up'
          : warmupLabel.trim(),
      durationMinutes: durationMinutes.clamp(1, 60),
      phase: FocusPhase.work,
      completedAt: DateTime.now(),
      ambientSoundUsed: _selectedAmbientSound != AmbientSoundType.none
          ? _selectedAmbientSound.name
          : null,
    );
    await recordFocusSessionLog(log);

    if (startPomodoroSprint) {
      _pomodoroPhase = FocusPhase.work;
      _pomodoroRemainingSeconds = _pomodoroWorkDurationSeconds;
      setPomodoroTaskLabel(log.taskLabel);
      await startPomodoro();
    }
    return log;
  }

  // --- Countdown Timers CRUD & Full-Screen Actions ---

  int indexOfTimer(String id) => _timers.indexWhere((t) => t.id == id);

  Future<CountdownTimer> addTimer(String label, int totalSeconds) async {
    final timer = CountdownTimer(
      id: const Uuid().v4(),
      label: label.isEmpty ? 'Timer' : label,
      totalSeconds: totalSeconds,
      remainingSeconds: totalSeconds,
    );
    _timers.add(timer);
    await _save();
    return timer;
  }

  /// Starts a preset timer immediately (reusing an idle matching preset if
  /// present) and focuses it into the Full-Screen Active Timer View.
  Future<CountdownTimer> quickStartPresetTimer(
    String label,
    int totalSeconds,
  ) async {
    _chipDismissedForCurrentRun = false;
    final existingIdx = _timers.indexWhere(
      (t) =>
          !t.isRunning &&
          t.totalSeconds == totalSeconds &&
          t.label.toLowerCase() == label.toLowerCase(),
    );
    CountdownTimer target;
    if (existingIdx != -1) {
      target = _timers[existingIdx].copyWith(
        remainingSeconds: totalSeconds,
        isRunning: true,
        isPaused: false,
        startedAt: DateTime.now(),
      );
      _timers[existingIdx] = target;
      _focusedCustomTimerId = target.id;
      await _save();
      await _syncCustomTimerBackgroundState(target);
      return target;
    }

    target = CountdownTimer(
      id: const Uuid().v4(),
      label: label,
      totalSeconds: totalSeconds,
      remainingSeconds: totalSeconds,
      isRunning: true,
      isPaused: false,
      startedAt: DateTime.now(),
    );
    _timers.insert(0, target);
    _focusedCustomTimerId = target.id;
    await _save();
    await _syncCustomTimerBackgroundState(target);
    return target;
  }

  Future<void> restoreTimer(CountdownTimer snapshot, {int? index}) async {
    final existingIdx = _timers.indexWhere((t) => t.id == snapshot.id);
    if (existingIdx != -1) {
      _timers[existingIdx] = snapshot;
    } else if (index != null && index >= 0 && index <= _timers.length) {
      _timers.insert(index, snapshot);
    } else {
      _timers.add(snapshot);
    }
    await _save();
  }

  Future<void> startTimer(String id, {bool openFullScreen = false}) async {
    final index = _timers.indexWhere((t) => t.id == id);
    if (index != -1) {
      _chipDismissedForCurrentRun = false;
      final updated = _timers[index].copyWith(
        isRunning: true,
        isPaused: false,
        startedAt: DateTime.now(),
      );
      _timers[index] = updated;
      if (openFullScreen) {
        _focusedCustomTimerId = id;
      }
      await _save();
      await _syncCustomTimerBackgroundState(updated);
    }
  }

  Future<void> pauseTimer(String id) async {
    final index = _timers.indexWhere((t) => t.id == id);
    if (index != -1) {
      final updated = _timers[index].copyWith(
        isRunning: true,
        isPaused: true,
      );
      _timers[index] = updated;
      _resetChipDismissalIfIdle();
      await _save();
      await _syncCustomTimerBackgroundState(updated);
    }
  }

  Future<void> resumeTimer(String id) async {
    final index = _timers.indexWhere((t) => t.id == id);
    if (index != -1) {
      final updated = _timers[index].copyWith(
        isRunning: true,
        isPaused: false,
      );
      _timers[index] = updated;
      _resetChipDismissalIfIdle();
      await _save();
      await _syncCustomTimerBackgroundState(updated);
    }
  }

  /// Adds +1 minute (`60s`) to a running OR ringing Custom Timer.
  Future<void> addOneMinuteToTimer(String id) async {
    final wasRinging = _ringingTimer?.id == id;
    if (wasRinging) {
      _chipDismissedForCurrentRun = false;
      await _audioService.stop();
      await _notificationService.cancelTimerEndAlertNotification(id);
      await WidgetSyncService.instance
          .cancelNativeRingingNotification(timerId: id);
      await WidgetSyncService.instance.setAlarmLockScreenMode(false);
      _ringingTimer = null;
    }

    final index = _timers.indexWhere((t) => t.id == id);
    if (index != -1) {
      final t = _timers[index];
      final nextRem = (wasRinging ? 0 : t.remainingSeconds) + 60;
      final nextTotal =
          nextRem > t.totalSeconds ? nextRem : t.totalSeconds;
      final updated = t.copyWith(
        totalSeconds: nextTotal,
        remainingSeconds: nextRem,
        isRunning: true,
        isPaused: false,
        startedAt: DateTime.now(),
      );
      _timers[index] = updated;
      _resetChipDismissalIfIdle();
      await _save();
      await _syncCustomTimerBackgroundState(updated);
    } else {
      notifyListeners();
    }
  }

  Future<void> resetTimer(String id) async {
    final index = _timers.indexWhere((t) => t.id == id);
    if (index != -1) {
      final t = _timers[index];
      final updated = t.copyWith(
        remainingSeconds: t.totalSeconds,
        isRunning: false,
        isPaused: false,
      );
      _timers[index] = updated;
      _resetChipDismissalIfIdle();
      await _save();
      await _syncCustomTimerBackgroundState(updated);
    }
  }

  Future<void> deleteTimer(String id) async {
    if (_focusedCustomTimerId == id) {
      _focusedCustomTimerId = null;
    }
    _timers.removeWhere((t) => t.id == id);
    _resetChipDismissalIfIdle();
    await WidgetSyncService.instance
        .cancelNativeCustomTimerOngoingNotification(id);
    await _notificationService.cancelCustomTimerOngoingNotification(id);
    await WidgetSyncService.instance.cancelNativeTimerClock(id);
    await _save();
  }

  @override
  void notifyListeners() {
    if (!_disposed) {
      super.notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _notifActionSub?.cancel();
    _nativeEventSub?.cancel();
    _ambientSoundService.dispose();
    super.dispose();
  }
}
