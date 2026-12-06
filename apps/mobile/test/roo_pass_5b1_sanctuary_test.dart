import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nestin/core/l10n/app_language.dart';
import 'package:nestin/core/l10n/app_localizations.dart';
import 'package:nestin/core/l10n/app_translations.dart';
import 'package:nestin/core/theme/app_colors.dart';
import 'package:nestin/core/theme/app_theme.dart';
import 'package:nestin/data/models/alarm.dart';
import 'package:nestin/data/models/alarm_category.dart';
import 'package:nestin/data/models/alarm_schedule.dart';
import 'package:nestin/data/models/calendar_event.dart';
import 'package:nestin/data/models/challenge_profile.dart';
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
import 'package:nestin/ui/screens/alarms/active_alarm_screen.dart';
import 'package:nestin/ui/screens/alarms/alarm_edit_screen.dart';
import 'package:nestin/ui/screens/alarms/alarms_list_screen.dart';
import 'package:nestin/ui/screens/alarms/sound_picker_sheet.dart';
import 'package:nestin/ui/screens/challenges/challenge_modal_dialog.dart';
import 'package:nestin/ui/screens/reminders/reminders_list_screen.dart';
import 'package:nestin/ui/screens/time/calendar_screen.dart';
import 'package:nestin/ui/screens/time/routines_screen.dart';
import 'package:nestin/ui/screens/time/tasks_screen.dart';

class _SilentAudioService implements AudioService {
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

class _NoopNotificationService implements NotificationService {
  @override
  Stream<NotificationResponse> get actionResponseStream =>
      const Stream<NotificationResponse>.empty();

  @override
  Future<void> scheduleAlarmNotification({
    required int id,
    String? alarmId,
    required String title,
    required String body,
    required DateTime scheduledDate,
    bool hasChallenge = false,
    bool canSnooze = true,
    int snoozeMinutes = 5,
    String? snoozeLabel,
    String? dismissLabel,
    String? solveLabel,
  }) async {}

  @override
  Future<void> showAlarmNotification({
    required int id,
    String? alarmId,
    required String title,
    required String body,
    bool hasChallenge = false,
    bool canSnooze = true,
    int snoozeMinutes = 5,
    String? snoozeLabel,
    String? dismissLabel,
    String? solveLabel,
  }) async {}

