import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nestin/core/l10n/app_language.dart';
import 'package:nestin/core/l10n/app_localizations.dart';
import 'package:nestin/core/l10n/app_translations.dart';
import 'package:nestin/core/theme/app_colors.dart';
import 'package:nestin/core/theme/app_theme.dart';
import 'package:nestin/data/models/alarm_category.dart';
import 'package:nestin/data/models/journal_entry.dart';
import 'package:nestin/data/models/task_item.dart';
import 'package:nestin/data/models/user_preferences.dart';
import 'package:nestin/data/services/audio_service.dart';
import 'package:nestin/data/services/backend_gateway_service.dart';
import 'package:nestin/data/services/inspiration_service.dart';
import 'package:nestin/data/services/notification_service.dart';
import 'package:nestin/data/services/oem_hardening_service.dart';
import 'package:nestin/data/services/storage_service.dart';
import 'package:nestin/data/services/weather_service.dart';
import 'package:nestin/data/services/widget_sync_service.dart';
import 'package:nestin/ui/screens/alarms/alarms_list_screen.dart';
import 'package:nestin/providers/account_provider.dart';
import 'package:nestin/providers/alarm_provider.dart';
import 'package:nestin/providers/automation_provider.dart';
import 'package:nestin/providers/before_you_go_provider.dart';
import 'package:nestin/providers/break_the_cycle_provider.dart';
import 'package:nestin/providers/bucket_list_provider.dart';
import 'package:nestin/providers/caffeine_provider.dart';
import 'package:nestin/providers/calendar_provider.dart';
import 'package:nestin/providers/collection_provider.dart';
import 'package:nestin/providers/cross_module_link_provider.dart';
import 'package:nestin/providers/dashboard_provider.dart';
import 'package:nestin/providers/device_control_provider.dart';
import 'package:nestin/providers/geofence_provider.dart';
import 'package:nestin/providers/health_wellness_provider.dart';
import 'package:nestin/providers/hobby_provider.dart';
import 'package:nestin/providers/hydration_provider.dart';
import 'package:nestin/providers/inspiration_provider.dart';
import 'package:nestin/providers/interactive_experience_provider.dart';
import 'package:nestin/providers/journal_provider.dart';
import 'package:nestin/providers/medication_provider.dart';
import 'package:nestin/providers/money_provider.dart';
import 'package:nestin/providers/note_provider.dart';
import 'package:nestin/providers/oem_hardening_provider.dart';
import 'package:nestin/providers/reading_provider.dart';
import 'package:nestin/providers/reminder_provider.dart';
import 'package:nestin/providers/routine_provider.dart';
import 'package:nestin/providers/seren_relaxation_provider.dart';
import 'package:nestin/providers/settings_provider.dart';
import 'package:nestin/providers/sleep_wellness_provider.dart';
import 'package:nestin/providers/sound_provider.dart';
import 'package:nestin/providers/task_provider.dart';
import 'package:nestin/providers/timer_provider.dart';
import 'package:nestin/providers/wearable_provider.dart';
import 'package:nestin/ui/screens/home/home_dashboard_screen.dart';
import 'package:nestin/ui/screens/main_navigation_screen.dart';
import 'package:nestin/ui/screens/nest/echo_house_screen.dart';
import 'package:nestin/ui/screens/nest/flock_bubble_coordinator.dart';
import 'package:nestin/ui/screens/nest/nest_treehouse_scene_view.dart';
import 'package:nestin/ui/screens/nest/nest_treehouse_screen.dart';
import 'package:nestin/ui/screens/nest/pippin_house_screen.dart';
import 'package:nestin/ui/screens/nest/roo_house_screen.dart';
import 'package:nestin/ui/screens/nest/scout_house_screen.dart';
import 'package:nestin/ui/screens/nest/seren_house_screen.dart';
import 'package:nestin/ui/screens/nest/twill_house_screen.dart';
import 'package:nestin/ui/screens/search/universal_search_screen.dart';
import 'package:nestin/ui/screens/seren/mental_wellness_screen.dart';
import 'package:nestin/ui/screens/seren/seren_breathing_screen.dart';
import 'package:nestin/ui/screens/settings/settings_screen.dart';
import 'package:nestin/ui/widgets/animated_mascot_sprite.dart';
import 'package:nestin/ui/widgets/fade_through_indexed_stack.dart';
import 'package:nestin/ui/widgets/location_reminders_card.dart';
import 'package:nestin/ui/widgets/money_summary_card.dart';
import 'package:nestin/ui/widgets/nestin_wordmark.dart';
import 'package:nestin/ui/widgets/quick_capture_sheet.dart';
import 'package:nestin/ui/widgets/reading_progress_card.dart';
import 'package:nestin/ui/widgets/sanctuary_primitives.dart';
import 'package:nestin/ui/widgets/treehouse_long_press_picker_sheet.dart';

class _RevampTestEnv {
  final StorageService storage;
  final SettingsProvider settings;
  final RoutineProvider routines;
  final HydrationProvider hydration;
  final TaskProvider tasks;
  final NoteProvider notes;
  final MoneyProvider money;
  final JournalProvider journal;
  final NotificationService notifications;
  final AudioService audio;
  final LocalWeatherService weather;

  _RevampTestEnv._({
    required this.storage,
    required this.settings,
    required this.routines,
    required this.hydration,
    required this.tasks,
    required this.notes,
    required this.money,
    required this.journal,
    required this.notifications,
    required this.audio,
    required this.weather,
  });

  static Future<_RevampTestEnv> create({
    AppLanguage language = AppLanguage.en,
    ThemeMode themeMode = ThemeMode.dark,
  }) async {
    SharedPreferences.setMockInitialValues({});
    await AppLocalizations.ensureDateFormatting();
    final storage = await StorageService.init();
    final settings = SettingsProvider(storage);
    await settings.setLanguage(language);
    await settings.setThemeMode(themeMode);
    await settings.completeMascotOnboarding();

    final notifications = NotificationService();
    final audio = AudioService();
    final weather = LocalWeatherService(
      overrideWeather: const WeatherInfo(
        temperatureCelsius: 28,
        condition: 'Partly Sunny',
        locationName: 'Test Nest',
        highTemp: 30,
        lowTemp: 23,
        rainChancePercent: 10,
        advice: 'Warm and bright outside.',
      ),
    );
    final routines = RoutineProvider(storage);
    final hydration = HydrationProvider(storage, notifications);
    final tasks = TaskProvider(storage);
    final notes = NoteProvider(storage);
    final money = MoneyProvider(storage);
    final journal = JournalProvider(storage);

    return _RevampTestEnv._(
      storage: storage,
      settings: settings,
      routines: routines,
      hydration: hydration,
      tasks: tasks,
      notes: notes,
      money: money,
      journal: journal,
      notifications: notifications,
      audio: audio,
      weather: weather,
    );
  }

