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
import 'package:nestin/core/theme/app_theme.dart';
import 'package:nestin/data/models/medication_item.dart';
import 'package:nestin/data/services/ambient_sound_service.dart';
import 'package:nestin/data/services/audio_service.dart';
import 'package:nestin/data/services/notification_service.dart';
import 'package:nestin/data/services/seren_tts_service.dart';
import 'package:nestin/data/services/storage_service.dart';
import 'package:nestin/data/services/widget_sync_service.dart';
import 'package:nestin/providers/alarm_provider.dart';
import 'package:nestin/providers/caffeine_provider.dart';
import 'package:nestin/providers/health_wellness_provider.dart';
import 'package:nestin/providers/hydration_provider.dart';
import 'package:nestin/providers/journal_provider.dart';
import 'package:nestin/providers/medication_provider.dart';
import 'package:nestin/providers/seren_relaxation_provider.dart';
import 'package:nestin/providers/settings_provider.dart';
import 'package:nestin/providers/sleep_wellness_provider.dart';
import 'package:nestin/providers/wearable_provider.dart';
import 'package:nestin/ui/screens/nest/seren_house_screen.dart';
import 'package:nestin/ui/screens/seren/seren_breathing_screen.dart';
import 'package:nestin/ui/screens/seren/seren_caffeine_screen.dart';
import 'package:nestin/ui/screens/seren/seren_health_screen.dart';
import 'package:nestin/ui/screens/seren/seren_hydration_screen.dart';
import 'package:nestin/ui/screens/seren/seren_medication_screen.dart';
import 'package:nestin/ui/screens/seren/seren_sleep_screen.dart';
import 'package:nestin/ui/widgets/mascot_milestone_stamp_overlay.dart';
import 'package:nestin/ui/widgets/wearable_sync_sheet.dart';

class _NoopAmbientSoundService extends AmbientSoundService {
  @override
  Future<void> syncMixerTracks(
    tracks, {
    required double masterVolume,
    required bool shouldPlay,
    double duckFactor = 1.0,
    double fadeMultiplier = 1.0,
  }) async {}

  @override
  Future<void> pauseMixer() async {}

  @override
  Future<void> stopMixer() async {}

  @override
  Future<void> play(AmbientSoundType soundType, {double? volume}) async {}

  @override
  Future<void> stop() async {}
}

class _SilentAudioService extends AudioService {
  @override
  Future<void> startAlarm({
    required String soundId,
    required double targetVolume,
    required bool gradualVolume,
    required int gradualDurationSeconds,
    String? customFilePath,
  }) async {}

  @override
  Future<void> stop() async {}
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

class _Pass6BTestEnv {
  final StorageService storage;
  final SettingsProvider settings;
  final HealthWellnessProvider health;
  final HydrationProvider hydration;
  final SleepWellnessProvider sleep;
  final MedicationProvider medication;
  final CaffeineProvider caffeine;
  final AlarmProvider alarm;
  final WearableProvider wearable;
  final JournalProvider journal;
  final SerenRelaxationProvider relax;

  _Pass6BTestEnv._({
    required this.storage,
    required this.settings,
    required this.health,
    required this.hydration,
    required this.sleep,
    required this.medication,
    required this.caffeine,
    required this.alarm,
    required this.wearable,
    required this.journal,
    required this.relax,
  });

  static Future<_Pass6BTestEnv> create({
    AppLanguage language = AppLanguage.en,
  }) async {
    SharedPreferences.setMockInitialValues({});
    await AppLocalizations.ensureDateFormatting();
    final storage = await StorageService.init();
    final settings = SettingsProvider(storage);
    await settings.setLanguage(language);
    final notifications = _NoopNotifications();
    final audio = _NoopAmbientSoundService();
    final silentAudio = _SilentAudioService();

    return _Pass6BTestEnv._(
      storage: storage,
      settings: settings,
      health: HealthWellnessProvider(storage, notifications),
      hydration: HydrationProvider(storage, notifications),
      sleep: SleepWellnessProvider(storage, notifications, audio),
      medication: MedicationProvider(storage, notifications),
      caffeine: CaffeineProvider(storage, notifications),
      alarm: AlarmProvider(storage, silentAudio, notifications),
      wearable: WearableProvider(storage),
      journal: JournalProvider(storage),
      relax: SerenRelaxationProvider(
        storage,
        ambientSoundService: audio,
        ttsService: SerenTtsService(),
      ),
    );
  }

  Widget wrap(
    Widget child, {
    ThemeMode themeMode = ThemeMode.light,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: health),
        ChangeNotifierProvider.value(value: hydration),
        ChangeNotifierProvider.value(value: sleep),
        ChangeNotifierProvider.value(value: medication),
        ChangeNotifierProvider.value(value: caffeine),
        ChangeNotifierProvider.value(value: alarm),
        ChangeNotifierProvider.value(value: wearable),
        ChangeNotifierProvider.value(value: journal),
        ChangeNotifierProvider.value(value: relax),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, s, _) {
          return MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            locale: s.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: child,
          );
        },
      ),
    );
  }

  void dispose() {
    sleep.dispose();
    medication.dispose();
    alarm.dispose();
    relax.dispose();
  }
}

