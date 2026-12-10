import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nestin/core/l10n/app_localizations.dart';
import 'package:nestin/core/theme/app_colors.dart';
import 'package:nestin/core/theme/app_theme.dart';
import 'package:nestin/data/models/alarm.dart';
import 'package:nestin/data/models/alarm_category.dart';
import 'package:nestin/data/models/alarm_schedule.dart';
import 'package:nestin/data/models/calendar_event.dart';
import 'package:nestin/data/models/challenge_profile.dart';
import 'package:nestin/data/models/countdown_timer.dart';
import 'package:nestin/data/services/ambient_sound_service.dart';
import 'package:nestin/data/services/audio_service.dart';
import 'package:nestin/data/services/notification_service.dart';
import 'package:nestin/data/services/storage_service.dart';
import 'package:nestin/data/services/widget_sync_service.dart';
import 'package:nestin/providers/alarm_provider.dart';
import 'package:nestin/providers/before_you_go_provider.dart';
import 'package:nestin/providers/calendar_provider.dart';
import 'package:nestin/providers/reminder_provider.dart';
import 'package:nestin/providers/routine_provider.dart';
import 'package:nestin/providers/settings_provider.dart';
import 'package:nestin/providers/sound_provider.dart';
import 'package:nestin/providers/task_provider.dart';
import 'package:nestin/providers/timer_provider.dart';
import 'package:nestin/ui/screens/alarms/alarm_edit_screen.dart';
import 'package:nestin/ui/screens/time/calendar_screen.dart';
import 'package:nestin/ui/screens/time/tasks_screen.dart';
import 'package:nestin/ui/widgets/nestin_root_overlay.dart';