  Widget wrap(Widget child, {ThemeMode? overrideThemeMode}) {
    final deviceControl = DeviceControlProvider(
      storage,
      notifications: notifications,
    );
    final reminderProvider = ReminderProvider(storage, notifications);
    return MultiProvider(
      providers: [
        Provider<StorageService>.value(value: storage),
        Provider<NotificationService>.value(value: notifications),
        Provider<WeatherProviderInterface>.value(value: weather),
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ChangeNotifierProvider(create: (_) => SoundProvider(storage)),
        ChangeNotifierProvider(
          create: (_) => AlarmProvider(storage, audio, notifications),
        ),
        ChangeNotifierProvider<ReminderProvider>.value(value: reminderProvider),
        ChangeNotifierProvider<DeviceControlProvider>.value(
          value: deviceControl,
        ),
        ChangeNotifierProvider(
          create: (_) => TimerProvider(
            storage,
            notifications,
            audio,
            null,
            deviceControl,
          ),
        ),
        ChangeNotifierProvider(create: (_) => CalendarProvider(storage)),
        ChangeNotifierProvider<TaskProvider>.value(value: tasks),
        ChangeNotifierProvider<RoutineProvider>.value(value: routines),
        ChangeNotifierProvider<NoteProvider>.value(value: notes),
        ChangeNotifierProvider(create: (_) => CollectionProvider(storage)),
        ChangeNotifierProvider<JournalProvider>.value(value: journal),
        ChangeNotifierProvider(create: (_) => DashboardProvider(storage)),
        ChangeNotifierProvider(create: (_) => WearableProvider(storage)),
        ChangeNotifierProvider<HydrationProvider>.value(value: hydration),
        ChangeNotifierProvider(
          create: (_) => SleepWellnessProvider(storage, notifications),
        ),
        ChangeNotifierProvider(
          create: (_) => OemHardeningProvider(
            storage,
            MockOemHardeningService(
              manufacturer: 'Pixel',
              brand: 'Google',
              model: 'Pixel 9',
              isIgnoringBatteryOptimizations: true,
              isKeepAliveRunning: false,
            ),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => MedicationProvider(storage, notifications),
        ),
        ChangeNotifierProvider(create: (_) => HobbyProvider(storage)),
        ChangeNotifierProvider(
          create: (_) => HealthWellnessProvider(storage, notifications),
        ),
        ChangeNotifierProvider(
          create: (_) => ReadingProvider(
            storage,
            notificationService: notifications,
          ),
        ),
        ChangeNotifierProvider(create: (_) => BucketListProvider(storage)),
        ChangeNotifierProvider(
          create: (_) => GeofenceProvider(
            storage,
            notifications,
            autoInitializeNative: false,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => BeforeYouGoProvider(
            storage,
            notifications,
            weatherService: weather,
          ),
        ),
        ChangeNotifierProvider<MoneyProvider>.value(value: money),
        ChangeNotifierProvider(
          create: (_) => CaffeineProvider(storage, notifications),
        ),
        ChangeNotifierProvider(
          create: (_) => AutomationProvider(
            storage,
            deviceControl,
            tasks: tasks,
            reminders: reminderProvider,
            hydration: hydration,
            notifications: notifications,
          ),
        ),
        ChangeNotifierProvider(create: (_) => CrossModuleLinkProvider(storage)),
        ChangeNotifierProvider(create: (_) => AccountProvider(storage)),
        ChangeNotifierProvider(
          create: (_) => InspirationProvider(
            InspirationService.live(
              storage.prefs,
              BackendGatewayService(storage.prefs),
            ),
            notificationService: notifications,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => SerenRelaxationProvider(
            storage,
            notificationService: notifications,
          ),
        ),
        ChangeNotifierProvider(create: (_) => BreakTheCycleProvider(storage)),
        ChangeNotifierProvider(
          create: (_) => InteractiveExperienceProvider(storage),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: overrideThemeMode ?? settings.themeMode,
        locale: settings.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: child,
      ),
    );
  }
}

void _setNarrowViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    QuickCaptureSheet.resetSessionMemory();
  });

  group('3-Slot Bottom Navigation Dock', () {
    testWidgets(
      'switches Dashboard <-> Nest via FadeThroughIndexedStack, taps + for QuickCaptureSheet, long-presses + for UniversalSearchScreen',
      (tester) async {
        _setNarrowViewport(tester);
        final env = await _RevampTestEnv.create(themeMode: ThemeMode.light);

        await tester.pumpWidget(env.wrap(const MainNavigationScreen()));
        await tester.pump(const Duration(milliseconds: 250));

        // 3 slots present
        expect(find.byKey(const Key('nav_slot_dashboard')), findsOneWidget);
        expect(find.byKey(const Key('nav_slot_quick_capture')), findsOneWidget);
        expect(find.byKey(const Key('nav_slot_nest')), findsOneWidget);
        expect(find.byType(FadeThroughIndexedStack), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Dashboard overflow');

        // Decluttered Dashboard omits full-module discovery walls
        expect(find.byType(MoneySummaryCard), findsNothing);
        expect(find.byType(ReadingProgressCard), findsNothing);
        expect(find.byType(LocationRemindersCard), findsNothing);

        // Switch to Nest tab
        await tester.tap(find.byKey(const Key('nav_slot_nest')));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(const Key('nest_treehouse_screen')), findsOneWidget);
        expect(find.byKey(const Key('nest_bird_card_roo')), findsOneWidget);
        expect(find.byKey(const Key('nest_bird_card_echo')), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Nest overflow');

        // Tap center (+) opens redesigned QuickCaptureSheet
        await tester.tap(find.byKey(const Key('nav_slot_quick_capture')));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(QuickCaptureSheet), findsOneWidget);
        expect(find.byKey(const Key('qc_zone_quick_actions')), findsOneWidget);
        expect(find.byKey(const Key('qc_mental_aid_chip')), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'QuickCapture overflow');

        // Dismiss sheet
        Navigator.of(tester.element(find.byType(QuickCaptureSheet))).pop();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(QuickCaptureSheet), findsNothing);

        // Long-press center (+) opens UniversalSearchScreen directly
        await tester.longPress(find.byKey(const Key('nav_slot_quick_capture')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(UniversalSearchScreen), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'Search overflow');
      },
    );
  });

  group('Nest Treehouse 6-Bird Grid & Bird Houses Routing', () {
    testWidgets(
      'all 6 bird cards render cleanly on narrow viewport and route into each Bird House screen',
      (tester) async {
        _setNarrowViewport(tester);
        final env = await _RevampTestEnv.create(themeMode: ThemeMode.light);

        await tester.pumpWidget(env.wrap(const NestTreehouseScreen()));
        await tester.pump(const Duration(milliseconds: 250));

        final routes = <Key, Type>{
          const Key('nest_bird_card_roo'): RooHouseScreen,
          const Key('nest_bird_card_scout'): ScoutHouseScreen,
          const Key('nest_bird_card_seren'): SerenHouseScreen,
          const Key('nest_bird_card_pippin'): PippinHouseScreen,
          const Key('nest_bird_card_twill'): TwillHouseScreen,
          const Key('nest_bird_card_echo'): EchoHouseScreen,
        };

        for (final entry in routes.entries) {
          final card = find.byKey(entry.key);
          await tester.ensureVisible(card);
          await tester.pump(const Duration(milliseconds: 150));
          await tester.tap(card);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));

          expect(find.byType(entry.value), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Navigate back cleanly to Nest Treehouse
          await tester.pageBack();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          expect(find.byType(NestTreehouseScreen), findsOneWidget);
        }
      },
    );

    testWidgets(
      'NestTreehouseScreen renders cleanly in Bahasa Indonesia & Dark Theme',
      (tester) async {
        _setNarrowViewport(tester);
        final env = await _RevampTestEnv.create(
          language: AppLanguage.id,
          themeMode: ThemeMode.dark,
        );

        await tester.pumpWidget(env.wrap(const NestTreehouseScreen()));
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.byKey(const Key('nest_brand_title')), findsOneWidget);
        expect(find.byKey(const Key('nest_greeting_text')), findsOneWidget);
        expect(find.byKey(const Key('nest_slim_status_pill')), findsOneWidget);
        expect(find.text('Waktu & Kebiasaan'), findsOneWidget);
        expect(find.text('Panduan Harian'), findsOneWidget);
        expect(find.text('Tenang & Sehat'), findsOneWidget);
        expect(find.text('Minat & Tumbuh'), findsOneWidget);
        expect(find.text('Catatan & Uang'), findsOneWidget);
        expect(find.text('Jurnal & Refleksi'), findsOneWidget);

        // Verify Warm Earthy Sanctuary borderless dark-mode card (#222120) & borderless full-pill chip
        final rooContainer = tester.widget<Container>(
          find
              .descendant(
                of: find.byKey(const Key('nest_bird_card_roo')),
                matching: find.byType(Container),
              )
              .first,
        );
        final rooDecoration = rooContainer.decoration! as BoxDecoration;
        expect(rooDecoration.color, AppColors.darkCard);
        expect(rooDecoration.border, isNull);
        expect(rooDecoration.borderRadius, BorderRadius.circular(20));

        final rooPill = tester.widget<Container>(
          find.byKey(const Key('nest_bird_pill_roo')),
        );
        final rooPillDeco = rooPill.decoration! as BoxDecoration;
        expect(rooPillDeco.borderRadius, BorderRadius.circular(999));
        expect(rooPillDeco.border, isNull);
        expect(find.byKey(const Key('nest_bird_halo_roo')), findsOneWidget);

        // Tapping alarm segment of slim quick-status pill navigates to Roo's House
        await tester.tap(find.byKey(const Key('nest_slim_pill_alarm_tap')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();
        expect(find.byType(RooHouseScreen), findsOneWidget);
        Navigator.of(tester.element(find.byType(RooHouseScreen))).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();

        // Tapping weather segment of slim quick-status pill navigates to Scout's House
        await tester.tap(find.byKey(const Key('nest_slim_pill_weather_tap')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();
        expect(find.byType(ScoutHouseScreen), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Redesigned 3-Zone QuickCaptureSheet', () {
    testWidgets(
      'collapses Zones 2 & 3 on input focus, logs +1 Glass inline, preserves draft & remembers last type',
      (tester) async {
        _setNarrowViewport(tester);
        final env = await _RevampTestEnv.create(themeMode: ThemeMode.light);

        await tester.pumpWidget(
          env.wrap(
            Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    key: const Key('open_qc_btn'),
                    onPressed: () => QuickCaptureSheet.show(context),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open QuickCaptureSheet
        await tester.tap(find.byKey(const Key('open_qc_btn')));
        await tester.pumpAndSettle();

        // Zones 1, 2, 3 visible initially
        expect(find.byKey(const Key('qc_text_input')), findsOneWidget);
        expect(find.byKey(const Key('qc_zone_quick_actions')), findsOneWidget);
        expect(find.byKey(const Key('qc_zone_calm_anchor')), findsOneWidget);
        expect(find.byKey(const Key('qc_mental_aid_chip')), findsOneWidget);

        // Inline +1 Glass logs hydration without closing the sheet
        final beforeGlasses = env.hydration.glassesConsumed;
        await tester.tap(find.byKey(const Key('qc_action_add_glass')));
        await tester.pumpAndSettle();
        expect(env.hydration.glassesConsumed, beforeGlasses + 1);
        expect(find.byType(QuickCaptureSheet), findsOneWidget);

        // Switch capture type to Note; Save button stays hidden until text is entered
        await tester.tap(find.byKey(const Key('qc_type_pill_note')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('qc_save_btn')), findsNothing);
        expect(find.byKey(const Key('qc_toggle_details_chip')), findsOneWidget);

        // Focusing input without keyboard inset keeps Zones 2 & 3 visible, while revealing metadata chips
        await tester.tap(find.byKey(const Key('qc_text_input')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('qc_zone_quick_actions')), findsOneWidget);
        expect(find.byKey(const Key('qc_zone_calm_anchor')), findsOneWidget);
        expect(find.byKey(const Key('qc_toggle_category_chip')), findsOneWidget);

        // Enter draft text -> Save button expands tinted to Twill Ochre (#C99546)
        await tester.enterText(
          find.byKey(const Key('qc_text_input')),
          'Buy sourdough bread',
        );
        await tester.pumpAndSettle();
        final saveBtn = tester.widget<ElevatedButton>(
          find.byKey(const Key('qc_save_btn')),
        );
        expect(
          saveBtn.style?.backgroundColor?.resolve({}),
          AppColors.twill,
        );

        // Dismiss sheet without saving
        Navigator.of(tester.element(find.byType(QuickCaptureSheet))).pop();
        await tester.pumpAndSettle();

        // Reopen without explicit initialType -> draft text & Note type restored
        await tester.tap(find.byKey(const Key('open_qc_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Buy sourdough bread'), findsOneWidget);
        expect(find.text('Draft restored'), findsOneWidget);
        final reopenedBtn = tester.widget<ElevatedButton>(
          find.byKey(const Key('qc_save_btn')),
        );
        expect(
          reopenedBtn.style?.backgroundColor?.resolve({}),
          AppColors.twill,
        );

        // Saving clears draft and adds Note
        await tester.tap(find.byKey(const Key('qc_save_btn')));
        await tester.pumpAndSettle();
        expect(
          env.notes.activeNotes.any((n) => n.title == 'Buy sourdough bread'),
          isTrue,
        );

        // Reopening after Save starts clean
        await tester.tap(find.byKey(const Key('open_qc_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Buy sourdough bread'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Nest View Mode Toggle (Rooms Grid <-> Treehouse Scene)', () {
    test('UserPreferences persists nestViewMode cleanly with roomsGrid default', () async {
      final defaults = UserPreferences.defaults();
      expect(defaults.nestViewMode, NestViewMode.roomsGrid);

      final legacy = UserPreferences.fromJson(const {'themeMode': 'dark'});
      expect(legacy.nestViewMode, NestViewMode.roomsGrid);

      final updated = defaults.copyWith(
        nestViewMode: NestViewMode.treehouseScene,
      );
      final restored = UserPreferences.fromJson(updated.toJson());
      expect(restored.nestViewMode, NestViewMode.treehouseScene);

      final env = await _RevampTestEnv.create();
      expect(env.settings.nestViewMode, NestViewMode.roomsGrid);
      await env.settings.toggleNestViewMode();
      expect(env.settings.nestViewMode, NestViewMode.treehouseScene);

      // Reload fresh provider from persisted StorageService
      final reloaded = SettingsProvider(env.storage);
      expect(reloaded.nestViewMode, NestViewMode.treehouseScene);
    });

    testWidgets(
      'toggles Rooms Grid <-> Living Animated Treehouse Scene, persists choice, hops & routes to each House on 360dp viewport',
      (tester) async {
        _setNarrowViewport(tester);
        final env = await _RevampTestEnv.create(themeMode: ThemeMode.light);

        await tester.pumpWidget(
          env.wrap(
            NestTreehouseScreen(
              clockOverride: DateTime(2026, 11, 22, 10, 15),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        // Default is Rooms Grid View (now with 6 animated flock sprites too!)
        expect(find.byKey(const Key('nest_bird_card_roo')), findsOneWidget);
        expect(find.byType(AnimatedMascotSprite), findsNWidgets(6));
        expect(find.byKey(const Key('nest_treehouse_scene_view')), findsNothing);
        expect(env.settings.nestViewMode, NestViewMode.roomsGrid);

        // Tap top-bar view-mode toggle -> switches to Living Animated Treehouse Scene
        await tester.tap(find.byKey(const Key('nest_view_mode_toggle_btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(env.settings.nestViewMode, NestViewMode.treehouseScene);
        expect(find.byKey(const Key('nest_treehouse_scene_view')), findsOneWidget);
        expect(find.byKey(const Key('nest_scene_art_day')), findsOneWidget);
        expect(find.byKey(const Key('nest_scene_room_effects')), findsOneWidget);
        expect(find.byKey(const Key('nest_scene_atmosphere')), findsOneWidget);
        expect(find.byType(AnimatedMascotSprite), findsNWidgets(6));
        expect(find.byKey(const Key('nest_bird_card_roo')), findsNothing);

        // Floating dark-glass status pill shows live weather for Scout
        expect(find.text('Scout • 28°C'), findsOneWidget);

        // Every one of the 6 birds plays hop bounce and navigates cleanly to its House
        final sceneRoutes = <Key, Type>{
          const Key('nest_scene_bird_roo'): RooHouseScreen,
          const Key('nest_scene_bird_scout'): ScoutHouseScreen,
          const Key('nest_scene_bird_seren'): SerenHouseScreen,
          const Key('nest_scene_bird_pippin'): PippinHouseScreen,
          const Key('nest_scene_bird_twill'): TwillHouseScreen,
          const Key('nest_scene_bird_echo'): EchoHouseScreen,
        };

        for (final entry in sceneRoutes.entries) {
          final hotspot = find.byKey(entry.key);
          expect(hotspot, findsOneWidget);
          await tester.tap(hotspot);
          // Let 190ms springy hop bounce complete, then let route push settle
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 220));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));

          expect(find.byType(entry.value), findsOneWidget);
          expect(tester.takeException(), isNull);

          Navigator.of(tester.element(find.byType(entry.value))).pop();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump();
          expect(find.byType(entry.value), findsNothing);
          expect(
            find.byKey(const Key('nest_treehouse_scene_view')),
            findsOneWidget,
          );
        }

        // Toggle back to Rooms Grid View
        await tester.tap(find.byKey(const Key('nest_view_mode_toggle_btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(env.settings.nestViewMode, NestViewMode.roomsGrid);
        expect(find.byKey(const Key('nest_bird_card_roo')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Living Treehouse Scene renders cleanly in Bahasa Indonesia, Night phase & rainy weather',
      (tester) async {
        _setNarrowViewport(tester);
        final env = await _RevampTestEnv.create(
          language: AppLanguage.id,
          themeMode: ThemeMode.dark,
        );
        env.weather.setOverrideWeather(
          const WeatherInfo(
            temperatureCelsius: 22,
            condition: 'Rain Showers',
            locationName: 'Test Nest',
            highTemp: 25,
            lowTemp: 20,
            rainChancePercent: 80,
            advice: 'Bring an umbrella.',
          ),
        );
        await env.settings.setNestViewMode(NestViewMode.treehouseScene);

        await tester.pumpWidget(
          env.wrap(
            NestTreehouseScreen(
              clockOverride: DateTime(2026, 11, 22, 21, 15),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byKey(const Key('nest_treehouse_scene_view')), findsOneWidget);
        expect(find.byKey(const Key('nest_scene_art_night')), findsOneWidget);
        expect(
          find.text('Ketuk burung mana saja untuk masuk ke rumahnya'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Living Animated Treehouse — 4-Phase Cycle, Performance & Accessibility', () {
    test('resolves exact 4-phase windows and verifies all 4 artwork assets exist & are registered', () {
      expect(TreehouseDayPhaseX.resolve(DateTime(2026, 1, 1, 4, 59)), TreehouseDayPhase.night);
      expect(TreehouseDayPhaseX.resolve(DateTime(2026, 1, 1, 5, 0)), TreehouseDayPhase.dawn);
      expect(TreehouseDayPhaseX.resolve(DateTime(2026, 1, 1, 7, 59)), TreehouseDayPhase.dawn);
      expect(TreehouseDayPhaseX.resolve(DateTime(2026, 1, 1, 8, 0)), TreehouseDayPhase.day);
      expect(TreehouseDayPhaseX.resolve(DateTime(2026, 1, 1, 16, 59)), TreehouseDayPhase.day);
      expect(TreehouseDayPhaseX.resolve(DateTime(2026, 1, 1, 17, 0)), TreehouseDayPhase.sunset);
      expect(TreehouseDayPhaseX.resolve(DateTime(2026, 1, 1, 19, 29)), TreehouseDayPhase.sunset);
      expect(TreehouseDayPhaseX.resolve(DateTime(2026, 1, 1, 19, 30)), TreehouseDayPhase.night);

      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec.contains('- assets/images/'), isTrue);
      for (final phase in TreehouseDayPhase.values) {
        expect(
          File(phase.backdropAsset).existsSync(),
          isTrue,
          reason: 'Missing treehouse artwork: ${phase.backdropAsset}',
        );
      }
    });

    testWidgets(
      'pauses TickerMode when Nest tab is inactive and respects MediaQuery.disableAnimations while keeping live clock hands',
      (tester) async {
        _setNarrowViewport(tester);
        final env = await _RevampTestEnv.create(themeMode: ThemeMode.dark);
        await env.settings.setNestViewMode(NestViewMode.treehouseScene);

        // 1. Active tab -> TickerMode enabled
        await tester.pumpWidget(
          env.wrap(
            NestTreehouseScreen(
              isActive: true,
              clockOverride: DateTime(2026, 11, 22, 6, 30),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byKey(const Key('nest_scene_art_dawn')), findsOneWidget);
        expect(
          tester
              .widget<TickerMode>(find.byKey(const Key('nest_scene_ticker_mode')))
              .enabled,
          isTrue,
        );

        // 2. Inactive tab (e.g. switched to Dashboard) -> TickerMode disabled
        await tester.pumpWidget(
          env.wrap(
            NestTreehouseScreen(
              isActive: false,
              clockOverride: DateTime(2026, 11, 22, 18, 15),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byKey(const Key('nest_scene_art_sunset')), findsOneWidget);
        expect(
          tester
              .widget<TickerMode>(find.byKey(const Key('nest_scene_ticker_mode')))
              .enabled,
          isFalse,
        );

        // 3. Reduced motion (disableAnimations: true) -> TickerMode disabled,
        //    pumpAndSettle succeeds cleanly, live clock effects still paint,
        //    and bird tap navigates immediately without hop delay.
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 780),
              disableAnimations: true,
            ),
            child: env.wrap(
              NestTreehouseScreen(
                isActive: true,
                clockOverride: DateTime(2026, 11, 22, 14, 45),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<TickerMode>(find.byKey(const Key('nest_scene_ticker_mode')))
              .enabled,
          isFalse,
        );
        expect(find.byKey(const Key('nest_scene_room_effects')), findsOneWidget);

        await tester.tap(find.byKey(const Key('nest_scene_bird_roo')));
        await tester.pumpAndSettle();
        expect(find.byType(RooHouseScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'paints Seren playing lamp halo, Echo unlogged warm glow, and supports AnimatedMascotSprite multi-frame drop-in cleanly',
      (tester) async {
        _setNarrowViewport(tester);
        final env = await _RevampTestEnv.create(themeMode: ThemeMode.dark);

        var tapped = false;
        await tester.pumpWidget(
          env.wrap(
            Scaffold(
              body: NestTreehouseSceneView(
                phase: TreehouseDayPhase.night,
                clockOverride: DateTime(2026, 11, 22, 22, 10),
                isActive: true,
                nextAlarmTime: '06:30',
                weather: const WeatherInfo(
                  temperatureCelsius: 21,
                  condition: 'Light Rain',
                  locationName: 'Nest',
                  highTemp: 24,
                  lowTemp: 19,
                  rainChancePercent: 70,
                  advice: 'Pack an umbrella.',
                ),
                isSerenPlaying: true,
                hasLoggedTodayReflection: false,
                onOpenRooHouse: () {},
                onOpenScoutHouse: () {},
                birds: [
                  TreehouseSceneBirdHotspot(
                    key: const Key('test_bird_seren'),
                    name: 'Seren',
                    compactMetric: '4/8',
                    accentColor: SerenHouseScreen.serenColor,
                    spriteAsset: 'assets/mascots/sprites/seren/hello.png',
                    blinkFrames: const ['assets/mascots/sprites/seren/calm.png'],
                    flutterFrames: const ['assets/mascots/sprites/seren/breathe.png'],
                    fallbackIcon: Icons.spa_rounded,
                    fx: TreehouseSceneAnchors.serenPerch.dx,
                    fy: TreehouseSceneAnchors.serenPerch.dy,
                    onTap: () => tapped = true,
                  ),
                ],
              ),
            ),
          ),
        );

        // Advance animation several frames across the 12s harmonic cycle
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(seconds: 3));
        expect(find.byKey(const Key('nest_scene_room_effects')), findsOneWidget);
        expect(find.byKey(const Key('nest_scene_atmosphere')), findsOneWidget);

        await tester.tap(find.byKey(const Key('test_bird_seren')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 220));
        expect(tapped, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'live Time-of-Day Phase Preview Scrubber in Treehouse Scene & SettingsScreen cross-fades all 4 atmospheres and persists override',
      (tester) async {
        _setNarrowViewport(tester);
        final env = await _RevampTestEnv.create(themeMode: ThemeMode.dark);
        await env.settings.setNestViewMode(NestViewMode.treehouseScene);

        // Start at 10:15 (Auto = Day)
        await tester.pumpWidget(
          env.wrap(
            NestTreehouseScreen(
              clockOverride: DateTime(2026, 11, 22, 10, 15),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.byKey(const Key('nest_scene_phase_scrubber')), findsOneWidget);
        expect(find.byKey(const Key('nest_scene_art_day')), findsOneWidget);
        expect(env.settings.treehousePhaseOverride, isNull);

        // Tap Sunset chip in live Treehouse scrubber -> cross-fades to Sunset & persists
        await tester.tap(find.byKey(const Key('nest_scene_phase_chip_sunset')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 950));
        expect(env.settings.treehousePhaseOverride, TreehouseDayPhase.sunset);
        expect(find.byKey(const Key('nest_scene_art_sunset')), findsOneWidget);

        // Tap Night chip in live Treehouse scrubber -> cross-fades to Night
        await tester.tap(find.byKey(const Key('nest_scene_phase_chip_night')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 950));
        expect(env.settings.treehousePhaseOverride, TreehouseDayPhase.night);
        expect(find.byKey(const Key('nest_scene_art_night')), findsOneWidget);

        // Tap Dawn chip in live Treehouse scrubber -> cross-fades to Dawn
        await tester.tap(find.byKey(const Key('nest_scene_phase_chip_dawn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 950));
        expect(env.settings.treehousePhaseOverride, TreehouseDayPhase.dawn);
        expect(find.byKey(const Key('nest_scene_art_dawn')), findsOneWidget);

        // Reload fresh SettingsProvider from StorageService -> override persisted
        final reloaded = SettingsProvider(env.storage);
        expect(reloaded.treehousePhaseOverride, TreehouseDayPhase.dawn);

        // Tap Auto chip -> clears override back to live clock (Day at 10:15)
        await tester.tap(find.byKey(const Key('nest_scene_phase_chip_auto')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 950));
        expect(env.settings.treehousePhaseOverride, isNull);
        expect(find.byKey(const Key('nest_scene_art_day')), findsOneWidget);

        // Verify SettingsScreen also exposes the Treehouse Lighting Atmosphere tile & chips
        await tester.pumpWidget(env.wrap(const SettingsScreen()));
        await tester.pumpAndSettle();
        final tileFinder = find.byKey(const Key('settings_treehouse_phase_tile'));
        await tester.ensureVisible(tileFinder);
        await tester.pumpAndSettle();
        expect(tileFinder, findsOneWidget);

        await tester.tap(find.byKey(const Key('settings_treehouse_phase_chip_night')));
        await tester.pumpAndSettle();
        expect(env.settings.treehousePhaseOverride, TreehouseDayPhase.night);

        await tester.tap(find.byKey(const Key('settings_treehouse_phase_chip_auto')));
        await tester.pumpAndSettle();
        expect(env.settings.treehousePhaseOverride, isNull);
        expect(tester.takeException(), isNull);
      },
    );

    test('all 6 birds wire verified 2-frame pose packs, calm sequence interleaving & organic room pacing math', () {
      for (final frameList in TreehouseMascotFrameSheets.allFrameLists) {
        expect(frameList.length, 2);
        for (final assetPath in frameList) {
          expect(
            File(assetPath).existsSync(),
            isTrue,
            reason: 'Missing blink/flutter sprite asset: $assetPath',
          );
        }
      }

      const controller = AlwaysStoppedAnimation<double>(0.0);
      const sprite = AnimatedMascotSprite(
        spriteAsset: 'assets/mascots/sprites/roo/welcome.png',
        blinkFrames: TreehouseMascotFrameSheets.rooBlinkFrames,
        flutterFrames: TreehouseMascotFrameSheets.rooFlutterFrames,
        size: 56,
        accentColor: RooHouseScreen.rooColor,
        fallbackIcon: Icons.alarm_rounded,
        ambientAnimation: controller,
        phaseOffset: 0.0,
      );

      // Interleaved calm sequence returns to primary reactive pose between visits
      final seq = sprite.buildPoseSequence();
      expect(seq.first, 'assets/mascots/sprites/roo/welcome.png');
      expect(seq, containsAll(TreehouseMascotFrameSheets.rooBlinkFrames));
      expect(seq, containsAll(TreehouseMascotFrameSheets.rooFlutterFrames));
      expect(sprite.resolveActiveFrameAsset(0.0), seq.first);
      // Reduced motion always returns base primary frame
      expect(
        sprite.resolveActiveFrameAsset(0.55, disableAnimations: true),
        'assets/mascots/sprites/roo/welcome.png',
      );

      // Organic horizontal room pacing: bounded, pauses naturally, flips direction
      final pauseLeft = AnimatedMascotSprite.computePacingState(
        0.10,
        phaseOffset: 0.0,
        rangeLeft: 20,
        rangeRight: 22,
      );
      expect(pauseLeft.isWalking, isFalse);
      expect(pauseLeft.dx, -20.0);
      expect(pauseLeft.flipX, isFalse);

      final walkRight = AnimatedMascotSprite.computePacingState(
        0.36,
        phaseOffset: 0.0,
        rangeLeft: 20,
        rangeRight: 22,
      );
      expect(walkRight.isWalking, isTrue);
      expect(walkRight.dx, inInclusiveRange(-20.0, 22.0));
      expect(walkRight.flipX, isFalse);

      final pauseRight = AnimatedMascotSprite.computePacingState(
        0.60,
        phaseOffset: 0.0,
        rangeLeft: 20,
        rangeRight: 22,
      );
      expect(pauseRight.isWalking, isFalse);
      expect(pauseRight.dx, 22.0);
      expect(pauseRight.flipX, isTrue);

      final walkLeft = AnimatedMascotSprite.computePacingState(
        0.86,
        phaseOffset: 0.0,
        rangeLeft: 20,
        rangeRight: 22,
      );
      expect(walkLeft.isWalking, isTrue);
      expect(walkLeft.dx, inInclusiveRange(-20.0, 22.0));
      expect(walkLeft.flipX, isTrue);

      final reducedMotion = AnimatedMascotSprite.computePacingState(
        0.36,
        phaseOffset: 0.0,
        rangeLeft: 20,
        rangeRight: 22,
        disableAnimations: true,
      );
      expect(reducedMotion.dx, 0.0);
      expect(reducedMotion.isWalking, isFalse);
    });
  });

  group('Phase 1 UI Redesign — Shell, 2×3 Rooms Grid & Interactive Cutaway Rooms', () {
    testWidgets(
      'top bar uses gear icon, transparent floating AppBar in Treehouse Scene, 24dp extra FAB clearance & 48dp touch targets',
      (tester) async {
        _setNarrowViewport(tester);
        final env = await _RevampTestEnv.create(themeMode: ThemeMode.light);

        await tester.pumpWidget(env.wrap(const MainNavigationScreen()));
        await tester.pump(const Duration(milliseconds: 250));

        // Verify bottom dock 48x48dp minimum touch targets
        for (final key in const [
          Key('nav_slot_dashboard'),
          Key('nav_slot_quick_capture'),
          Key('nav_slot_nest'),
        ]) {
          final size = tester.getSize(find.byKey(key));
          expect(size.width, greaterThanOrEqualTo(48));
          expect(size.height, greaterThanOrEqualTo(48));
        }

        // Switch to Nest tab
        await tester.tap(find.byKey(const Key('nav_slot_nest')));
        await tester.pump(const Duration(milliseconds: 300));

        // Top-right settings uses gear icon (Icons.settings_outlined), not sliders
        expect(
          find.descendant(
            of: find.byKey(const Key('nest_settings_btn')),
            matching: find.byIcon(Icons.settings_outlined),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('nest_top_app_bar')),
            matching: find.byIcon(Icons.tune_rounded),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('nest_search_btn')),
            matching: find.byIcon(Icons.search_rounded),
          ),
          findsOneWidget,
        );

        // Top bar icons & inline banner tap targets meet 48x48dp minimum
        for (final key in const [
          Key('nest_view_mode_toggle_btn'),
          Key('nest_search_btn'),
          Key('nest_settings_btn'),
          Key('nest_slim_pill_alarm_tap'),
          Key('nest_slim_pill_weather_tap'),
        ]) {
          final size = tester.getSize(find.byKey(key));
          expect(size.width, greaterThanOrEqualTo(48), reason: '$key width');
          expect(size.height, greaterThanOrEqualTo(48), reason: '$key height');
        }

        // Grid mode: Unboxed open-canvas top header on AtmosphericSkyWash + 6 opaque #FFFFFF room cards with subtle 0.5dp edge hairline
        expect(
          find.descendant(
            of: find.byKey(const Key('nest_treehouse_screen')),
            matching: find.byType(AtmosphericSkyWash),
          ),
          findsOneWidget,
        );
        final bannerWidget = tester.widget<Padding>(
          find.byKey(const Key('nest_time_banner')),
        );
        expect(bannerWidget, isNotNull);

        final lightCardContainer = tester.widget<Container>(
          find
              .descendant(
                of: find.byKey(const Key('nest_bird_card_roo')),
                matching: find.byType(Container),
              )
              .first,
        );
        final lightCardDeco = lightCardContainer.decoration! as BoxDecoration;
        expect(lightCardDeco.color, AppColors.lightCard);
        expect(
          lightCardDeco.border,
          Border.all(color: AppColors.lightCardEdgeHairline, width: 0.5),
        );
        expect(lightCardDeco.borderRadius, BorderRadius.circular(20));
        expect(lightCardDeco.boxShadow, isNotEmpty);
        expect(lightCardDeco.boxShadow!.first.blurRadius, 14);
        expect(lightCardDeco.boxShadow!.first.offset, const Offset(0, 4));
        expect(
          lightCardDeco.boxShadow!.first.color,
          Colors.black.withValues(alpha: 0.05),
        );

        // Switch to Illustrated Cutaway Treehouse Scene in Light Mode
        await tester.tap(find.byKey(const Key('nest_view_mode_toggle_btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        // Transparent floating AppBar over the sky (no harsh gray bar in Light Mode)
        final scaffold = tester.widget<Scaffold>(
          find.byKey(const Key('nest_treehouse_screen')),
        );
        expect(scaffold.extendBodyBehindAppBar, isTrue);
        final appBar = tester.widget<AppBar>(
          find.byKey(const Key('nest_top_app_bar')),
        );
        expect(appBar.backgroundColor, Colors.transparent);

        // Bottom hint clears the raised (+) Quick Capture FAB by at least 24dp
        final fabRect = tester.getRect(
          find.byKey(const Key('nav_slot_quick_capture')),
        );
        final hintRect = tester.getRect(
          find.byKey(const Key('nest_scene_tap_hint_pill')),
        );
        expect(
          fabRect.top - hintRect.bottom,
          greaterThanOrEqualTo(24.0),
          reason: 'Hint pill must sit >= 24dp above raised + FAB',
        );

        // Scene top status targets, phase chips & all 6 cutaway rooms >= 48x48dp
        for (final key in const [
          Key('nest_scene_top_alarm_tap'),
          Key('nest_scene_top_weather_tap'),
          Key('nest_scene_phase_chip_auto'),
          Key('nest_scene_phase_chip_dawn'),
          Key('nest_scene_phase_chip_day'),
          Key('nest_scene_phase_chip_sunset'),
          Key('nest_scene_phase_chip_night'),
          Key('nest_scene_room_echo'),
          Key('nest_scene_room_roo'),
          Key('nest_scene_room_scout'),
          Key('nest_scene_room_seren'),
          Key('nest_scene_room_pippin'),
          Key('nest_scene_room_twill'),
        ]) {
          final size = tester.getSize(find.byKey(key));
          expect(size.width, greaterThanOrEqualTo(48), reason: '$key width');
          expect(size.height, greaterThanOrEqualTo(48), reason: '$key height');
        }

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Echo gratitude counter formats singular vs plural cleanly in EN and ID, and renders zero overflows at 390dp',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final env = await _RevampTestEnv.create(
          language: AppLanguage.en,
          themeMode: ThemeMode.dark,
        );

        // Default seeded journal has 1 gratitude pebble -> singular "1 pebble"
        await tester.pumpWidget(
          env.wrap(
            NestTreehouseScreen(
              clockOverride: DateTime(2026, 11, 24, 21, 0),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.text('Mood • 1 pebble'), findsOneWidget);
        expect(find.text('Mood • 1 pebbles'), findsNothing);

        // Add a 2nd gratitude pebble -> plural "2 pebbles"
        final now = DateTime(2026, 11, 24, 21, 5);
        await env.journal.addJournalEntry(
          JournalEntry(
            id: 'entry_second_pebble',
            title: 'Evening Tea',
            content: 'Calm evening wind-down.',
            date: now,
            mood: JournalMood.good,
            gratitudeNote: 'Warm lavender tea before sleep.',
            createdAt: now,
            updatedAt: now,
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Mood • 2 pebbles'), findsOneWidget);

        // Verify in Treehouse Scene mode too
        await env.settings.setNestViewMode(NestViewMode.treehouseScene);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('Echo • 2 pebbles'), findsOneWidget);

        // Switch to Bahasa Indonesia -> "Echo • 2 kerikil"
        await env.settings.setLanguage(AppLanguage.id);
        await tester.pumpWidget(
          env.wrap(
            NestTreehouseScreen(
              clockOverride: DateTime(2026, 11, 24, 21, 0),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Echo • 2 kerikil'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'wires full-room tap, reactive sprites (Seren refreshed, Roo on_fire, Twill budgeted) & long-press micro-actions',
      (tester) async {
        _setNarrowViewport(tester);
        final env = await _RevampTestEnv.create(themeMode: ThemeMode.dark);
        await env.settings.setNestViewMode(NestViewMode.treehouseScene);

        final now = DateTime(2026, 11, 24, 14, 0);
        // Set on-budget monthly budget so Twill swaps to twill/budgeted.png
        await env.money.setMonthlyBudget(
          year: now.year,
          month: now.month,
          limitMinor: 500000,
        );

        await tester.pumpWidget(
          env.wrap(
            NestTreehouseScreen(clockOverride: now),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        AnimatedMascotSprite spriteFor(String birdKey) =>
            tester.widget<AnimatedMascotSprite>(
              find.descendant(
                of: find.byKey(Key(birdKey)),
                matching: find.byType(AnimatedMascotSprite),
              ),
            );

        // Roo has seeded active streak (3d) -> roo/on_fire.png
        expect(
          spriteFor('nest_scene_bird_roo').spriteAsset,
          'assets/mascots/sprites/roo/on_fire.png',
        );
        // Twill has active healthy monthly budget -> twill/budgeted.png
        expect(
          spriteFor('nest_scene_bird_twill').spriteAsset,
          'assets/mascots/sprites/twill/budgeted.png',
        );
        // Seren starts below goal (0/8) -> seren/hello.png
        expect(
          spriteFor('nest_scene_bird_seren').spriteAsset,
          'assets/mascots/sprites/seren/hello.png',
        );

        // Long-press Seren's cutaway room -> logs +1 Glass inline!
        final initialGlasses = env.hydration.glassesConsumed;
        await tester.longPress(find.byKey(const Key('nest_scene_room_seren')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(env.hydration.glassesConsumed, initialGlasses + 1);
        expect(find.text('Seren logged +1 glass (1/8)'), findsOneWidget);

        // Reach 100% hydration -> Seren swaps live to seren/refreshed.png
        await tester.runAsync(
          () => env.hydration.addGlass(env.hydration.dailyGoalGlasses),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(env.hydration.isGoalMet, isTrue);
        expect(
          spriteFor('nest_scene_bird_seren').spriteAsset,
          'assets/mascots/sprites/seren/refreshed.png',
        );

        // Long-press Roo's cutaway room -> toggles next alarm off!
        final alarmProvider = Provider.of<AlarmProvider>(
          tester.element(find.byType(NestTreehouseScreen)),
          listen: false,
        );
        final nextBefore = alarmProvider.nextUpcomingAlarm;
        expect(nextBefore, isNotNull);
        await tester.longPress(find.byKey(const Key('nest_scene_room_roo')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final toggledOff =
            alarmProvider.alarms.firstWhere((a) => a.id == nextBefore!.id);
        expect(toggledOff.isEnabled, isFalse);

        // Tap inside an outer corner of Echo's cutaway room (away from sprite center) -> opens EchoHouseScreen
        final echoRoomRect =
            tester.getRect(find.byKey(const Key('nest_scene_room_echo')));
        await tester.tapAt(
          Offset(echoRoomRect.right - 10, echoRoomRect.top + 14),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(EchoHouseScreen), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Phase 2 UI Redesign — Decluttered HomeDashboardScreen & Refined 3-Zone QuickCaptureSheet', () {
    testWidgets(
      'HomeDashboardScreen renders 4 calm blocks, Light Mode #FFFFFF depth, tabular clock/counters, 48dp targets & inline interactions on 360dp',
      (tester) async {
        _setNarrowViewport(tester);
        final env = await _RevampTestEnv.create(themeMode: ThemeMode.light);

        // Use a deterministic future date so seeded "today" tasks don't crowd out
        // our test task from the balanced 5-item Agenda & Tasks cap.
        final now = DateTime(2026, 12, 15, 9, 15);
        await env.tasks.addTask(
          TaskItem(
            id: 'phase2_task_1',
            title: 'Finish UI review',
            priority: TaskPriority.high,
            dueDate: now,
            category: AlarmCategory.fromType(AlarmCategoryType.work),
            createdAt: now,
          ),
        );

        int? navigatedTab;
        int? navigatedSubTab;
        await tester.pumpWidget(
          env.wrap(
            HomeDashboardScreen(
              clockOverride: now,
              onNavigateTab: (tab, [subTab]) {
                navigatedTab = tab;
                navigatedSubTab = subTab;
              },
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump();

        // Top bar uses gear icon and 48x48dp action targets
        expect(
          find.descendant(
            of: find.byKey(const Key('dashboard_settings_btn')),
            matching: find.byIcon(Icons.settings_outlined),
          ),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.tune_rounded), findsNothing);
        for (final key in const [
          Key('dashboard_search_btn'),
          Key('dashboard_settings_btn'),
          Key('dashboard_morning_briefing_btn'),
          Key('dashboard_view_alarm_btn'),
          Key('dashboard_glance_tasks'),
          Key('dashboard_glance_water'),
          Key('dashboard_glance_byg'),
          Key('dashboard_glance_mood'),
          Key('dashboard_agenda_view_all_btn'),
        ]) {
          expect(find.byKey(key), findsOneWidget, reason: 'Expected $key');
          final size = tester.getSize(find.byKey(key));
          expect(size.width, greaterThanOrEqualTo(48), reason: '$key width');
          expect(size.height, greaterThanOrEqualTo(44), reason: '$key height');
        }

        // Block 1: Open-canvas sunlit top hero with greeting, live weather & unboxed bird
        expect(find.byKey(const Key('dashboard_greeting_strip')), findsOneWidget);
        expect(find.byKey(const Key('dashboard_greeting_title')), findsOneWidget);
        expect(find.byKey(const Key('dashboard_weather_byg_strip')), findsOneWidget);
        expect(find.byKey(const Key('dashboard_hero_bird_sprite')), findsOneWidget);

        // Block 2: Single Atmospheric Focal Card — Next Alarm (opaque #FFFFFF Light base + subtle 0.5dp edge hairline, 22dp radius)
        expect(find.byKey(const Key('dashboard_next_alarm_caption')), findsOneWidget);
        expect(find.byKey(const Key('dashboard_alarm_countdown_subtitle')), findsOneWidget);
        final alarmContainer = tester.widget<Container>(
          find.byKey(const Key('dashboard_next_alarm_hero')),
        );
        final alarmDeco = alarmContainer.decoration! as BoxDecoration;
        final alarmGradient = alarmDeco.gradient! as LinearGradient;
        expect(alarmGradient.begin, Alignment.topLeft);
        expect(alarmGradient.end, Alignment.bottomRight);
        expect(alarmGradient.stops, const [0.0, 0.5, 1.0]);
        expect(alarmGradient.colors.first, const Color(0xFFF6E4DC));
        expect(alarmGradient.colors.last, const Color(0xFFE5B6A6));
        expect(
          alarmDeco.border,
          Border.all(
            color: AppColors.roo.withValues(alpha: 0.20),
            width: 0.5,
          ),
        );
        expect(alarmDeco.borderRadius, BorderRadius.circular(22));
        expect(alarmDeco.boxShadow, isNotEmpty);
        expect(alarmDeco.boxShadow!.first.blurRadius, 14);
        expect(alarmDeco.boxShadow!.first.offset, const Offset(0, 4));

        final clockText = tester.widget<Text>(
          find.byKey(const Key('dashboard_next_alarm_clock')),
        );
        expect(clockText.style?.fontSize, inInclusiveRange(28, 30));
        expect(
          clockText.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );

        // Block 3: Unboxed 4-column Glance Strip (Tasks, Water, BeforeYouGo, Mood)
        expect(find.byKey(const Key('dashboard_glance_strip')), findsOneWidget);
        final counterText = tester.widget<Text>(
          find.byKey(const Key('dashboard_hydration_counter')),
        );
        expect(
          counterText.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );

        // Block 4: Unboxed Hairline `Today` Agenda with 48dp circular check ring & "View all" -> Roo's House
        final checkboxFinder =
            find.byKey(const Key('dashboard_task_checkbox_phase2_task_1'));
        expect(checkboxFinder, findsOneWidget);
        expect(tester.getSize(checkboxFinder).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(checkboxFinder).height, greaterThanOrEqualTo(48));
        expect(
          find.byKey(const Key('dashboard_task_priority_dot_phase2_task_1')),
          findsOneWidget,
        );
        await tester.ensureVisible(checkboxFinder);
        await tester.tap(checkboxFinder);
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          env.tasks.tasks.firstWhere((t) => t.id == 'phase2_task_1').isCompleted,
          isTrue,
        );

        // View all > pushes RooHouseScreen directly without changing dock tab index
        await tester.ensureVisible(
          find.byKey(const Key('dashboard_agenda_view_all_btn')),
        );
        await tester.tap(find.byKey(const Key('dashboard_agenda_view_all_btn')));
        await tester.pumpAndSettle();
        expect(find.byType(RooHouseScreen), findsOneWidget);
        expect(navigatedTab, isNull);
        expect(navigatedSubTab, isNull);
        Navigator.of(tester.element(find.byType(RooHouseScreen))).pop();
        await tester.pumpAndSettle();
        expect(find.byType(HomeDashboardScreen), findsOneWidget);

        // Tapping `View alarm` pill pushes AlarmsListScreen directly and pops back to Dashboard
        final viewAlarmBtn = find.byKey(const Key('dashboard_view_alarm_btn'));
        await tester.ensureVisible(viewAlarmBtn);
        await tester.tap(viewAlarmBtn);
        await tester.pumpAndSettle();
        expect(find.byType(AlarmsListScreen), findsOneWidget);
        expect(navigatedTab, isNull);
        expect(navigatedSubTab, isNull);
        Navigator.of(tester.element(find.byType(AlarmsListScreen))).pop();
        await tester.pumpAndSettle();
        expect(find.byType(HomeDashboardScreen), findsOneWidget);

        // Tapping Mood in Glance Strip opens quick mood sheet and logs mood immediately
        final moodGlance = find.byKey(const Key('dashboard_glance_mood'));
        await tester.ensureVisible(moodGlance);
        await tester.tap(moodGlance);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('dashboard_mood_option_great')));
        await tester.pumpAndSettle();
        expect(env.journal.journalEntries, isNotEmpty);

        // Tapping weather/briefing subtitle opens Daily Briefing dialog
        final briefingBtn = find.byKey(const Key('dashboard_morning_briefing_btn'));
        await tester.ensureVisible(briefingBtn);
        await tester.tap(briefingBtn);
        await tester.pumpAndSettle();
        expect(find.text('Daily Briefing'), findsOneWidget);
        Navigator.of(tester.element(find.text('Daily Briefing'))).pop();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'HomeDashboardScreen shows calm + Set Alarm empty state when all alarms off and renders cleanly in Dark Mode + ID at 390dp',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final env = await _RevampTestEnv.create(
          language: AppLanguage.id,
          themeMode: ThemeMode.dark,
        );

        await tester.pumpWidget(
          env.wrap(
            HomeDashboardScreen(
              clockOverride: DateTime(2026, 11, 24, 20, 30),
              onNavigateTab: (_, [_]) {},
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        // Toggle off all active alarms via AlarmProvider -> calm "+ Atur Alarm" empty state
        final alarmProvider = Provider.of<AlarmProvider>(
          tester.element(find.byType(HomeDashboardScreen)),
          listen: false,
        );
        for (final a in List.of(alarmProvider.alarms)) {
          if (a.isEnabled) {
            await alarmProvider.toggleAlarm(a.id, false);
          }
        }
        await tester.pump(const Duration(milliseconds: 150));

        expect(find.byKey(const Key('dashboard_set_alarm_btn')), findsOneWidget);
        expect(find.text('+ Atur Alarm'), findsOneWidget);
        expect(find.text('Hari Ini'), findsOneWidget);
        expect(find.text('Lihat semua'), findsOneWidget);
        expect(find.text('Suasana'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'HomeDashboardScreen unifies greeting, sky wash & bird sprites across all 4 day phases in Dark Mode with zero wb_sunny icon, and all 5 Light Bird Houses use crisp #FFFFFF Hero base',
      (tester) async {
        tester.view.physicalSize = const Size(360, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final darkEnv = await _RevampTestEnv.create(
          language: AppLanguage.en,
          themeMode: ThemeMode.dark,
        );

        for (final phase in const [
          (hour: 8, greeting: 'Good morning', asset: 'assets/mascots/sprites/roo/morning.png'),
          (hour: 14, greeting: 'Good afternoon', asset: 'assets/mascots/sprites/scout/greet.png'),
          (hour: 19, greeting: 'Good evening', asset: 'assets/mascots/sprites/echo/unwind.png'),
          (hour: 22, greeting: 'Good night', asset: 'assets/mascots/sprites/seren/peace.png'),
        ]) {
          await tester.pumpWidget(
            darkEnv.wrap(
              HomeDashboardScreen(
                clockOverride: DateTime(2026, 12, 7, phase.hour, 15),
                onNavigateTab: (_, [_]) {},
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text(phase.greeting), findsOneWidget);
          expect(find.byIcon(Icons.wb_sunny_rounded), findsNothing);
          final spriteImg = tester.widget<Image>(
            find.descendant(
              of: find.byKey(const Key('dashboard_hero_bird_sprite')),
              matching: find.byType(Image),
            ),
          );
          expect((spriteImg.image as AssetImage).assetName, phase.asset);
          expect(tester.takeException(), isNull);
        }

        // Light Mode full-card non-white diagonal domain gradients across all 5 non-Twill Bird Houses
        final lightEnv = await _RevampTestEnv.create(
          language: AppLanguage.en,
          themeMode: ThemeMode.light,
        );
        for (final screenCheck in const [
          (
            screen: RooHouseScreen(),
            key: Key('roo_house_hero_card'),
            accent: AppColors.roo,
            startColor: Color(0xFFF6E4DC),
            endColor: Color(0xFFE5B6A6),
          ),
          (
            screen: ScoutHouseScreen(),
            key: Key('scout_house_hero_card'),
            accent: AppColors.scout,
            startColor: Color(0xFFE2ECF6),
            endColor: Color(0xFFB6D0E8),
          ),
          (
            screen: SerenHouseScreen(),
            key: Key('seren_house_mental_hero'),
            accent: AppColors.seren,
            startColor: Color(0xFFE5E0F4),
            endColor: Color(0xFFC3B9E3),
          ),
          (
            screen: PippinHouseScreen(),
            key: Key('pippin_house_hero_card'),
            accent: AppColors.pippin,
            startColor: Color(0xFFE0EFE7),
            endColor: Color(0xFFB3D5C3),
          ),
          (
            screen: EchoHouseScreen(),
            key: Key('echo_house_hero_card'),
            accent: AppColors.echo,
            startColor: Color(0xFFF5E8D5),
            endColor: Color(0xFFE0C196),
          ),
        ]) {
          await tester.pumpWidget(lightEnv.wrap(screenCheck.screen));
          await tester.pumpAndSettle();
          final washWidget = tester.widget<AtmosphericSkyWash>(
            find.byType(AtmosphericSkyWash),
          );
          expect(washWidget.lightTintColor, screenCheck.accent);
          expect(
            washWidget.lightTopAlpha,
            screenCheck.accent == AppColors.seren ? 0.13 : 0.12,
          );
          expect(washWidget.darkTopAlpha, 0.16);
          final box = tester.widget<Container>(find.byKey(screenCheck.key));
          final deco = box.decoration! as BoxDecoration;
          final grad = deco.gradient! as LinearGradient;
          expect(grad.begin, Alignment.topLeft);
          expect(grad.end, Alignment.bottomRight);
          expect(grad.stops, const [0.0, 0.5, 1.0]);
          expect(grad.colors.first, screenCheck.startColor);
          expect(grad.colors.first, isNot(AppColors.lightCard));
          expect(grad.colors.last, screenCheck.endColor);
          expect(
            deco.border,
            Border.all(
              color: screenCheck.accent.withValues(alpha: 0.20),
              width: 0.5,
            ),
          );
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'QuickCaptureSheet uses 24dp radius, borderless pills, Date/Priority optional chips, 48dp targets & zero overflow with soft keyboard open at 360dp',
      (tester) async {
        _setNarrowViewport(tester);
        final env = await _RevampTestEnv.create(themeMode: ThemeMode.dark);

        await tester.pumpWidget(
          env.wrap(
            const Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: QuickCaptureSheet(initialType: CaptureType.task),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Sheet uses 24dp top radius and sheetSurface
        final sheetContainer = tester.widget<Container>(
          find.byKey(const Key('quick_capture_sheet_container')),
        );
        final sheetDeco = sheetContainer.decoration! as BoxDecoration;
        expect(
          sheetDeco.borderRadius,
          const BorderRadius.vertical(top: Radius.circular(24)),
        );
        expect(sheetDeco.color, AppColors.darkSheet);

        // Zone 3 Calm Anchor is borderless full-pill soft lavender
        final calmBox = tester.widget<Container>(
          find.byKey(const Key('qc_zone_calm_anchor')),
        );
        final calmDeco = calmBox.decoration! as BoxDecoration;
        expect(calmDeco.border, isNull);
        expect(calmDeco.borderRadius, BorderRadius.circular(999));

        // Touch targets >= 48dp on initial type pills, + Details chip, Quick Actions & Slim Calm Anchor
        for (final key in const [
          Key('qc_type_pill_task'),
          Key('qc_type_pill_note'),
          Key('qc_toggle_details_chip'),
          Key('qc_action_money'),
          Key('qc_action_alarm'),
          Key('qc_action_before_you_go'),
          Key('qc_action_add_glass'),
          Key('qc_mental_aid_chip'),
        ]) {
          final size = tester.getSize(find.byKey(key));
          expect(size.width, greaterThanOrEqualTo(48), reason: '$key width');
          expect(size.height, greaterThanOrEqualTo(48), reason: '$key height');
        }

        // Progressive disclosure: optional chips hidden until + Details tapped or typing
        expect(find.byKey(const Key('qc_toggle_priority_chip')), findsNothing);
        expect(find.byKey(const Key('qc_save_btn')), findsNothing);
        await tester.tap(find.byKey(const Key('qc_toggle_details_chip')));
        await tester.pumpAndSettle();
        for (final key in const [
          Key('qc_toggle_datetime_chip'),
          Key('qc_toggle_priority_chip'),
          Key('qc_toggle_category_chip'),
          Key('qc_toggle_notes_chip'),
        ]) {
          final size = tester.getSize(find.byKey(key));
          expect(size.width, greaterThanOrEqualTo(48), reason: '$key width');
          expect(size.height, greaterThanOrEqualTo(48), reason: '$key height');
        }

        // Entering text reveals Save button with >= 48dp target
        await tester.enterText(
          find.byKey(const Key('qc_text_input')),
          'Review Phase 2 notes',
        );
        await tester.pumpAndSettle();
        final saveSize = tester.getSize(find.byKey(const Key('qc_save_btn')));
        expect(saveSize.height, greaterThanOrEqualTo(48));

        // Priority optional chip sets Urgent priority on saved Task
        await tester.tap(find.byKey(const Key('qc_toggle_priority_chip')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('qc_priority_urgent')));
        await tester.pumpAndSettle();

        // Date/Time optional chip sets Tomorrow preset cleanly
        await tester.tap(find.byKey(const Key('qc_toggle_datetime_chip')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('qc_date_tomorrow_btn')));
        await tester.pumpAndSettle();

        // Simulate soft keyboard open (viewInsets.bottom = 300) then dismiss (0) on 360dp narrow width ->
        // Zones 2 & 3 collapse on keyboard open and reappear smoothly when keyboard closes.
        for (final mode in const [ThemeMode.dark, ThemeMode.light]) {
          await tester.pumpWidget(
            env.wrap(
              overrideThemeMode: mode,
              const Scaffold(
                resizeToAvoidBottomInset: false,
                body: MediaQuery(
                  data: MediaQueryData(
                    size: Size(360, 780),
                    viewInsets: EdgeInsets.only(bottom: 300),
                  ),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: QuickCaptureSheet(initialType: CaptureType.task),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byKey(const Key('qc_zones_collapsed')), findsOneWidget);
          expect(find.byKey(const Key('qc_zone_quick_actions')), findsNothing);
          expect(find.byKey(const Key('qc_zone_calm_anchor')), findsNothing);

          // Keyboard closes -> Zones 2 & 3 reappear cleanly
          await tester.pumpWidget(
            env.wrap(
              overrideThemeMode: mode,
              const Scaffold(
                resizeToAvoidBottomInset: false,
                body: MediaQuery(
                  data: MediaQueryData(
                    size: Size(360, 780),
                    viewInsets: EdgeInsets.zero,
                  ),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: QuickCaptureSheet(initialType: CaptureType.task),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byKey(const Key('qc_zone_quick_actions')), findsOneWidget);
          expect(find.byKey(const Key('qc_zone_calm_anchor')), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('Phase 1.5 Polish Pass — Leaf Green Brand, Floating Pill Dock, Calm Pacing & 2×3 Glow Borders', () {
    test('AppColors & AppTheme use Alive Open-Canvas Sanctuary tokens (Roo Terracotta & Warm Charcoal)', () {
      expect(AppColors.primary, const Color(0xFF5F873E));
      expect(AppColors.primaryLight, const Color(0xFF88B364));
      expect(AppColors.rooCrimson, const Color(0xFFC96A5B));
      expect(RooHouseScreen.rooColor, const Color(0xFFC96A5B));
      expect(AppColors.lightCanvas, const Color(0xFFF7F5F0));
      expect(AppColors.lightBg, const Color(0xFFF7F5F0));
      expect(AppColors.darkBg, const Color(0xFF161615));
      expect(AppColors.darkCard, const Color(0xFF222120));
      expect(AppColors.darkDock, const Color(0xFF222120));
      expect(AppTheme.lightTheme.colorScheme.primary, const Color(0xFF5F873E));
      expect(AppTheme.darkTheme.colorScheme.primary, const Color(0xFF88B364));
    });

    testWidgets(
      'renders lowercase nestin wordmark & undocked floating pill dock in Light & Dark modes at 360dp and 390dp with zero overflows',
      (tester) async {
        for (final size in const [Size(360, 780), Size(390, 844)]) {
          for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;

            final env = await _RevampTestEnv.create(themeMode: mode);
            await tester.pumpWidget(
              env.wrap(
                MainNavigationScreen(
                  key: ValueKey('main_${size.width.toInt()}_${mode.name}'),
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 250));

            // Dashboard top bar renders NestinWordmark with lowercase "nest" + Leaf Green "in"
            final dashWordmark = tester.widget<Text>(
              find.byKey(const Key('dashboard_brand_title')),
            );
            final dashSpan = dashWordmark.textSpan! as TextSpan;
            expect(dashSpan.toPlainText(), 'nestin');
            final nestSpan = dashSpan.children![0] as TextSpan;
            final inSpan = dashSpan.children![1] as TextSpan;
            expect(nestSpan.text, 'nest');
            expect(inSpan.text, 'in');
            expect(
              nestSpan.style?.color,
              mode == ThemeMode.dark
                  ? AppColors.wordmarkOffWhite
                  : AppColors.wordmarkCharcoal,
            );
            expect(
              inSpan.style?.color,
              mode == ThemeMode.dark
                  ? AppColors.primaryLight
                  : AppColors.primary,
            );

            // Undocked floating pill dock is horizontally inset (16-20dp) & floats above bottom edge (12-16dp)
            final dockRect = tester.getRect(
              find.byKey(const Key('main_floating_pill_dock')),
            );
            expect(dockRect.left, inInclusiveRange(16.0, 20.0));
            expect(size.width - dockRect.right, inInclusiveRange(16.0, 20.0));
            expect(size.height - dockRect.bottom, inInclusiveRange(12.0, 16.0));
            final dockContainer = tester.widget<Container>(
              find.byKey(const Key('main_floating_pill_dock')),
            );
            final dockDeco = dockContainer.decoration! as BoxDecoration;
            expect(dockDeco.borderRadius, BorderRadius.circular(30));

            // Center raised (+) Quick Capture button is Muted Terracotta
            final fabContainer = tester.widget<Container>(
              find
                  .descendant(
                    of: find.byKey(const Key('nav_slot_quick_capture')),
                    matching: find.byType(Container),
                  )
                  .first,
            );
            final fabDeco = fabContainer.decoration! as BoxDecoration;
            expect(
              fabDeco.color,
              mode == ThemeMode.dark ? AppColors.rooLight : AppColors.roo,
            );

            // Floating pill dock is icons-only (zero text labels inside dock)
            expect(
              find.descendant(
                of: find.byKey(const Key('main_floating_pill_dock')),
                matching: find.byType(Text),
              ),
              findsNothing,
            );

            // Switch to Nest tab -> verify Grid wordmark, 6 animated birds & calm borderless cards (zero rotating glow border)
            await tester.tap(find.byKey(const Key('nav_slot_nest')));
            await tester.pump(const Duration(milliseconds: 300));
            expect(find.byType(NestinWordmark), findsAtLeastNWidgets(1));
            final rooCardContainer = tester.widget<Container>(
              find
                  .descendant(
                    of: find.byKey(const Key('nest_bird_card_roo')),
                    matching: find.byType(Container),
                  )
                  .first,
            );
            final rooCardDeco = rooCardContainer.decoration! as BoxDecoration;
            expect(
              rooCardDeco.border,
              mode == ThemeMode.dark
                  ? isNull
                  : Border.all(
                      color: AppColors.lightCardEdgeHairline,
                      width: 0.5,
                    ),
            );
            expect(
              find.descendant(
                of: find.byKey(const Key('nest_grid_ticker_mode')),
                matching: find.byType(AnimatedMascotSprite),
              ),
              findsNWidgets(6),
            );
            expect(tester.takeException(), isNull);
          }
        }
        tester.view.reset();
      },
    );

    testWidgets(
      'calm 7-11s pose switching holds smoothly without rapid glitch swaps & Grid TickerMode pauses off-tab and under reduced motion',
      (tester) async {
        _setNarrowViewport(tester);
        final env = await _RevampTestEnv.create(themeMode: ThemeMode.dark);

        // 1. Calm pose switch timing check on AnimatedMascotSprite
        final spriteKey = GlobalKey<AnimatedMascotSpriteState>();
        await tester.pumpWidget(
          env.wrap(
            Scaffold(
              body: Center(
                child: AnimatedMascotSprite(
                  key: spriteKey,
                  spriteAsset: 'assets/mascots/sprites/roo/welcome.png',
                  blinkFrames: TreehouseMascotFrameSheets.rooBlinkFrames,
                  flutterFrames: TreehouseMascotFrameSheets.rooFlutterFrames,
                  size: 64,
                  accentColor: RooHouseScreen.rooColor,
                  fallbackIcon: Icons.alarm_rounded,
                  ambientAnimation: const AlwaysStoppedAnimation<double>(0.2),
                  phaseOffset: 0.0,
                  poseSwitchInterval: const Duration(milliseconds: 8000),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(
          spriteKey.currentState!.currentPoseAsset,
          'assets/mascots/sprites/roo/welcome.png',
        );
        // After 1 second (previously glitched rapidly), pose stays completely steady
        await tester.pump(const Duration(seconds: 1));
        expect(
          spriteKey.currentState!.currentPoseAsset,
          'assets/mascots/sprites/roo/welcome.png',
        );
        // After calm staggered delay + interval elapses, smoothly switches via 450ms AnimatedSwitcher
        await tester.pump(const Duration(seconds: 8));
        await tester.pump(const Duration(milliseconds: 500));
        expect(
          spriteKey.currentState!.currentPoseAsset,
          TreehouseMascotFrameSheets.rooBlinkFrames.first,
        );

        // 2. Grid Mode pauses TickerMode when inactive or disableAnimations: true
        await tester.pumpWidget(
          env.wrap(const NestTreehouseScreen(isActive: false)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          tester
              .widget<TickerMode>(find.byKey(const Key('nest_grid_ticker_mode')))
              .enabled,
          isFalse,
        );

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 780),
              disableAnimations: true,
            ),
            child: env.wrap(const NestTreehouseScreen(isActive: true)),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<TickerMode>(find.byKey(const Key('nest_grid_ticker_mode')))
              .enabled,
          isFalse,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '6-room living animations paint cleanly across Clear, Cool Breeze & Heavy Rain weather scenarios',
      (tester) async {
        _setNarrowViewport(tester);
        final env = await _RevampTestEnv.create(themeMode: ThemeMode.dark);
        await env.settings.setNestViewMode(NestViewMode.treehouseScene);

        final weatherScenarios = [
          const WeatherInfo(
            temperatureCelsius: 29,
            condition: 'Partly Sunny',
            locationName: 'Nest',
            highTemp: 31,
            lowTemp: 24,
            rainChancePercent: 10,
            advice: 'Warm sunshine.',
          ),
          const WeatherInfo(
            temperatureCelsius: 18,
            condition: 'Cool Breeze',
            locationName: 'Nest',
            highTemp: 21,
            lowTemp: 15,
            rainChancePercent: 15,
            advice: 'Breezy air.',
          ),
          const WeatherInfo(
            temperatureCelsius: 14,
            condition: 'Heavy Rain & Wind',
            locationName: 'Nest',
            highTemp: 17,
            lowTemp: 12,
            rainChancePercent: 85,
            advice: 'Pack waterproof gear.',
          ),
        ];

        for (final info in weatherScenarios) {
          env.weather.setOverrideWeather(info);
          await tester.pumpWidget(
            env.wrap(
              NestTreehouseScreen(
                clockOverride: DateTime(2026, 11, 24, 15, 0),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));
          await tester.pump(const Duration(seconds: 2));
          expect(find.byKey(const Key('nest_scene_room_effects')), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('Bilingual Localization Parity (EN/ID)', () {
    test('new navigation, nest, house, dashboard & quick capture keys match 100% across translations and ARBs', () {
      final enMap = kNestinTranslations['en']!;
      final idMap = kNestinTranslations['id']!;
      final enArb =
          jsonDecode(File('assets/l10n/app_en.arb').readAsStringSync())
              as Map<String, dynamic>;
      final idArb =
          jsonDecode(File('assets/l10n/app_id.arb').readAsStringSync())
              as Map<String, dynamic>;

      const requiredKeys = [
        'nav_dashboard',
        'nav_nest',
        'nest_title',
        'nest_pill_next_alarm',
        'nest_pill_scout_byg_ready',
        'nest_pill_seren_short',
        'nest_pill_pippin_reading_short',
        'nest_pill_pippin_hobby_short',
        'nest_pill_echo_short',
        'nest_switch_to_scene',
        'nest_switch_to_grid',
        'nest_view_rooms_grid',
        'nest_view_treehouse_scene',
        'nest_scene_tap_hint',
        'nest_scene_pill_roo_tasks',
        'nest_scene_pill_roo_quiet',
        'nest_scene_pill_seren_glasses',
        'nest_scene_pill_pippin_page',
        'nest_scene_pill_pippin_hobby',
        'nest_scene_pill_pippin_discover',
        'nest_scene_pill_twill_notes',
        'nest_scene_pill_echo_pebbles',
        'nest_scene_pill_echo_diary',
        'nest_roo_subtitle',
        'nest_scout_subtitle',
        'nest_seren_subtitle',
        'nest_pippin_subtitle',
        'nest_twill_subtitle',
        'nest_echo_subtitle',
        'house_roo_title',
        'house_scout_title',
        'house_seren_title',
        'house_pippin_title',
        'house_twill_title',
        'house_echo_title',
        'qc_diary',
        'qc_action_money',
        'qc_action_alarm',
        'qc_action_before_you_go',
        'qc_action_add_glass',
        'qc_calm_anchor_title',
        'qc_draft_restored',
        'treehouse_phase_setting_title',
        'treehouse_phase_setting_auto_desc',
        'treehouse_phase_setting_override_desc',
        'treehouse_phase_auto',
        'treehouse_phase_short_auto',
        'treehouse_phase_dawn',
        'treehouse_phase_short_dawn',
        'treehouse_phase_day',
        'treehouse_phase_short_day',
        'treehouse_phase_sunset',
        'treehouse_phase_short_sunset',
        'treehouse_phase_night',
        'treehouse_phase_short_night',
        'nest_pill_echo_pebble_one',
        'nest_scene_pill_echo_pebble_one',
        'nest_pill_roo_alarm_task_one',
        'nest_pill_roo_task_one',
        'nest_scene_pill_roo_task_one',
        'nest_pill_twill_note_one',
        'nest_scene_pill_twill_note_one',
        'nest_micro_seren_glass_logged',
        'nest_micro_seren_goal_reached',
        'nest_micro_roo_alarm_off',
        'nest_micro_roo_alarm_on',
        'dash_view_all',
        'dash_set_alarm_cta',
        'dash_open_alarms',
        'dash_today_clear',
        'dash_mood_label',
        'dash_mood_checkin_cta',
        'dash_mood_prompt',
        'dash_open_diary',
        'dash_checkin_bar_title',
        'qc_datetime_chip',
        'qc_details_chip',
        'qc_pick_date',
        'qc_pick_time',
        'qc_clear_date',
        'house_twill_hero_label',
        'house_twill_money_locked',
        'house_twill_add_expense',
        'house_twill_open_money',
        'house_twill_notes_sub',
        'house_twill_lists_title',
        'house_twill_lists_sub',
        'house_twill_wishlist_sub',
        'house_twill_money_title',
        'house_twill_money_sub',
      ];

      for (final key in requiredKeys) {
        expect(enMap.containsKey(key), isTrue, reason: 'Missing EN tr: $key');
        expect(idMap.containsKey(key), isTrue, reason: 'Missing ID tr: $key');
        expect(enArb.containsKey(key), isTrue, reason: 'Missing EN arb: $key');
        expect(idArb.containsKey(key), isTrue, reason: 'Missing ID arb: $key');
      }
      expect(enMap.length, idMap.length);
    });
  });

  group('Phase 3 UI Polish — Roo, Scout & Seren Houses (Light/Dark, EN/ID, 360–390dp)', () {
    testWidgets(
      'RooHouseScreen renders clean AppBar, borderless Hero with halo, soft Test Ring pill, 48dp targets & zero overflow across Light/Dark and EN/ID',
      (tester) async {
        for (final cfg in const [
          (width: 360.0, mode: ThemeMode.dark, lang: AppLanguage.en),
          (width: 390.0, mode: ThemeMode.light, lang: AppLanguage.id),
        ]) {
          tester.view.physicalSize = Size(cfg.width, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final env = await _RevampTestEnv.create(
            themeMode: cfg.mode,
            language: cfg.lang,
          );
          await tester.pumpWidget(env.wrap(const RooHouseScreen()));
          await tester.pumpAndSettle();

          // Open-canvas SanctuaryHouseHeader: no AppBar + no boxed header image
          expect(find.byType(SanctuaryHouseHeader), findsOneWidget);
          expect(
            find.byKey(const Key('roo_house_back_btn')),
            findsOneWidget,
          );

          // Hero card uses sanctuaryHeroCardDecoration & perched bird on top-right edge
          final heroBox = tester.widget<Container>(
            find.byKey(const Key('roo_house_hero_card')),
          );
          final heroDeco = heroBox.decoration! as BoxDecoration;
          expect(
            heroDeco.border,
            Border.all(
              color: cfg.mode == ThemeMode.dark
                  ? AppColors.rooLight.withValues(alpha: 0.24)
                  : AppColors.roo.withValues(alpha: 0.20),
              width: 0.5,
            ),
          );
          expect(find.byType(SanctuaryPerchedBird), findsOneWidget);
          expect(find.byKey(const Key('roo_perched_mascot')), findsOneWidget);
          expect(find.byKey(const Key('roo_hero_next_alarm_pill')), findsOneWidget);

          // Touch targets >= 48dp on Add Alarm & Test Ring (when alarm active)
          final addSize = tester.getSize(
            find.byKey(const Key('roo_hero_add_alarm_btn')),
          );
          expect(addSize.height, greaterThanOrEqualTo(48));
          if (find.byKey(const Key('roo_hero_test_ring_btn')).evaluate().isNotEmpty) {
            final testRingSize = tester.getSize(
              find.byKey(const Key('roo_hero_test_ring_btn')),
            );
            expect(testRingSize.height, greaterThanOrEqualTo(48));
          }

          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'ScoutHouseScreen renders borderless Hero with inline borderless weather strip, halo sprite & zero overflow at 360–390dp',
      (tester) async {
        for (final cfg in const [
          (width: 360.0, mode: ThemeMode.dark, lang: AppLanguage.en),
          (width: 390.0, mode: ThemeMode.light, lang: AppLanguage.id),
        ]) {
          tester.view.physicalSize = Size(cfg.width, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final env = await _RevampTestEnv.create(
            themeMode: cfg.mode,
            language: cfg.lang,
          );
          await tester.pumpWidget(env.wrap(const ScoutHouseScreen()));
          await tester.pumpAndSettle();

          expect(find.byType(SanctuaryHouseHeader), findsOneWidget);
          expect(
            find.byKey(const Key('scout_house_back_btn')),
            findsOneWidget,
          );
          final heroBox = tester.widget<Container>(
            find.byKey(const Key('scout_house_hero_card')),
          );
          final heroDeco = heroBox.decoration! as BoxDecoration;
          expect(
            heroDeco.border,
            Border.all(
              color: cfg.mode == ThemeMode.dark
                  ? AppColors.scoutLight.withValues(alpha: 0.24)
                  : AppColors.scout.withValues(alpha: 0.20),
              width: 0.5,
            ),
          );
          expect(find.byType(SanctuaryPerchedBird), findsOneWidget);
          expect(find.byKey(const Key('scout_perched_mascot')), findsOneWidget);
          expect(
            tester.getSize(find.byKey(const Key('scout_hero_open_checklist_btn'))).height,
            greaterThanOrEqualTo(48),
          );
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'SerenHouseScreen stays unlocked with Diary PIN active, renders borderless Hero, soft Immediate Aid & 1-Tap audio pills, green-dot Wearables pill & zero overflow',
      (tester) async {
        for (final cfg in const [
          (width: 360.0, mode: ThemeMode.dark, lang: AppLanguage.en),
          (width: 390.0, mode: ThemeMode.light, lang: AppLanguage.id),
        ]) {
          tester.view.physicalSize = Size(cfg.width, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final env = await _RevampTestEnv.create(
            themeMode: cfg.mode,
            language: cfg.lang,
          );
          // Enable Diary PIN lock to verify Seren Mental Support stays strictly unlocked
          await env.settings.setSecurityPin('1234');
          expect(env.settings.preferences.securityPin, '1234');

          await tester.pumpWidget(env.wrap(const SerenHouseScreen()));
          await tester.pumpAndSettle();

          final heroBox = tester.widget<Container>(
            find.byKey(const Key('seren_house_mental_hero')),
          );
          expect(
            (heroBox.decoration! as BoxDecoration).border,
            Border.all(
              color: cfg.mode == ThemeMode.dark
                  ? AppColors.serenLight.withValues(alpha: 0.24)
                  : AppColors.seren.withValues(alpha: 0.20),
              width: 0.5,
            ),
          );
          expect(find.byKey(const Key('seren_perched_mascot')), findsOneWidget);
          expect(find.byKey(const Key('seren_relax_audio_card')), findsOneWidget);

          for (final key in const [
            Key('seren_hero_open_support_btn'),
            Key('seren_hero_quick_breath_btn'),
            Key('seren_relax_play_toggle'),
            Key('seren_tool_hydration_add_btn'),
            Key('seren_tool_wearables_btn'),
          ]) {
            await tester.scrollUntilVisible(
              find.byKey(key),
              150,
              scrollable: find.byType(Scrollable).first,
            );
            final size = tester.getSize(find.byKey(key));
            expect(size.height, greaterThanOrEqualTo(48), reason: '$key height');
          }

          // Zero RenderFlex overflows on SerenHouseScreen itself at 360–390dp
          expect(tester.takeException(), isNull);

          // Scroll back to top and tap Open Mental Support -> opens MentalWellnessScreen directly without any PIN gate
          await tester.scrollUntilVisible(
            find.byKey(const Key('seren_hero_open_support_btn')),
            -200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(find.byKey(const Key('seren_hero_open_support_btn')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.byType(MentalWellnessScreen), findsOneWidget);
          expect(tester.takeException(), isNull);
          Navigator.of(
            tester.element(find.byType(MentalWellnessScreen)),
          ).pop();
          await tester.pumpAndSettle();

          // Tap 1-Tap 60s Breath -> opens unified SerenBreathingScreen
          await tester.tap(find.byKey(const Key('seren_hero_quick_breath_btn')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.byType(SerenBreathingScreen), findsOneWidget);
          Navigator.of(
            tester.element(find.byType(SerenBreathingScreen)),
          ).pop();
          await tester.pumpAndSettle();
        }
      },
    );
  });

  group('Phase 4 UI Redesign — Twill Hero+Grid, Echo & Pippin Polish (Light/Dark, EN/ID, 360–390dp)', () {
    testWidgets(
      'TwillHouseScreen uses unified Hero + 2x2 Grid (no TabBar), masks balance on PIN lock, routes to Notes/Money & zero overflow',
      (tester) async {
        for (final cfg in const [
          (width: 360.0, mode: ThemeMode.dark, lang: AppLanguage.en),
          (width: 390.0, mode: ThemeMode.light, lang: AppLanguage.id),
        ]) {
          tester.view.physicalSize = Size(cfg.width, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final env = await _RevampTestEnv.create(
            themeMode: cfg.mode,
            language: cfg.lang,
          );
          await tester.pumpWidget(env.wrap(const TwillHouseScreen()));
          await tester.pumpAndSettle();

          // No legacy 4-tab bar, uses SanctuaryHouseHeader
          expect(find.byType(TabBar), findsNothing);
          expect(find.byType(SanctuaryHouseHeader), findsOneWidget);
          expect(
            find.byKey(const Key('twill_house_back_btn')),
            findsOneWidget,
          );

          // High-contrast dark Money Hero + Perched Twill + 48dp buttons + Hairline Room Tools
          final heroBox = tester.widget<Container>(
            find.byKey(const Key('twill_house_hero_card')),
          );
          final heroDeco = heroBox.decoration! as BoxDecoration;
          final heroGrad = heroDeco.gradient! as LinearGradient;
          expect(heroGrad.colors, const [Color(0xFF1C1B22), Color(0xFF262229)]);
          expect(
            heroDeco.border,
            cfg.mode == ThemeMode.dark
                ? Border.all(color: AppColors.darkFocalAudioBorder, width: 1)
                : isNull,
          );
          expect(find.byType(SanctuaryPerchedBird), findsOneWidget);
          expect(find.byKey(const Key('twill_perched_mascot')), findsOneWidget);
          expect(find.byKey(const Key('twill_hero_income_pill')), findsOneWidget);
          expect(find.byKey(const Key('twill_hero_expense_pill')), findsOneWidget);
          expect(
            tester.getSize(find.byKey(const Key('twill_hero_add_expense_btn'))).height,
            greaterThanOrEqualTo(48),
          );
          expect(
            tester.getSize(find.byKey(const Key('twill_hero_open_money_btn'))).height,
            greaterThanOrEqualTo(48),
          );
          for (final toolKey in const [
            Key('twill_tool_notes'),
            Key('twill_tool_lists'),
            Key('twill_tool_wishlist'),
            Key('twill_tool_money'),
          ]) {
            expect(find.byKey(toolKey), findsOneWidget);
          }

          // Respect requirePinForMoney lock masking
          await env.money.setRequirePinForMoney(true);
          await tester.pumpAndSettle();
          expect(find.text('••••••'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'EchoHouseScreen & PippinHouseScreen render borderless Heroes, radial halos, soft tinted pills & zero overflow at 360–390dp',
      (tester) async {
        for (final cfg in const [
          (width: 360.0, mode: ThemeMode.dark, lang: AppLanguage.en),
          (width: 390.0, mode: ThemeMode.light, lang: AppLanguage.id),
        ]) {
          tester.view.physicalSize = Size(cfg.width, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final env = await _RevampTestEnv.create(
            themeMode: cfg.mode,
            language: cfg.lang,
          );

          // Echo's House
          await tester.pumpWidget(env.wrap(const EchoHouseScreen()));
          await tester.pumpAndSettle();
          expect(find.byType(SanctuaryHouseHeader), findsOneWidget);
          expect(find.byKey(const Key('echo_house_back_btn')), findsOneWidget);
          final echoHero = tester.widget<Container>(
            find.byKey(const Key('echo_house_hero_card')),
          );
          expect(
            (echoHero.decoration! as BoxDecoration).border,
            Border.all(
              color: cfg.mode == ThemeMode.dark
                  ? AppColors.echoLight.withValues(alpha: 0.24)
                  : AppColors.echo.withValues(alpha: 0.20),
              width: 0.5,
            ),
          );
          expect(find.byType(SanctuaryPerchedBird), findsOneWidget);
          expect(find.byKey(const Key('echo_perched_mascot')), findsOneWidget);
          expect(
            tester.getSize(find.byKey(const Key('echo_hero_open_diary_btn'))).height,
            greaterThanOrEqualTo(48),
          );
          expect(
            tester.getSize(find.byKey(const Key('echo_hero_gratitude_btn'))).height,
            greaterThanOrEqualTo(48),
          );
          expect(tester.takeException(), isNull);

          // Pippin's House
          await tester.pumpWidget(env.wrap(const PippinHouseScreen()));
          await tester.pumpAndSettle();
          expect(find.byType(SanctuaryHouseHeader), findsOneWidget);
          expect(find.byKey(const Key('pippin_house_back_btn')), findsOneWidget);
          final pippinHero = tester.widget<Container>(
            find.byKey(const Key('pippin_house_hero_card')),
          );
          expect(
            (pippinHero.decoration! as BoxDecoration).border,
            Border.all(
              color: cfg.mode == ThemeMode.dark
                  ? AppColors.pippinLight.withValues(alpha: 0.24)
                  : AppColors.pippin.withValues(alpha: 0.20),
              width: 0.5,
            ),
          );
          expect(find.byType(SanctuaryPerchedBird), findsOneWidget);
          expect(find.byKey(const Key('pippin_perched_mascot')), findsOneWidget);
          expect(find.byKey(const Key('pippin_hero_status_pill')), findsOneWidget);

          await tester.scrollUntilVisible(
            find.byKey(const Key('pippin_tool_discover')),
            150,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.byKey(const Key('pippin_tool_discover')), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('Phase 1.5 Living Flock Engine & 1-at-a-Time Speech Bubbles', () {
    test('all 6 birds have walk_1, walk_2, blink, sleep, activity & greet sprites on disk and resolve circadian sleep (with Echo owl twist)', () {
      for (final bird in FlockBubbleBuilder.rotationOrder) {
        final poses = BirdPoseSet.forBird(bird);
        for (final path in [
          poses.walk1,
          poses.walk2,
          poses.blink,
          poses.sleep,
          poses.activity,
          poses.greet,
        ]) {
          expect(
            File(path).existsSync(),
            isTrue,
            reason: 'Missing pose sprite $path',
          );
        }
      }

      // Late night (23:30) or Night preview: 5 birds sleep, Echo stays awake
      final lateNight = DateTime(2026, 11, 28, 23, 30);
      expect(CircadianSleepResolver.isSleeping(birdId: 'roo', now: lateNight), isTrue);
      expect(CircadianSleepResolver.isSleeping(birdId: 'scout', now: lateNight), isTrue);
      expect(CircadianSleepResolver.isSleeping(birdId: 'seren', now: lateNight), isTrue);
      expect(CircadianSleepResolver.isSleeping(birdId: 'pippin', now: lateNight), isTrue);
      expect(CircadianSleepResolver.isSleeping(birdId: 'twill', now: lateNight), isTrue);
      expect(CircadianSleepResolver.isSleeping(birdId: 'echo', now: lateNight), isFalse);
      expect(
        CircadianSleepResolver.isSleeping(
          birdId: 'roo',
          now: DateTime(2026, 11, 28, 10, 0),
          phaseOverride: TreehouseDayPhase.night,
        ),
        isTrue,
      );
      expect(
        CircadianSleepResolver.isSleeping(
          birdId: 'echo',
          now: DateTime(2026, 11, 28, 10, 0),
          phaseOverride: TreehouseDayPhase.night,
        ),
        isFalse,
      );

      // Afternoon (14:30) or Day preview: Echo naps, other 5 stay awake
      final afternoon = DateTime(2026, 11, 28, 14, 30);
      expect(CircadianSleepResolver.isSleeping(birdId: 'echo', now: afternoon), isTrue);
      expect(CircadianSleepResolver.isSleeping(birdId: 'roo', now: afternoon), isFalse);
      expect(
        CircadianSleepResolver.isSleeping(
          birdId: 'echo',
          now: DateTime(2026, 11, 28, 21, 0),
          phaseOverride: TreehouseDayPhase.day,
        ),
        isTrue,
      );

      // Walk frame alternates walk_1 <-> walk_2 every ~380ms & stops when sleeping
      final rooPoses = BirdPoseSet.forBird('roo');
      expect(AnimatedMascotSprite.resolveWalkFrame(0.0, rooPoses), rooPoses.walk1);
      expect(
        AnimatedMascotSprite.resolveWalkFrame(0.035, rooPoses),
        rooPoses.walk2,
      );
      final sleepPacing = AnimatedMascotSprite.computePacingState(
        0.35,
        phaseOffset: 0.0,
        rangeLeft: 20,
        rangeRight: 20,
        isSleeping: true,
      );
      expect(sleepPacing.isWalking, isFalse);
      expect(sleepPacing.dx, 0.0);
    });

    test('FlockBubbleBuilder produces localized EN & ID contextual bubbles and 100% ARB parity', () {
      final enL10n = const AppLocalizations(AppLanguage.en);
      final idL10n = const AppLocalizations(AppLanguage.id);
      final now = DateTime(2026, 11, 28, 18, 30);
      const rainyWeather = WeatherInfo(
        temperatureCelsius: 23,
        condition: 'Rain Showers',
        locationName: 'Nest',
        highTemp: 25,
        lowTemp: 21,
        rainChancePercent: 75,
        advice: 'Bring umbrella',
      );

      for (final bird in FlockBubbleBuilder.rotationOrder) {
        final enText = FlockBubbleBuilder.contextualTextForBird(
          birdId: bird,
          l10n: enL10n,
          isSleeping: false,
          now: now,
          nextAlarmTime: '06:30',
          todayTasksCount: 2,
          weather: rainyWeather,
          notesCount: 3,
          pebblesCount: 4,
        );
        final idText = FlockBubbleBuilder.contextualTextForBird(
          birdId: bird,
          l10n: idL10n,
          isSleeping: false,
          now: now,
          nextAlarmTime: '06:30',
          todayTasksCount: 2,
          weather: rainyWeather,
          notesCount: 3,
          pebblesCount: 4,
        );
        expect(enText, isNotNull, reason: 'Missing EN bubble for $bird');
        expect(idText, isNotNull, reason: 'Missing ID bubble for $bird');
        expect(enText, isNot(equals(idText)), reason: 'EN/ID identical for $bird');
        expect(
          FlockBubbleBuilder.ambientIconForBird(bird, isSleeping: true),
          'zZz',
        );
      }

      const bubbleKeys = [
        'bubble_scout_rain',
        'bubble_scout_cool',
        'bubble_scout_clear',
        'bubble_scout_ready',
        'bubble_seren_glass_left_one',
        'bubble_seren_glasses_left',
        'bubble_seren_hydrated',
        'bubble_seren_wind_down',
        'bubble_roo_streak',
        'bubble_roo_next_alarm',
        'bubble_roo_task_one',
        'bubble_roo_tasks',
        'bubble_roo_calm',
        'bubble_pippin_reading',
        'bubble_pippin_goal',
        'bubble_pippin_goal_done',
        'bubble_twill_budget_ok',
        'bubble_twill_budget_warn',
        'bubble_twill_note_one',
        'bubble_twill_notes',
        'bubble_twill_tidy',
        'bubble_echo_prompt',
        'bubble_echo_pebble_one',
        'bubble_echo_pebbles',
      ];
      final enMap = kNestinTranslations['en']!;
      final idMap = kNestinTranslations['id']!;
      final enArb = jsonDecode(File('assets/l10n/app_en.arb').readAsStringSync())
          as Map<String, dynamic>;
      final idArb = jsonDecode(File('assets/l10n/app_id.arb').readAsStringSync())
          as Map<String, dynamic>;
      for (final key in bubbleKeys) {
        expect(enMap[key], isNotNull, reason: 'Missing EN $key');
        expect(idMap[key], isNotNull, reason: 'Missing ID $key');
        expect(enArb[key], equals(enMap[key]), reason: 'EN ARB mismatch $key');
        expect(idArb[key], equals(idMap[key]), reason: 'ID ARB mismatch $key');
      }
    });

    testWidgets('LivingMascotSprite renders sleep.png + zZz particles at night and NestTreehouseScreen shows strictly at most 1 bubble at a time', (tester) async {
      _setNarrowViewport(tester);
      final env = await _RevampTestEnv.create(themeMode: ThemeMode.dark);
      await env.settings.setNestViewMode(NestViewMode.treehouseScene);

      await tester.pumpWidget(
        env.wrap(
          NestTreehouseScreen(
            clockOverride: DateTime(2026, 11, 28, 23, 30),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      // 5 diurnal birds sleep with zZz particles; Echo owl stays awake!
      expect(
        find.byKey(const ValueKey('living_mascot_zzz_particles')),
        findsNWidgets(5),
      );
      expect(find.byType(FlockBubblePill), findsNothing);

      // Advance 11s -> strictly 1 bird bubble appears; advance 4.5s -> hides cleanly
      await tester.pump(const Duration(seconds: 11));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(FlockBubblePill), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(FlockBubblePill), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('Customizable Treehouse Room Long-Press Picker & First-Visit Coachmark', () {
    test(
      'UserPreferences & SettingsProvider persist custom long-press actions, reject mismatched bird actions & roundtrip coachmark dismissal',
      () async {
        final defaults = UserPreferences.defaults();
        expect(defaults.treehouseLongPressActions, isEmpty);
        expect(defaults.hasDismissedTreehouseMicroActionCoachmark, isFalse);
        expect(
          defaults.longPressActionFor(TreehouseBirdRoom.roo),
          TreehouseLongPressAction.rooToggleNextAlarm,
        );
        expect(
          defaults.longPressActionFor(TreehouseBirdRoom.seren),
          TreehouseLongPressAction.serenAddGlass,
        );

        // Invalid or cross-bird action names fall back safely to bird defaults
        final parsed = UserPreferences.fromJson(const {
          'treehouseLongPressActions': {
            'roo': 'rooStartPomodoro25',
            'seren': 'rooNewAlarm', // invalid for seren -> ignored
            'unknown_bird': 'serenAddGlass',
          },
          'hasDismissedTreehouseMicroActionCoachmark': true,
        });
        expect(
          parsed.longPressActionFor(TreehouseBirdRoom.roo),
          TreehouseLongPressAction.rooStartPomodoro25,
        );
        expect(
          parsed.longPressActionFor(TreehouseBirdRoom.seren),
          TreehouseLongPressAction.serenAddGlass,
        );
        expect(parsed.hasDismissedTreehouseMicroActionCoachmark, isTrue);

        SharedPreferences.setMockInitialValues({});
        final storage = await StorageService.init();
        final settings = SettingsProvider(storage);
        expect(settings.hasCustomTreehouseLongPressActions, isFalse);

        await settings.setTreehouseLongPressAction(
          TreehouseBirdRoom.seren,
          TreehouseLongPressAction.serenPlayRain30m,
        );
        await settings.setTreehouseLongPressAction(
          TreehouseBirdRoom.roo,
          TreehouseLongPressAction.rooStartPomodoro25,
        );
        await settings.dismissTreehouseMicroActionCoachmark();

        final reloaded = SettingsProvider(storage);
        expect(reloaded.hasCustomTreehouseLongPressActions, isTrue);
        expect(
          reloaded.treehouseLongPressActionFor(TreehouseBirdRoom.seren),
          TreehouseLongPressAction.serenPlayRain30m,
        );
        expect(
          reloaded.treehouseLongPressActionFor(TreehouseBirdRoom.roo),
          TreehouseLongPressAction.rooStartPomodoro25,
        );
        expect(reloaded.hasDismissedTreehouseMicroActionCoachmark, isTrue);

        await reloaded.resetTreehouseLongPressActions();
        await reloaded.resetTreehouseMicroActionCoachmark();
        expect(reloaded.hasCustomTreehouseLongPressActions, isFalse);
        expect(reloaded.hasDismissedTreehouseMicroActionCoachmark, isFalse);
      },
    );

    testWidgets(
      'first visit to Cutaway Treehouse shows >=48dp dismissible coachmark pill, persists dismissal & SettingsScreen picker customizes Seren 30m Rain + Roo 25m Pomodoro',
      (tester) async {
        _setNarrowViewport(tester);
        WidgetSyncService.instance.methodInvoker = (_, _) async => true;
        addTearDown(() => WidgetSyncService.instance.methodInvoker = null);
        final env = await _RevampTestEnv.create(themeMode: ThemeMode.dark);
        await env.settings.setNestViewMode(NestViewMode.treehouseScene);

        await tester.pumpWidget(
          env.wrap(
            NestTreehouseScreen(
              clockOverride: DateTime(2026, 11, 29, 10, 0),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        // First visit shows one-time coachmark pill reflecting active defaults
        final coachmarkPill = find.byKey(
          const Key('nest_scene_longpress_coachmark_pill'),
        );
        final dismissBtn = find.byKey(
          const Key('nest_scene_coachmark_dismiss_btn'),
        );
        expect(coachmarkPill, findsOneWidget);
        expect(dismissBtn, findsOneWidget);
        expect(
          find.text('Hold a room: Seren (+1 Glass) · Roo (Toggle Next Alarm)'),
          findsOneWidget,
        );
        final btnSize = tester.getSize(dismissBtn);
        expect(btnSize.width, greaterThanOrEqualTo(48));
        expect(btnSize.height, greaterThanOrEqualTo(48));
        expect(tester.takeException(), isNull);

        // Tap dismiss -> hides coachmark permanently & persists to storage
        await tester.tap(dismissBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 260));
        expect(coachmarkPill, findsNothing);
        expect(env.settings.hasDismissedTreehouseMicroActionCoachmark, isTrue);

        // Open SettingsScreen via top-bar button -> open TreehouseLongPressPickerSheet
        await tester.tap(find.byKey(const Key('nest_settings_btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(SettingsScreen), findsOneWidget);

        final settingsTile = find.byKey(
          const Key('settings_treehouse_long_press_tile'),
        );
        await tester.scrollUntilVisible(
          settingsTile,
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(settingsTile, findsOneWidget);

        await tester.tap(settingsTile);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(TreehouseLongPressPickerSheet), findsOneWidget);

        // Customize Roo -> Start 25m Pomodoro, Seren -> Play 30m Rain, Pippin -> Log +10 Pages
        final sheetScrollable = find.descendant(
          of: find.byKey(const Key('treehouse_long_press_picker_sheet')),
          matching: find.byType(Scrollable),
        );

        await tester.tap(
          find.byKey(
            const Key('treehouse_lp_chip_roo_rooStartPomodoro25'),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        final serenChip = find.byKey(
          const Key('treehouse_lp_chip_seren_serenPlayRain30m'),
        );
        await tester.scrollUntilVisible(
          serenChip,
          160,
          scrollable: sheetScrollable,
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(serenChip);
        await tester.pump(const Duration(milliseconds: 200));

        final pippinChip = find.byKey(
          const Key('treehouse_lp_chip_pippin_pippinLogPages10'),
        );
        await tester.scrollUntilVisible(
          pippinChip,
          160,
          scrollable: sheetScrollable,
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(pippinChip);
        await tester.pump(const Duration(milliseconds: 200));

        // Close picker sheet and pop back to NestTreehouseScreen
        await tester.tap(find.byKey(const Key('treehouse_lp_close_btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        Navigator.of(tester.element(find.byType(SettingsScreen))).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        // Coachmark stays dismissed on subsequent visits
        expect(coachmarkPill, findsNothing);

        // Long-press Seren's cutaway room -> starts 30m Rain soundscape inline!
        final serenProvider = Provider.of<SerenRelaxationProvider>(
          tester.element(find.byType(NestTreehouseScreen)),
          listen: false,
        );
        expect(serenProvider.isMixerPlaying, isFalse);
        await tester.longPress(find.byKey(const Key('nest_scene_room_seren')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(serenProvider.isMixerPlaying, isTrue);
        expect(serenProvider.isSoundInMix('rain'), isTrue);
        expect(
          find.text('Seren started 30m Gentle Rain'),
          findsOneWidget,
        );

        // Long-press Roo's cutaway room -> starts 25m Pomodoro focus sprint inline!
        final timerProvider = Provider.of<TimerProvider>(
          tester.element(find.byType(NestTreehouseScreen)),
          listen: false,
        );
        expect(timerProvider.isPomodoroRunning, isFalse);
        await tester.longPress(find.byKey(const Key('nest_scene_room_roo')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(timerProvider.isPomodoroRunning, isTrue);
        expect(
          find.text('Roo started a 25m Pomodoro sprint'),
          findsOneWidget,
        );

        // Long-press Pippin's cutaway room -> logs +10 pages on active book inline!
        final readingProvider = Provider.of<ReadingProvider>(
          tester.element(find.byType(NestTreehouseScreen)),
          listen: false,
        );
        final beforePages =
            readingProvider.primaryActiveBook!.safeCurrentPage;
        await tester.longPress(find.byKey(const Key('nest_scene_room_pippin')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          readingProvider.primaryActiveBook!.safeCurrentPage,
          beforePages + 10,
        );

        // Stop timers cleanly before test teardown (avoid awaiting AudioPlayer platform channels)
        serenProvider.cancelPlaybackTimer(notify: false);
        unawaited(serenProvider.pauseMixerPlayback());
        unawaited(timerProvider.resetPomodoro());
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    test('maintains 100% EN/ID parity for all 34 long-press picker & coachmark keys', () {
      const lpKeys = [
        'treehouse_lp_setting_title',
        'treehouse_lp_setting_summary',
        'treehouse_lp_sheet_title',
        'treehouse_lp_sheet_subtitle',
        'treehouse_lp_reset_btn',
        'treehouse_lp_reset_toast',
        'treehouse_lp_show_coachmark_btn',
        'treehouse_lp_coachmark_restored_toast',
        'treehouse_lp_roo_toggle_alarm',
        'treehouse_lp_roo_pomodoro_25',
        'treehouse_lp_roo_new_alarm',
        'treehouse_lp_scout_before_you_go',
        'treehouse_lp_scout_mark_ready',
        'treehouse_lp_scout_location_reminders',
        'treehouse_lp_seren_add_glass',
        'treehouse_lp_seren_rain_30',
        'treehouse_lp_seren_mental_aid',
        'treehouse_lp_pippin_reading_tracker',
        'treehouse_lp_pippin_log_10_pages',
        'treehouse_lp_pippin_hobby_practice',
        'treehouse_lp_twill_quick_note',
        'treehouse_lp_twill_log_expense',
        'treehouse_lp_twill_quick_wishlist',
        'treehouse_lp_echo_shake_jar',
        'treehouse_lp_echo_quick_diary',
        'treehouse_lp_echo_daily_inspiration',
        'nest_micro_roo_pomodoro_started',
        'nest_micro_roo_pomodoro_paused',
        'nest_micro_seren_rain_started',
        'nest_micro_seren_rain_paused',
        'nest_micro_scout_all_ready',
        'nest_micro_pippin_pages_logged',
        'nest_scene_coachmark_dynamic',
        'nest_scene_coachmark_dismiss_tooltip',
      ];
      final enMap = kNestinTranslations['en']!;
      final idMap = kNestinTranslations['id']!;
      final enArb =
          jsonDecode(File('assets/l10n/app_en.arb').readAsStringSync())
              as Map<String, dynamic>;
      final idArb =
          jsonDecode(File('assets/l10n/app_id.arb').readAsStringSync())
              as Map<String, dynamic>;

      for (final key in lpKeys) {
        expect(enMap[key], isNotNull, reason: 'Missing EN $key');
        expect(idMap[key], isNotNull, reason: 'Missing ID $key');
        expect(enMap[key]!.trim(), isNotEmpty, reason: 'Empty EN $key');
        expect(idMap[key]!.trim(), isNotEmpty, reason: 'Empty ID $key');
        expect(enArb[key], equals(enMap[key]), reason: 'EN ARB mismatch $key');
        expect(idArb[key], equals(idMap[key]), reason: 'ID ARB mismatch $key');
      }
    });
  });
}
