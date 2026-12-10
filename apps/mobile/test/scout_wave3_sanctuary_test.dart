import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nestin/core/l10n/app_language.dart';
import 'package:nestin/core/l10n/app_localizations.dart';
import 'package:nestin/core/l10n/app_translations.dart';
import 'package:nestin/core/theme/app_theme.dart';
import 'package:nestin/data/models/before_you_go.dart';
import 'package:nestin/data/models/location_reminder.dart';
import 'package:nestin/data/services/device_control_service.dart';
import 'package:nestin/data/services/geofencing_service.dart';
import 'package:nestin/data/services/notification_service.dart';
import 'package:nestin/data/services/oem_hardening_service.dart';
import 'package:nestin/data/services/storage_service.dart';
import 'package:nestin/data/services/weather_service.dart';
import 'package:nestin/providers/alarm_provider.dart';
import 'package:nestin/providers/automation_provider.dart';
import 'package:nestin/providers/before_you_go_provider.dart';
import 'package:nestin/providers/calendar_provider.dart';
import 'package:nestin/providers/device_control_provider.dart';
import 'package:nestin/providers/geofence_provider.dart';
import 'package:nestin/providers/oem_hardening_provider.dart';
import 'package:nestin/providers/settings_provider.dart';
import 'package:nestin/providers/timer_provider.dart';
import 'package:nestin/data/services/audio_service.dart';
import 'package:nestin/ui/screens/automation/automation_hub_screen.dart';
import 'package:nestin/ui/screens/scout/before_you_go_screen.dart';
import 'package:nestin/ui/screens/scout/departure_check_in_screen.dart';
import 'package:nestin/ui/screens/scout/location_reminders_screen.dart';
import 'package:nestin/ui/screens/scout/phone_modes_screen.dart';
import 'package:nestin/ui/screens/settings/permission_center_screen.dart';
import 'package:nestin/ui/widgets/before_you_go_sheet.dart';
import 'package:nestin/ui/widgets/location_reminders_sheet.dart';
import 'package:nestin/ui/widgets/nestin_root_overlay.dart';
import 'package:nestin/ui/widgets/oem_hardening_sheet.dart';

class _Wave3TestEnv {
  final StorageService storage;
  final NotificationService notifications;
  final SettingsProvider settings;
  final BeforeYouGoProvider byg;
  final GeofenceProvider geofence;
  final DeviceControlProvider deviceControl;
  final AutomationProvider automation;
  final OemHardeningProvider oem;
  final CalendarProvider calendar;
  final AlarmProvider alarm;
  final TimerProvider timer;

  _Wave3TestEnv({
    required this.storage,
    required this.notifications,
    required this.settings,
    required this.byg,
    required this.geofence,
    required this.deviceControl,
    required this.automation,
    required this.oem,
    required this.calendar,
    required this.alarm,
    required this.timer,
  });

  static Future<_Wave3TestEnv> create({
    AppLanguage language = AppLanguage.en,
    LocalWeatherScenario scenario = LocalWeatherScenario.rainyShowers,
  }) async {
    SharedPreferences.setMockInitialValues({});
    await AppLocalizations.ensureDateFormatting();
    final storage = await StorageService.init();
    final settings = SettingsProvider(storage);
    await settings.setLanguage(language);
    final notifications = NotificationService();
    final audio = AudioService();
    final weather = LocalWeatherService(initialScenario: scenario);
    final byg = BeforeYouGoProvider(
      storage,
      notifications,
      weatherService: weather,
      enableForegroundWatcher: false,
    );
    await byg.refreshWeatherPrompts();
    final geofence = GeofenceProvider(
      storage,
      notifications,
      geofencingService: MockGeofencingService(
        permissionState: LocationPermissionState.alwaysGranted,
      ),
      autoInitializeNative: false,
    );
    await geofence.refreshPermissionState();
    final dc = DeviceControlProvider(
      storage,
      service: MockDeviceControlService(
        systemState: const DeviceSystemState(
          dndFilter: 1,
          brightnessRaw: 180,
          screenTimeoutMs: 60000,
          hasDndAccess: true,
          canWriteSettings: true,
        ),
      ),
      autoRefresh: false,
    );
    await dc.refreshAll();
    final automation = AutomationProvider(storage, dc);
    final oem = OemHardeningProvider(
      storage,
      MockOemHardeningService(
        manufacturer: 'Xiaomi',
        brand: 'POCO',
        model: 'F4 GT',
        isIgnoringBatteryOptimizations: false,
        isKeepAliveRunning: false,
      ),
    );
    return _Wave3TestEnv(
      storage: storage,
      notifications: notifications,
      settings: settings,
      byg: byg,
      geofence: geofence,
      deviceControl: dc,
      automation: automation,
      oem: oem,
      calendar: CalendarProvider(storage),
      alarm: AlarmProvider(storage, audio, notifications),
      timer: TimerProvider(storage, notifications, audio),
    );
  }