class _SilentAudio implements AudioService {
  @override
  bool get isPlaying => false;
  @override
  double get currentVolume => 0.0;
  @override
  Future<void> startAlarm({
    required String soundId,
    String? customFilePath,
    required double targetVolume,
    required bool gradualVolume,
    required int gradualDurationSeconds,
  }) async {}
  @override
  Future<void> previewTone(
    String soundId,
    double volume, {
    String? customFilePath,
  }) async {}
  @override
  Future<void> stop() async {}
  @override
  void dispose() {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubAmbient implements AmbientSoundService {
  @override
  AmbientSoundType get currentType => AmbientSoundType.none;
  @override
  double get volume => 0.5;
  @override
  bool get isPlaying => false;
  @override
  Future<void> play(AmbientSoundType type, {double? volume}) async {}
  @override
  Future<void> setVolume(double vol) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> resume() async {}
  @override
  Future<void> dispose() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _NoopNotifications implements NotificationService {
  @override
  Stream<String> get payloadStream => const Stream<String>.empty();

  @override
  Stream<NotificationResponse> get actionResponseStream =>
      const Stream<NotificationResponse>.empty();

  @override
  Future<void> cancel(int id) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppLocalizations.ensureDateFormatting();
  });

  setUp(() {
    WidgetSyncService.instance.methodInvoker = (method, args) async {
      if (method == 'consumeInitialRingingLaunch') return null;
      return true;
    };
  });

  tearDown(() {
    WidgetSyncService.instance.methodInvoker = null;
  });

  test('Alive Open-Canvas Sanctuary tokens match updated global design spec', () {
    expect(AppColors.lightCanvas, const Color(0xFFF7F5F0));
    expect(AppColors.lightBg, const Color(0xFFF7F5F0));
    expect(AppColors.darkCanvas, const Color(0xFF161615));
    expect(AppColors.darkCard, const Color(0xFF222120));
    expect(AppColors.lightHairline, const Color(0x17232220));
    expect(AppColors.darkHairline, const Color(0x17F2EFEA));
    expect(AppColors.roo, const Color(0xFFC96A5B));
    expect(AppColors.rooLight, const Color(0xFFDA8577));
    expect(AppColors.semanticSage, const Color(0xFF558E72));
    expect(AppColors.semanticSageLight, const Color(0xFF76B094));
  });

  testWidgets(
      'NestinRootOverlay immediately covers pushed inner routes on ringingAlarm and ringingTimer and blocks back gesture',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);
    final notif = _NoopNotifications();
    final audio = _SilentAudio();
    final settings = SettingsProvider(storage);
    final alarms = AlarmProvider(storage, audio, notif);
    final timers = TimerProvider(storage, notif, audio, _StubAmbient());
    final rootNavKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: alarms),
          ChangeNotifierProvider.value(value: timers),
        ],
        child: MaterialApp(
          navigatorKey: rootNavKey,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          locale: settings.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) => NestinRootOverlay(
            rootNavigatorKey: rootNavKey,
            child: child!,
          ),
          home: Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(rootNavKey.currentContext!).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const Scaffold(
                        body: Center(child: Text('Deep Inner Route')),
                      ),
                    ),
                  );
                },
                child: const Text('Push Inner'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Push a deep inner route
    await tester.tap(find.text('Push Inner'));
    await tester.pumpAndSettle();
    expect(find.text('Deep Inner Route'), findsOneWidget);

    // Fire alarm while deep inner route is active -> root overlay covers everything
    final now = DateTime.now();
    final alarm = Alarm(
      id: 'overlay_alarm_1',
      title: 'Overlay Wake Check',
      hour: 7,
      minute: 15,
      category: AlarmCategory.fromType(AlarmCategoryType.wakeUp),
      schedule: AlarmSchedule.daily(),
      challengeInherited: false,
      challengeOverride: const WakeUpChallengeProfile(
        id: 'off',
        isEnabled: false,
      ),
      createdAt: now,
      updatedAt: now,
    );
    await alarms.addAlarm(alarm);
    await alarms.triggerAlarm(alarm);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const Key('nestin_root_ringing_overlay')), findsOneWidget);
    expect(find.text('Overlay Wake Check'), findsOneWidget);

    // Verify PopScope(canPop: false) guards ActiveAlarmScreen
    final popScope = tester.widget<PopScope<dynamic>>(
      find.descendant(
        of: find.byKey(const Key('nestin_root_ringing_overlay')),
        matching: find.byWidgetPredicate((w) => w is PopScope),
      ),
    );
    expect(popScope.canPop, isFalse);

    // Slide orb up -> dismisses cleanly
    await tester.drag(
      find.byKey(const Key('active_alarm_gesture_orb')),
      const Offset(0, -90),
    );
    await tester.pump();
    expect(alarms.ringingAlarm, isNull);

    // Fire custom timer completion -> ActiveTimerAlertScreen covers pushed route
    final timer = CountdownTimer(
      id: 'overlay_timer_1',
      label: 'Steep Green Tea',
      totalSeconds: 1,
      remainingSeconds: 1,
    );
    await timers.restoreTimer(timer);
    await timers.triggerRingingTimer(timer);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(timers.ringingTimer?.id, 'overlay_timer_1');
    expect(find.byKey(const Key('active_timer_alert_screen')), findsOneWidget);
    expect(find.text('Steep Green Tea'), findsOneWidget);

    // Slide orb up to stop timer alert
    await tester.drag(
      find.byKey(const Key('active_timer_gesture_orb')),
      const Offset(0, -90),
    );
    await tester.pump();
    expect(timers.ringingTimer, isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    alarms.dispose();
    timers.dispose();
  });

  testWidgets(
      'CalendarScreen tapping an event opens Edit Event sheet and updates title cleanly',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);
    final notif = _NoopNotifications();
    final settings = SettingsProvider(storage);
    final calendar = CalendarProvider(storage);
    final byg = BeforeYouGoProvider(storage, notif);
    final tasks = TaskProvider(storage);
    final routines = RoutineProvider(storage);
    final reminders = ReminderProvider(storage, notif);
    final sounds = SoundProvider(storage);
    final alarms = AlarmProvider(storage, _SilentAudio(), notif);

    final today = DateTime.now();
    await calendar.addEvent(
      CalendarEvent(
        id: 'edit_ev_1',
        title: 'Initial Standup',
        date: today,
        startTime: const TimeOfDay(hour: 10, minute: 0),
        category: AlarmCategory.fromType(AlarmCategoryType.work),
        createdAt: today,
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: calendar),
          ChangeNotifierProvider.value(value: byg),
          ChangeNotifierProvider.value(value: tasks),
          ChangeNotifierProvider.value(value: routines),
          ChangeNotifierProvider.value(value: reminders),
          ChangeNotifierProvider.value(value: sounds),
          ChangeNotifierProvider.value(value: alarms),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: settings.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const CalendarScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Initial Standup'), findsOneWidget);

    // Tap the event row -> opens Edit Event modal sheet
    await tester.tap(find.text('Initial Standup'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Event'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Updated Design Sync');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Updated Design Sync'), findsOneWidget);
    expect(
      calendar.events.firstWhere((e) => e.id == 'edit_ev_1').title,
      'Updated Design Sync',
    );

    // Smoke test RooTasksRoutinesScreen & zero-scroll AlarmEditScreen at 360dp
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: tasks),
          ChangeNotifierProvider.value(value: routines),
          ChangeNotifierProvider.value(value: sounds),
          ChangeNotifierProvider.value(value: alarms),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: settings.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const RooTasksRoutinesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tasks'), findsWidgets);
    expect(find.text('Routines'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: sounds),
          ChangeNotifierProvider.value(value: alarms),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: settings.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const AlarmEditScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Label'), findsOneWidget);
    expect(find.text('Sound'), findsOneWidget);
    expect(find.text('Snooze'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    alarms.dispose();
    byg.dispose();
  });
}