  @override
  Future<void> cancel(int id) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _RooTestEnv {
  final StorageService storage;
  final SettingsProvider settings;
  final AlarmProvider alarms;
  final SoundProvider sounds;
  final TaskProvider tasks;
  final ReminderProvider reminders;
  final RoutineProvider routines;
  final CalendarProvider calendar;
  final BeforeYouGoProvider byg;

  _RooTestEnv({
    required this.storage,
    required this.settings,
    required this.alarms,
    required this.sounds,
    required this.tasks,
    required this.reminders,
    required this.routines,
    required this.calendar,
    required this.byg,
  });

  static Future<_RooTestEnv> create({
    ThemeMode themeMode = ThemeMode.light,
    AppLanguage language = AppLanguage.en,
  }) async {
    SharedPreferences.setMockInitialValues({});
    await AppLocalizations.ensureDateFormatting();
    final storage = await StorageService.init();
    final settings = SettingsProvider(storage);
    await settings.setThemeMode(themeMode);
    await settings.setLanguage(language);
    final notif = _NoopNotificationService();
    return _RooTestEnv(
      storage: storage,
      settings: settings,
      alarms: AlarmProvider(storage, _SilentAudioService(), notif),
      sounds: SoundProvider(storage),
      tasks: TaskProvider(storage),
      reminders: ReminderProvider(storage, notif),
      routines: RoutineProvider(storage),
      calendar: CalendarProvider(storage),
      byg: BeforeYouGoProvider(storage, notif),
    );
  }

  void dispose() {
    alarms.dispose();
    byg.dispose();
  }

  Widget wrap(Widget home, {EdgeInsets viewInsets = EdgeInsets.zero}) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: alarms),
        ChangeNotifierProvider.value(value: sounds),
        ChangeNotifierProvider.value(value: tasks),
        ChangeNotifierProvider.value(value: reminders),
        ChangeNotifierProvider.value(value: routines),
        ChangeNotifierProvider.value(value: calendar),
        ChangeNotifierProvider.value(value: byg),
      ],
      child: Consumer<SettingsProvider>(
        builder: (_, s, _) => MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: s.themeMode,
          locale: s.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(viewInsets: viewInsets),
              child: child!,
            );
          },
          home: home,
        ),
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Pass 5B-1 roo_p5_* keys maintain 100% EN/ID parity across Dart map and ARBs', () {
    final enMap = kNestinTranslations['en']!;
    final idMap = kNestinTranslations['id']!;
    final arbEn = jsonDecode(File('assets/l10n/app_en.arb').readAsStringSync())
        as Map<String, dynamic>;
    final arbId = jsonDecode(File('assets/l10n/app_id.arb').readAsStringSync())
        as Map<String, dynamic>;

    final rooKeys =
        enMap.keys.where((k) => k.startsWith('roo_p5_')).toList();
    expect(rooKeys.length, greaterThanOrEqualTo(100));

    for (final key in rooKeys) {
      expect(idMap.containsKey(key), isTrue, reason: 'Missing ID key: $key');
      expect(arbEn.containsKey(key), isTrue, reason: 'Missing EN ARB: $key');
      expect(arbId.containsKey(key), isTrue, reason: 'Missing ID ARB: $key');
      expect(enMap[key]!.trim().isNotEmpty, isTrue);
      expect(idMap[key]!.trim().isNotEmpty, isTrue);
    }
  });

  testWidgets(
    'ActiveAlarmScreen scopes lock-screen wake strictly, renders bedside dark #121110, Seren caption pill & Shrinking Snooze at 360dp',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final lockCalls = <bool>[];
      WidgetSyncService.instance.methodInvoker = (method, args) async {
        if (method == 'setAlarmLockScreenMode') {
          final map = args as Map<dynamic, dynamic>;
          lockCalls.add(map['enabled'] as bool);
        }
        return true;
      };
      addTearDown(() {
        WidgetSyncService.instance.methodInvoker = null;
      });

      final env = await _RooTestEnv.create(themeMode: ThemeMode.light);
      final now = DateTime(2026, 11, 29, 6, 0);
      final alarm = Alarm(
        id: 'bedside_1',
        title: 'Sunrise Sanctuary',
        hour: 6,
        minute: 0,
        snoozeMinutes: 10,
        maxSnoozeCount: 3,
        snoozeCount: 1,
        shrinkingSnoozeEnabled: true,
        serenAwakeningHandoff:
            SerenAwakeningHandoffMode.peacefulMorningSoundscape,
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

      await tester.pumpWidget(env.wrap(ActiveAlarmScreen(alarm: alarm)));
      await tester.pump(const Duration(milliseconds: 100));

      expect(lockCalls, [true]);

      final scaffold = tester.widget<Scaffold>(
        find.byKey(const Key('active_alarm_screen')),
      );
      expect(scaffold.backgroundColor, AppColors.bedsideBg);
      expect(
        find.byKey(const Key('active_alarm_seren_caption_pill')),
        findsOneWidget,
      );
      // Shrinking snooze: snoozeCount=1 of base 10 -> next is 5m on Gesture Orb side cues
      expect(find.text('← Snooze 5m'), findsOneWidget);
      expect(find.text('Snooze 5m →'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Unmount ActiveAlarmScreen -> clears lock-screen flag back to false
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(lockCalls.last, isFalse);
      env.dispose();
    },
  );

  testWidgets(
    'Typing, Math & Memory Challenges render cleanly on #1E1D1B bedside surface with zero overflow under open keyboard at 360x640dp',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final env = await _RooTestEnv.create(themeMode: ThemeMode.dark);

      for (final type in ChallengeType.values) {
        await tester.pumpWidget(
          env.wrap(
            Scaffold(
              body: ChallengeModalDialog(
                challenge: WakeUpChallengeProfile(
                  id: 'c_${type.name}',
                  isEnabled: true,
                  type: type,
                  difficulty: ChallengeDifficulty.easy,
                  questionsCount: 2,
                ),
                onDismissAlarm: () {},
                onSnooze: () {},
              ),
            ),
            viewInsets: type == ChallengeType.typing
                ? const EdgeInsets.only(bottom: 260)
                : EdgeInsets.zero,
          ),
        );
        await tester.pump(const Duration(seconds: 4));
        expect(tester.takeException(), isNull, reason: 'Overflow in $type');
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 4));
      env.dispose();
    },
  );

  testWidgets(
    'AlarmsList, AlarmEdit, SoundPicker, Tasks, Reminders, Routines & Calendar render cleanly in Light/Dark & EN/ID at 360dp',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
        for (final lang in const [AppLanguage.en, AppLanguage.id]) {
          final env = await _RooTestEnv.create(
            themeMode: mode,
            language: lang,
          );
          final now = DateTime.now();
          await env.calendar.addEvent(
            CalendarEvent(
              id: 'ev_${mode.name}_${lang.code}',
              title: 'Morning Review',
              date: now,
              startTime: const TimeOfDay(hour: 9, minute: 30),
              hasReminder: true,
              beforeYouGoPresetId: 'everyday',
              departureLeadMinutes: 15,
              category: AlarmCategory.fromType(AlarmCategoryType.work),
              createdAt: now,
            ),
          );

          final screens = <Widget>[
            const AlarmsListScreen(),
            const AlarmEditScreen(),
            const Scaffold(
              body: SoundPickerSheet(currentSoundId: 'rooster_dawn'),
            ),
            const TasksScreen(),
            const RemindersListScreen(),
            const RoutinesScreen(),
            const CalendarScreen(),
          ];

          for (final screen in screens) {
            await tester.pumpWidget(env.wrap(screen));
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '${screen.runtimeType} failed in $mode / ${lang.code}',
            );
          }
          await tester.pumpWidget(const SizedBox.shrink());
          env.dispose();
        }
      }
    },
  );
}