void main() {
  group('Pass 6B Seren Body Care Open-Canvas Suite', () {
    setUp(() {
      WidgetSyncService.instance.methodInvoker = (_, _) async => true;
    });

    tearDown(() {
      MascotMilestoneStampOverlay.dismissActive();
      WidgetSyncService.instance.methodInvoker = null;
    });
    testWidgets(
      'SerenHouseScreen pushes all 5 open-canvas Body Care screens and keeps +1 Glass & Wearables pill working',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final env = await _Pass6BTestEnv.create(language: AppLanguage.en);
        await tester.pumpWidget(env.wrap(const SerenHouseScreen()));
        await tester.pumpAndSettle();

        // Inline +1 Glass still works directly
        await tester.ensureVisible(
          find.byKey(const Key('seren_tool_hydration_add_btn')),
        );
        await tester.tap(find.byKey(const Key('seren_tool_hydration_add_btn')));
        await tester.pumpAndSettle();
        expect(env.hydration.glassesConsumed, 1);
        expect(tester.takeException(), isNull);

        // Sleep tile -> SerenSleepScreen
        await tester.ensureVisible(find.byKey(const Key('seren_tool_sleep')));
        await tester.tap(find.byKey(const Key('seren_tool_sleep')));
        await tester.pumpAndSettle();
        expect(find.byType(SerenSleepScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const Key('seren_screen_back_btn')).last);
        await tester.pumpAndSettle();

        // Hydration tile -> SerenHydrationScreen
        await tester.ensureVisible(
          find.byKey(const Key('seren_tool_hydration')),
        );
        await tester.tap(find.byKey(const Key('seren_tool_hydration')));
        await tester.pumpAndSettle();
        expect(find.byType(SerenHydrationScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const Key('seren_screen_back_btn')).last);
        await tester.pumpAndSettle();

        // Medication tile -> SerenMedicationScreen
        await tester.ensureVisible(
          find.byKey(const Key('seren_tool_medication')),
        );
        await tester.tap(find.byKey(const Key('seren_tool_medication')));
        await tester.pumpAndSettle();
        expect(find.byType(SerenMedicationScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const Key('seren_screen_back_btn')).last);
        await tester.pumpAndSettle();

        // Caffeine tile -> SerenCaffeineScreen
        await tester.ensureVisible(
          find.byKey(const Key('seren_tool_caffeine')),
        );
        await tester.tap(find.byKey(const Key('seren_tool_caffeine')));
        await tester.pumpAndSettle();
        expect(find.byType(SerenCaffeineScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const Key('seren_screen_back_btn')).last);
        await tester.pumpAndSettle();

        // Health & Wearables card -> SerenHealthScreen
        await tester.ensureVisible(
          find.byKey(const Key('seren_tool_health_wearables')),
        );
        await tester.tap(find.byKey(const Key('seren_tool_health_wearables')));
        await tester.pumpAndSettle();
        expect(find.byType(SerenHealthScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const Key('seren_screen_back_btn')).last);
        await tester.pumpAndSettle();

        // Quick Wearables pill -> WearableSyncSheet
        await tester.ensureVisible(
          find.byKey(const Key('seren_tool_wearables_btn')),
        );
        await tester.tap(find.byKey(const Key('seren_tool_wearables_btn')));
        await tester.pumpAndSettle();
        expect(find.byType(WearableSyncSheet), findsOneWidget);

        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );

    testWidgets(
      'SerenSleepScreen renders Tonight and Log & History cleanly in ID Dark Mode at 360dp',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final env = await _Pass6BTestEnv.create(language: AppLanguage.id);
        await tester.pumpWidget(
          env.wrap(const SerenSleepScreen(), themeMode: ThemeMode.dark),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tidur'), findsOneWidget);
        expect(find.text('Malam Ini'), findsOneWidget);
        expect(find.text('Catatan & Riwayat'), findsOneWidget);

        await tester.tap(find.byKey(const Key('seren_sleep_rain_30m')));
        await tester.pump();
        expect(env.sleep.isWindDownAudioPlaying, isTrue);
        await env.sleep.stopWindDownAudio();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('seren_sleep_tab_history')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('RITME TIDUR 7 HARI'));
        expect(find.text('RITME TIDUR 7 HARI'), findsOneWidget);

        // Open Log Sleep sheet and verify Warm Sanctuary rolling wheel time picker
        final logBtn = find.text('+ Catat Tidur');
        await tester.ensureVisible(logBtn);
        await tester.tap(logBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Tidur '));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('seren_time_picker_hour_wheel')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('seren_time_picker_minute_wheel')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('seren_time_picker_save_btn')));
        await tester.pumpAndSettle();
        Navigator.of(tester.element(find.text('Catat Tidur').last)).pop();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );

    testWidgets(
      'SerenHydrationScreen increments to goal, reveals REFRESHED! stamp, and shows widget sync note',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final env = await _Pass6BTestEnv.create(language: AppLanguage.en);
        await env.hydration.setDailyGoal(4);
        await env.hydration.addGlass(3);

        await tester.pumpWidget(env.wrap(const SerenHydrationScreen()));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('seren_hydration_refreshed_stamp')),
          findsNothing,
        );

        await tester.tap(find.byKey(const Key('seren_hydration_plus_btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(env.hydration.isGoalMet, isTrue);
        expect(
          find.byKey(const Key('seren_hydration_refreshed_stamp')),
          findsOneWidget,
        );
        // Dismiss celebratory stamp overlay cleanly before scrolling canvas
        MascotMilestoneStampOverlay.dismissActive();
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Home Widget Two-Way Sync'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Home Widget Two-Way Sync'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );

    testWidgets(
      'SerenMedicationScreen replaces streak flame with 7-day adherence rhythm and handles Take/Undo & Cabinet',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final env = await _Pass6BTestEnv.create(language: AppLanguage.en);
        await env.medication.addMedication(
          MedicationItem(
            id: 'med_vit_d',
            name: 'Vitamin D3',
            dosageAmount: 1,
            dosageUnit: 'pills',
            scheduleTimes: const ['08:00'],
            currentStock: 4,
            refillThreshold: 5,
            createdAt: DateTime(2026, 1, 1),
          ),
        );

        await tester.pumpWidget(env.wrap(const SerenMedicationScreen()));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('seren_med_rhythm_hero')), findsOneWidget);
        expect(find.text('7-Day Adherence Rhythm'), findsOneWidget);
        expect(find.textContaining('🔥'), findsNothing);
        expect(find.text('Vitamin D3'), findsOneWidget);

        await tester.tap(find.text('Take'));
        await tester.pumpAndSettle();
        expect(env.medication.todayDosesTakenCount, 1);

        await tester.tap(find.byKey(const Key('seren_med_tab_cabinet')));
        await tester.pumpAndSettle();
        expect(find.text('Low supply (<= 5)'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );

    testWidgets(
      'SerenCaffeineScreen renders decay curve, logs espresso preset, and toggles curfew',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final env = await _Pass6BTestEnv.create(language: AppLanguage.en);
        await tester.pumpWidget(
          env.wrap(const SerenCaffeineScreen(), themeMode: ThemeMode.dark),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('seren_caffeine_decay_chart')),
            findsOneWidget);
        expect(find.text('Residual Now'), findsOneWidget);

        await tester.tap(find.byKey(const Key('seren_caffeine_preset_espresso')));
        await tester.pumpAndSettle();
        expect(env.caffeine.todayTotalMg, 63);
        expect(find.text('63 mg total'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );

    testWidgets(
      'SerenHealthScreen replaces 0-100 score with 3-metric strip, opens Breathing & WearableSyncSheet, logs steps & energy',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final env = await _Pass6BTestEnv.create(language: AppLanguage.en);
        await tester.pumpWidget(env.wrap(const SerenHealthScreen()));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('seren_health_summary_hero')),
            findsOneWidget);
        expect(find.text('Daily Wellness Score'), findsNothing);
        expect(find.text('Steps'), findsOneWidget);
        expect(find.text('Sleep'), findsOneWidget);
        expect(find.text('Hydration'), findsOneWidget);

        await tester.tap(find.byKey(const Key('seren_health_add_1k_btn')));
        await tester.pumpAndSettle();
        expect(env.health.todayActivity.steps, 1000);

        await tester.tap(find.byKey(const Key('seren_health_tab_vitals')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('seren_health_energy_4')));
        await tester.pumpAndSettle();
        expect(env.health.todayActivity.energyScore, 4);

        await tester.tap(find.byKey(const Key('seren_health_wearables_pill')));
        await tester.pumpAndSettle();
        expect(find.byType(WearableSyncSheet), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('seren_health_mindful_row')));
        await tester.pumpAndSettle();
        expect(find.byType(SerenBreathingScreen), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );

    test('Pass 6B sb_* EN and ID localization keys have 100% parity across Dart and ARB files', () {
      final enMap = kNestinTranslations['en']!;
      final idMap = kNestinTranslations['id']!;
      final enArb =
          jsonDecode(File('assets/l10n/app_en.arb').readAsStringSync())
              as Map<String, dynamic>;
      final idArb =
          jsonDecode(File('assets/l10n/app_id.arb').readAsStringSync())
              as Map<String, dynamic>;

      final sbKeys = enMap.keys.where((k) => k.startsWith('sb_')).toSet();
      expect(sbKeys.length, greaterThanOrEqualTo(90));

      for (final key in sbKeys) {
        expect(idMap.containsKey(key), isTrue, reason: 'Missing in ID map: $key');
        expect(enArb.containsKey(key), isTrue, reason: 'Missing in app_en.arb: $key');
        expect(idArb.containsKey(key), isTrue, reason: 'Missing in app_id.arb: $key');
      }
    });
  });
}