  Widget wrap(Widget child, {ThemeMode themeMode = ThemeMode.light}) {
    return MultiProvider(
      providers: [
        Provider<StorageService>.value(value: storage),
        Provider<NotificationService>.value(value: notifications),
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ChangeNotifierProvider<BeforeYouGoProvider>.value(value: byg),
        ChangeNotifierProvider<GeofenceProvider>.value(value: geofence),
        ChangeNotifierProvider<DeviceControlProvider>.value(
          value: deviceControl,
        ),
        ChangeNotifierProvider<AutomationProvider>.value(value: automation),
        ChangeNotifierProvider<OemHardeningProvider>.value(value: oem),
        ChangeNotifierProvider<CalendarProvider>.value(value: calendar),
        ChangeNotifierProvider<AlarmProvider>.value(value: alarm),
        ChangeNotifierProvider<TimerProvider>.value(value: timer),
      ],
      child: MaterialApp(
        locale: settings.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        home: child,
      ),
    );
  }

  void dispose() {
    byg.dispose();
    geofence.dispose();
    automation.dispose();
    oem.dispose();
    calendar.dispose();
    alarm.dispose();
    timer.dispose();
    deviceControl.dispose();
    settings.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('dexterous.com/flutter/local_notifications'),
    (_) async => true,
  );

  tearDown(() {
    AppLocalizations.currentLanguage = AppLanguage.en;
  });

  group('Wave 3 Scout — BeforeYouGoScreen & Full-Screen Check-In', () {
    test('DepartureHeadsUpStyle persists cleanly in JSON with backward-compatible default', () {
      final legacy = DepartureEvent.fromJson({
        'id': 'dep_legacy',
        'title': 'Legacy Trip',
        'presetId': DeparturePreset.everydayPresetId,
        'hour': 8,
        'minute': 30,
      });
      expect(legacy.headsUpStyle, DepartureHeadsUpStyle.banner);

      final now = DateTime(2026, 12, 8, 7, 0);
      final fullScreen = DepartureEvent(
        id: 'dep_fs',
        title: 'Morning Flight',
        presetId: DeparturePreset.travelPresetId,
        hour: 9,
        minute: 0,
        headsUpStyle: DepartureHeadsUpStyle.fullScreenCheckIn,
        createdAt: now,
        updatedAt: now,
      );
      final restored = DepartureEvent.fromJson(fullScreen.toJson());
      expect(restored.headsUpStyle, DepartureHeadsUpStyle.fullScreenCheckIn);
    });

    testWidgets(
      'BeforeYouGoScreen & BeforeYouGoSheet render cleanly at 360dp Light/Dark EN/ID with zero overflow',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        for (final lang in [AppLanguage.en, AppLanguage.id]) {
          for (final mode in [ThemeMode.light, ThemeMode.dark]) {
            final env = await _Wave3TestEnv.create(language: lang);
            await tester.pumpWidget(
              env.wrap(const BeforeYouGoSheet(), themeMode: mode),
            );
            await tester.pumpAndSettle();

            expect(find.byType(BeforeYouGoScreen), findsOneWidget);
            expect(find.byType(ReorderableListView), findsOneWidget);
            expect(find.byKey(const Key('byg_hero_card')), findsOneWidget);
            expect(tester.takeException(), isNull);

            // Tap cycle weather button & verify scenario changes cleanly
            await tester.tap(find.byKey(const Key('byg_cycle_weather_btn')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            await tester.pumpWidget(const SizedBox.shrink());
            env.dispose();
          }
        }
      },
    );

    testWidgets(
      'Opt-in Full-Screen Check-In triggers inside NestinRootOverlay and completes All Ready / Snooze 5m',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final env = await _Wave3TestEnv.create();
        final now = DateTime(2026, 12, 8, 7, 45);
        final ev = await env.byg.addDepartureEvent(
          title: 'Studio Commute',
          presetId: DeparturePreset.everydayPresetId,
          hour: 8,
          minute: 0,
          recurrence: DepartureRecurrenceType.daily,
          leadMinutes: 15,
          headsUpStyle: DepartureHeadsUpStyle.fullScreenCheckIn,
        );

        await tester.pumpWidget(
          env.wrap(
            const NestinRootOverlay(
              child: Scaffold(body: SizedBox.shrink()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          env.byg.checkForegroundFullScreenDepartures(nowOverride: now),
          isTrue,
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('nestin_root_departure_checkin_overlay')),
          findsOneWidget,
        );
        expect(find.byType(DepartureCheckInScreen), findsOneWidget);
        expect(find.text('Studio Commute'), findsOneWidget);
        expect(find.text('08:00'), findsOneWidget);

        // Tap Snooze 5m
        await tester.tap(find.byKey(const Key('departure_checkin_snooze_btn')));
        await tester.pumpAndSettle();
        expect(find.byType(DepartureCheckInScreen), findsNothing);
        expect(env.byg.snoozeForEvent(ev.id), isNotNull);

        // Re-present manually and tap All Ready
        env.byg.presentDepartureCheckIn(ev.id);
        await tester.pumpAndSettle();
        expect(find.byType(DepartureCheckInScreen), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('departure_checkin_all_ready_btn')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(DepartureCheckInScreen), findsNothing);
        expect(
          env.byg.findPresetById(DeparturePreset.everydayPresetId)!.allChecked,
          isTrue,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );
  });

  group('Wave 3 Scout — LocationRemindersScreen & Emoji-Free Wrapped Editors', () {
    testWidgets(
      'LocationRemindersScreen renders zero stock emojis, single-row filters, and wrapped chips at 360dp',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        for (final mode in [ThemeMode.light, ThemeMode.dark]) {
          final env = await _Wave3TestEnv.create();
          await tester.pumpWidget(
            env.wrap(const LocationRemindersSheet(), themeMode: mode),
          );
          await tester.pumpAndSettle();

          expect(find.byType(LocationRemindersScreen), findsOneWidget);
          expect(find.byKey(const Key('loc_rem_filter_row')), findsOneWidget);

          // Verify zero stock OS emojis appear anywhere in rendered text
          const bannedEmojis = ['🏠', '🛒', '📥', '📤', '🔄', '📍', '🗝️'];
          final texts = tester
              .widgetList<Text>(find.byType(Text))
              .map((t) => t.data ?? '');
          for (final emoji in bannedEmojis) {
            expect(texts.any((s) => s.contains(emoji)), isFalse);
          }

          // Open Add Place sheet & verify Wrap layout (no right-edge clipping)
          await tester.ensureVisible(find.byKey(const Key('loc_add_place_pill')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('loc_add_place_pill')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('loc_place_category_wrap')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(find.text('Cancel'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();

          // Open New Reminder sheet via top-right + button & expand More options
          await tester.tap(find.byKey(const Key('loc_rem_header_add_btn')));
          await tester.pumpAndSettle();
          await tester.ensureVisible(
            find.byKey(const Key('loc_rem_more_options_btn')),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('loc_rem_more_options_btn')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('loc_rem_category_wrap')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(find.text('Cancel'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();

          await tester.pumpWidget(const SizedBox.shrink());
          env.dispose();
        }
      },
    );
  });

  group('Wave 3 Scout — PhoneModes, AutomationHub, PermissionCenter & Backup', () {
    testWidgets(
      'PhoneModesScreen highlights active mode in Hero card and restores settings cleanly at 360dp',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final env = await _Wave3TestEnv.create();
        await env.deviceControl.activatePhoneMode('mode_sleep');

        for (final mode in [ThemeMode.light, ThemeMode.dark]) {
          await tester.pumpWidget(
            env.wrap(const PhoneModesScreen(), themeMode: mode),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const Key('phone_modes_active_hero')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('phone_modes_perched_scout')),
            findsOneWidget,
          );
          expect(find.text('Restore Previous Settings'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        await tester.tap(find.byKey(const Key('phone_modes_restore_hero_btn')));
        await tester.pumpAndSettle();
        expect(env.deviceControl.activePhoneModeId, isNull);
        expect(
          find.byKey(const Key('phone_modes_active_hero')),
          findsNothing,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );

    testWidgets(
      'AutomationHubScreen renders When -> Then pills, summary strip, and localized compose sheet in ID',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final env = await _Wave3TestEnv.create(language: AppLanguage.id);
        await tester.pumpWidget(env.wrap(const AutomationHubScreen()));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('automation_summary_strip')), findsOneWidget);
        expect(find.textContaining('Saat '), findsWidgets);
        expect(find.textContaining('Maka '), findsWidgets);

        await tester.tap(find.byKey(const Key('automation_new_rule_pill')));
        await tester.pumpAndSettle();
        expect(find.text('Buat Aturan Otomasi Nestin'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );

    testWidgets(
      'PermissionCenterScreen, OemHardeningSheet, and Offline JSON Backup Export & Pre-Restore Preview work cleanly',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final env = await _Wave3TestEnv.create();
        await tester.pumpWidget(env.wrap(const PermissionCenterScreen()));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('perm_center_overview_card')),
          findsOneWidget,
        );

        // Scroll to Reliability & Offline Backup section
        await tester.scrollUntilVisible(
          find.byKey(const Key('perm_center_backup_card')),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        // Open OEM Hardening Sheet from PermissionCenter
        await tester.tap(find.byKey(const Key('perm_center_oem_guard_row')));
        await tester.pumpAndSettle();
        expect(find.byType(OemHardeningSheet), findsOneWidget);
        await tester.ensureVisible(find.text('Done & Verify Protection'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Done & Verify Protection'));
        await tester.pumpAndSettle();

        // Open Export sheet
        await tester.tap(find.byKey(const Key('perm_center_export_json_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('scout_backup_copy_btn')), findsOneWidget);
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();

        // Open Restore Preview sheet and test invalid -> valid JSON preview
        await tester.tap(find.byKey(const Key('perm_center_restore_json_btn')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('scout_backup_restore_input')),
          '{bad json',
        );
        await tester.tap(find.byKey(const Key('scout_backup_preview_btn')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Invalid Nestin backup JSON'),
          findsOneWidget,
        );

        final validJson = env.storage.exportFullBackupJson();
        await tester.enterText(
          find.byKey(const Key('scout_backup_restore_input')),
          validJson,
        );
        await tester.tap(find.byKey(const Key('scout_backup_preview_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('scout_backup_preview_card')), findsOneWidget);
        expect(find.text('Backup Ready to Restore'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('scout_backup_confirm_restore_btn')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );

    test('EN/ID localization parity across app_translations, app_en.arb, app_id.arb and zero .pick() in Wave 3 files', () {
      final enMap = kNestinTranslations['en']!;
      final idMap = kNestinTranslations['id']!;
      expect(enMap.keys.toSet(), equals(idMap.keys.toSet()));

      final enArb = jsonDecode(
        File('assets/l10n/app_en.arb').readAsStringSync(),
      ) as Map<String, dynamic>;
      final idArb = jsonDecode(
        File('assets/l10n/app_id.arb').readAsStringSync(),
      ) as Map<String, dynamic>;

      final enArbKeys = enArb.keys.where((k) => !k.startsWith('@')).toSet();
      final idArbKeys = idArb.keys.where((k) => !k.startsWith('@')).toSet();
      expect(enArbKeys, equals(idArbKeys));

      final wave3Files = [
        'lib/ui/screens/scout/scout_sanctuary_shared.dart',
        'lib/ui/screens/scout/before_you_go_screen.dart',
        'lib/ui/screens/scout/departure_check_in_screen.dart',
        'lib/ui/screens/scout/location_reminders_screen.dart',
        'lib/ui/screens/scout/phone_modes_screen.dart',
        'lib/ui/screens/automation/automation_hub_screen.dart',
        'lib/ui/screens/settings/permission_center_screen.dart',
        'lib/ui/widgets/oem_hardening_sheet.dart',
        'lib/ui/widgets/oem_warning_banner.dart',
        'lib/ui/widgets/before_you_go_sheet.dart',
        'lib/ui/widgets/location_reminders_sheet.dart',
      ];
      for (final path in wave3Files) {
        final content = File(path).readAsStringSync();
        expect(content.contains('.pick('), isFalse, reason: '$path used .pick(');
      }
    });
  });
}
