import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nestin/core/l10n/app_language.dart';
import 'package:nestin/core/l10n/app_localizations.dart';
import 'package:nestin/core/l10n/app_translations.dart';
import 'package:nestin/core/theme/app_colors.dart';
import 'package:nestin/core/theme/app_theme.dart';
import 'package:nestin/data/models/mental_wellness_models.dart';
import 'package:nestin/data/services/ambient_sound_service.dart';
import 'package:nestin/data/services/device_control_service.dart';
import 'package:nestin/data/services/notification_service.dart';
import 'package:nestin/data/services/seren_tts_service.dart';
import 'package:nestin/data/services/storage_service.dart';
import 'package:nestin/providers/break_the_cycle_provider.dart';
import 'package:nestin/providers/collection_provider.dart';
import 'package:nestin/providers/health_wellness_provider.dart';
import 'package:nestin/providers/hydration_provider.dart';
import 'package:nestin/providers/journal_provider.dart';
import 'package:nestin/providers/note_provider.dart';
import 'package:nestin/providers/reminder_provider.dart';
import 'package:nestin/providers/seren_relaxation_provider.dart';
import 'package:nestin/providers/settings_provider.dart';
import 'package:nestin/providers/task_provider.dart';
import 'package:nestin/ui/screens/seren/comfort_and_habits_screen.dart';
import 'package:nestin/ui/screens/seren/mental_wellness_screen.dart';
import 'package:nestin/ui/widgets/quick_capture_sheet.dart';
import 'package:nestin/ui/widgets/security_pin_gate_sheet.dart';
import 'package:nestin/ui/widgets/seren_wellness_summary_card.dart';
import 'package:nestin/ui/widgets/seren/mindful_app_pause_dialog.dart';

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

Future<void> _pumpStarry(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

Future<StorageService> _initFreshStorage() async {
  SharedPreferences.setMockInitialValues({});
  return StorageService.init();
}

Widget _wrapWithApp({
  required StorageService storage,
  required BreakTheCycleProvider btc,
  required SettingsProvider settings,
  required JournalProvider journal,
  SerenRelaxationProvider? seren,
  ThemeMode? themeMode,
  bool disableAnimations = false,
  required Widget child,
}) {
  return MultiProvider(
    providers: [
      Provider<StorageService>.value(value: storage),
      ChangeNotifierProvider<SettingsProvider>.value(value: settings),
      ChangeNotifierProvider<BreakTheCycleProvider>.value(value: btc),
      ChangeNotifierProvider<JournalProvider>.value(value: journal),
      if (seren != null)
        ChangeNotifierProvider<SerenRelaxationProvider>.value(value: seren),
      ChangeNotifierProvider<HydrationProvider>(
        create: (_) => HydrationProvider(storage, NotificationService()),
      ),
      ChangeNotifierProvider<HealthWellnessProvider>(
        create: (_) => HealthWellnessProvider(storage, NotificationService()),
      ),
      ChangeNotifierProvider<NoteProvider>(
        create: (_) => NoteProvider(storage),
      ),
      ChangeNotifierProvider<TaskProvider>(
        create: (_) => TaskProvider(storage),
      ),
      ChangeNotifierProvider<ReminderProvider>(
        create: (_) => ReminderProvider(storage, NotificationService()),
      ),
      ChangeNotifierProvider<CollectionProvider>(
        create: (_) => CollectionProvider(storage),
      ),
    ],
    child: Consumer<SettingsProvider>(
      builder: (_, s, _) => MediaQuery(
        data: MediaQueryData(
          size: const Size(800, 600),
          disableAnimations: disableAnimations,
        ),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode ?? s.themeMode,
          locale: s.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: child,
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Models, Persistence & Anti-Guilt Invariants', () {
    test('MentalWellnessStateData serializes cleanly with zero guilt/streak keys', () async {
      final storage = await _initFreshStorage();
      final now = DateTime(2026, 11, 19, 20, 30);

      final goal = PersonalCommitmentGoal(
        id: 'goal_1',
        behaviorTitle: 'Late-night scrolling',
        intention: ChangeIntentionType.reduce,
        myWhy: 'Rested mornings',
        createdAt: now,
        updatedAt: now,
      );

      final pauseCfg = MindfulAppPauseConfig(
        isEnabled: true,
        monitoredPackages: const ['com.android.chrome'],
        monitoredAppNames: const {'com.android.chrome': 'Chrome'},
        pauseDurationSeconds: 4,
        cooldownGraceMinutes: 20,
        vulnerableHoursOnly: true,
        vulnerableStartHour: 22,
        vulnerableEndHour: 6,
      );

      final data = MentalWellnessStateData(
        comfortKitItems: ComfortKitItem.defaultStarterItems(now: now),
        commitments: [goal],
        mindfulAppPauseConfig: pauseCfg,
        personalBoundaries: PersonalBoundaryItem.defaultBoundaries(),
        qualitativeProgress: const QualitativeChangeProgress(
          reflectionsCompletedCount: 2,
          strategiesTriedCount: 4,
          goalsShapedCount: 1,
        ),
      );

      final encoded = jsonEncode(data.toJson());
      expect(encoded.contains('daysClean'), isFalse);
      expect(encoded.contains('streakCount'), isFalse);
      expect(encoded.contains('failureCount'), isFalse);

      await storage.saveMentalWellnessData(data);
      final backup = storage.exportFullBackupJson();

      // Clear and restore from full JSON backup
      final storage2 = await _initFreshStorage();
      final restored = await storage2.restoreFullBackupJson(backup);
      expect(restored, isTrue);

      final reloaded = storage2.loadMentalWellnessData();
      expect(reloaded.commitments.length, equals(1));
      expect(reloaded.commitments.first.myWhy, equals('Rested mornings'));
      expect(reloaded.mindfulAppPauseConfig.cooldownGraceMinutes, equals(20));
      expect(reloaded.qualitativeProgress.strategiesTriedCount, equals(4));
    });

    test('Shame-free setback reflection never resets qualitative progress', () async {
      final storage = await _initFreshStorage();
      final btc = BreakTheCycleProvider(storage);

      await btc.recordGroundingCompleted();
      await btc.recordUrgeSurfingCompleted();
      await btc.recordHealthyAlternativeExplored('alt_read_pages');

      final before = btc.qualitativeProgress;
      expect(before.groundingSessionsCompletedCount, equals(1));
      expect(before.strategiesTriedCount, equals(2));
      expect(before.alternativesExploredCount, equals(1));

      await btc.addRecoveryReflection(
        RecoveryReflectionEntry(
          id: 'rec_1',
          createdAt: DateTime(2026, 11, 19, 21, 0),
          whatHappened: 'Scrolled longer than planned after work stress',
          underlyingNeedOrFeeling: 'Exhausted',
          selfCompassionNote: 'I can rest now without blaming myself',
          nextSmallAdjustment: 'Put phone across room after 22:00',
        ),
      );

      final after = btc.qualitativeProgress;
      expect(after.groundingSessionsCompletedCount, equals(1));
      expect(after.strategiesTriedCount, equals(2));
      expect(after.alternativesExploredCount, equals(1));
      expect(after.reflectionsCompletedCount, equals(1));
      expect(btc.recoveryReflections.length, equals(1));
    });
  });

  group('Mindful App Pause (BTC-02) & Ephemeral Writing (SU-04 / SU-05)', () {
    test('MindfulAppPauseConfig handles cross-midnight window, cooldown & snooze', () async {
      final storage = await _initFreshStorage();
      final mockDevice = MockDeviceControlService()
        ..mockForegroundPackage = 'com.android.chrome';
      final btc = BreakTheCycleProvider(
        storage,
        deviceControlService: mockDevice,
      );

      await btc.updateMindfulAppPauseConfig(
        const MindfulAppPauseConfig(
          isEnabled: true,
          monitoredPackages: ['com.android.chrome'],
          monitoredAppNames: {'com.android.chrome': 'Chrome'},
          cooldownGraceMinutes: 15,
          vulnerableHoursOnly: true,
          vulnerableStartHour: 22,
          vulnerableEndHour: 6,
        ),
      );

      // Outside vulnerable window (14:00)
      final daytime = DateTime(2026, 11, 19, 14, 0);
      expect(await btc.checkForegroundAppForMindfulPause(now: daytime), isNull);

      // Inside cross-midnight vulnerable window (23:30)
      final night = DateTime(2026, 11, 19, 23, 30);
      expect(
        await btc.checkForegroundAppForMindfulPause(now: night),
        equals('com.android.chrome'),
      );

      // "I have a clear purpose — Continue" grants 15m cooldown grace with zero penalty
      btc.grantMindfulPauseClearPurposeContinue('com.android.chrome', now: night);
      expect(
        await btc.checkForegroundAppForMindfulPause(
          now: night.add(const Duration(minutes: 5)),
        ),
        isNull,
      );
      expect(
        await btc.checkForegroundAppForMindfulPause(
          now: night.add(const Duration(minutes: 16)),
        ),
        equals('com.android.chrome'),
      );

      // Snooze pauses intention checks cleanly for 1h
      await btc.snoozeMindfulAppPause(
        const Duration(hours: 1),
        now: night.add(const Duration(minutes: 16)),
      );
      expect(
        await btc.checkForegroundAppForMindfulPause(
          now: night.add(const Duration(minutes: 30)),
        ),
        isNull,
      );

      // Step back increments strategiesTriedCount
      await btc.recordMindfulPauseStepBack('com.android.chrome');
      expect(btc.qualitativeProgress.strategiesTriedCount, equals(1));

      // Verify native Mindful App Pause config sync & native event consumption
      expect(
        mockDevice.lastSyncedMindfulPauseConfig['isEnabled'],
        isTrue,
      );
      expect(
        mockDevice.lastSyncedMindfulPauseConfig['monitoredPackages'],
        contains('com.android.chrome'),
      );

      // Toggle Strict Block mode and verify native payload updates
      await btc.updateMindfulAppPauseConfig(
        btc.mindfulAppPauseConfig.copyWith(strictBlockMode: true),
      );
      expect(
        mockDevice.lastSyncedMindfulPauseConfig['strictBlockMode'],
        isTrue,
      );

      // Simulate native NestinShieldActivity recording a Step Back and 20m cooldown grace
      final futureGraceMs =
          DateTime.now().add(const Duration(minutes: 20)).millisecondsSinceEpoch;
      mockDevice.mockPendingMindfulPauseNativeEvents = {
        'stepBackCount': 2,
        'snoozedUntilMs': 0,
        'gracePackagesMs': {'com.android.chrome': futureGraceMs},
      };
      await btc.consumeNativeMindfulPauseEvents();
      expect(btc.qualitativeProgress.strategiesTriedCount, equals(3));
      expect(btc.cooldownUntilForPackage('com.android.chrome'), isNotNull);
    });

    test('Let It Out & Unsent Letters support Save to Echo (Locked) vs Let It Go (Zero Trace)', () async {
      final storage = await _initFreshStorage();
      final btc = BreakTheCycleProvider(storage);
      final journal = JournalProvider(storage);
      final baselineCount = journal.journalEntries.length;

      // Ephemeral Let It Go writes zero journal entries
      btc.letItGoWithoutSaving();
      expect(journal.journalEntries.length, equals(baselineCount));

      // Save privately to Echo creates a private locked JournalEntry
      final saved = await btc.saveEphemeralWritingToEcho(
        journalProvider: journal,
        mode: EphemeralWritingMode.unsentLetter,
        title: 'Letter I did not send',
        content: 'Setting boundaries softly.',
      );
      expect(saved.isPrivate, isTrue);
      expect(saved.tags, containsAll(['Seren', 'UnsentLetter']));
      expect(journal.journalEntries.length, equals(baselineCount + 1));
      expect(btc.qualitativeProgress.reflectionsCompletedCount, equals(1));
    });

    test('All mw_* and btc_* translation keys exist in both EN and ID', () {
      final enKeys = kNestinTranslations['en']!;
      final idKeys = kNestinTranslations['id']!;
      final mwBtcKeys = enKeys.keys
          .where((k) =>
              k.startsWith('mw_') ||
              k.startsWith('btc_') ||
              k.startsWith('ch_') ||
              k == 'qc_mental_aid' ||
              k == 'seren_summary_open_mental_wellness' ||
              k.startsWith('explore_mw_'))
          .toList();
      expect(mwBtcKeys.length, greaterThan(100));
      for (final key in mwBtcKeys) {
        expect(idKeys.containsKey(key), isTrue, reason: 'Missing ID key: $key');
        expect(idKeys[key]!.trim().isNotEmpty, isTrue);
      }
    });
  });

  group('MentalWellnessScreen, ComfortAndHabitsScreen & DiaryLockHelper Tests', () {
    testWidgets('Starry Beat 1 -> Beat 2 -> 5-4-3-2-1 Grounding flow completes cleanly',
        (tester) async {
      await AppLocalizations.ensureDateFormatting();
      final storage = await _initFreshStorage();
      final settings = SettingsProvider(storage);
      final btc = BreakTheCycleProvider(storage);
      final journal = JournalProvider(storage);

      await tester.pumpWidget(
        _wrapWithApp(
          storage: storage,
          btc: btc,
          settings: settings,
          journal: journal,
          child: const MentalWellnessScreen(),
        ),
      );
      await _pumpStarry(tester);

      // Tab-free starry-sky Beat 1
      expect(find.byKey(const Key('mw_starry_beat_1')), findsOneWidget);
      expect(find.byKey(const Key('mw_layer_chip_1')), findsNothing);

      // Select "Overwhelmed or anxious" -> Beat 2
      await tester.tap(find.byKey(const Key('mw_felt_state_overwhelmed')));
      await _pumpStarry(tester);
      expect(find.byKey(const Key('mw_starry_beat_2')), findsOneWidget);

      // Tap "5-4-3-2-1 Grounding" directly from Beat 2
      await tester.tap(find.byKey(const Key('mw_action_grounding')));
      await _pumpStarry(tester);

      expect(find.text('5-4-3-2-1 Sensory Grounding'), findsOneWidget);

      // Step through 5 -> 4 -> 3 -> 2 -> 1
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(const Key('mw_grounding_next_btn')));
        await _pumpStarry(tester);
      }
      await tester.tap(find.byKey(const Key('mw_grounding_complete_btn')));
      await _pumpStarry(tester);

      expect(btc.qualitativeProgress.groundingSessionsCompletedCount, equals(1));
    });

    testWidgets('Ephemeral Let It Out saves to Echo or clears cleanly on Let It Go',
        (tester) async {
      await AppLocalizations.ensureDateFormatting();
      final storage = await _initFreshStorage();
      final settings = SettingsProvider(storage);
      final btc = BreakTheCycleProvider(storage);
      final journal = JournalProvider(storage);
      final initialCount = journal.journalEntries.length;

      await tester.pumpWidget(
        _wrapWithApp(
          storage: storage,
          btc: btc,
          settings: settings,
          journal: journal,
          child: const ComfortAndHabitsScreen(initialTabIndex: 0),
        ),
      );
      await tester.pumpAndSettle();

      // Open Free-Write (Let It Out)
      final letItOutBtn = find.byKey(const Key('mw_open_let_it_out_btn'));
      await tester.ensureVisible(letItOutBtn);
      await tester.pumpAndSettle();
      await tester.tap(letItOutBtn);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('mw_ephemeral_text_field')),
        'Letting these racing thoughts go cleanly.',
      );
      await tester.tap(find.byKey(const Key('mw_ephemeral_let_it_go_btn')));
      await tester.pumpAndSettle();

      expect(journal.journalEntries.length, equals(initialCount));

      // Re-open and save privately to Echo
      await tester.ensureVisible(letItOutBtn);
      await tester.pumpAndSettle();
      await tester.tap(letItOutBtn);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('mw_ephemeral_text_field')),
        'Keep this reflection privately in Echo.',
      );
      await tester.tap(find.byKey(const Key('mw_ephemeral_save_to_echo_btn')));
      await tester.pumpAndSettle();

      expect(journal.journalEntries.length, equals(initialCount + 1));
      expect(journal.journalEntries.first.isPrivate, isTrue);
    });

    testWidgets('DiaryLockHelper gates private BTC records while acute tools stay open',
        (tester) async {
      await AppLocalizations.ensureDateFormatting();
      final storage = await _initFreshStorage();
      final settings = SettingsProvider(storage);
      await settings.updatePreferences(
        settings.preferences.copyWith(
          isDiaryLockEnabled: true,
          securityPin: '1234',
        ),
      );
      final btc = BreakTheCycleProvider(storage);
      final journal = JournalProvider(storage);

      // 1. MentalWellnessScreen acute doors + Urge Surfing stay open; Read "My Why" gates
      await tester.pumpWidget(
        _wrapWithApp(
          storage: storage,
          btc: btc,
          settings: settings,
          journal: journal,
          child: const MentalWellnessScreen(),
        ),
      );
      await _pumpStarry(tester);

      expect(
        find.byKey(const Key('mw_felt_state_overwhelmed')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('mw_l4_open_crisis_bridge_btn')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('mw_felt_state_urge')));
      await _pumpStarry(tester);
      expect(
        find.byKey(const Key('mw_immediate_urge_support_btn')),
        findsOneWidget,
      );
      final myWhyBtn = find.byKey(const Key('mw_action_my_why'));
      await tester.ensureVisible(myWhyBtn);
      await _pumpStarry(tester);
      await tester.tap(myWhyBtn);
      await _pumpStarry(tester);
      expect(find.byType(SecurityPinGateSheet), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      // 2. ComfortAndHabitsScreen private BTC rows gate while Mindful App Pause stays open
      await tester.pumpWidget(
        _wrapWithApp(
          storage: storage,
          btc: btc,
          settings: settings,
          journal: journal,
          child: const ComfortAndHabitsScreen(initialTabIndex: 1),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('mw_btc_mindful_pause_switch')),
        findsOneWidget,
      );
      final commitmentsRow = find.byKey(const Key('ch_row_btc_commitments'));
      await tester.ensureVisible(commitmentsRow);
      await tester.pumpAndSettle();
      await tester.tap(commitmentsRow);
      await tester.pumpAndSettle();
      expect(find.byType(SecurityPinGateSheet), findsOneWidget);
    });

    testWidgets('MentalWellnessScreen honors reduced-motion static stars cleanly',
        (tester) async {
      await AppLocalizations.ensureDateFormatting();
      final storage = await _initFreshStorage();
      final settings = SettingsProvider(storage);
      final btc = BreakTheCycleProvider(storage);
      final journal = JournalProvider(storage);
      final seren = SerenRelaxationProvider(
        storage,
        ambientSoundService: _NoopAmbientSoundService(),
        ttsService: SerenTtsService(),
      );
      await seren.setLowMotionVisuals(true);
      addTearDown(seren.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          storage: storage,
          btc: btc,
          settings: settings,
          journal: journal,
          seren: seren,
          disableAnimations: true,
          child: const MentalWellnessScreen(),
        ),
      );
      // Must settle cleanly with zero active infinite star tickers
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mw_starry_sky_canvas')), findsOneWidget);
    });

    testWidgets('MindfulAppPauseDialog displays My Why and Continue/Step Back/Snooze',
        (tester) async {
      await AppLocalizations.ensureDateFormatting();
      final storage = await _initFreshStorage();
      final settings = SettingsProvider(storage);
      final btc = BreakTheCycleProvider(storage);
      final journal = JournalProvider(storage);
      final now = DateTime.now();

      await btc.saveCommitment(
        PersonalCommitmentGoal(
          id: 'c1',
          behaviorTitle: 'Browser surfing',
          intention: ChangeIntentionType.manage,
          myWhy: 'Protect evening rest',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await btc.updateMindfulAppPauseConfig(
        const MindfulAppPauseConfig(
          isEnabled: true,
          monitoredPackages: ['com.android.chrome'],
          monitoredAppNames: {'com.android.chrome': 'Chrome'},
          pauseDurationSeconds: 3,
        ),
      );

      await tester.pumpWidget(
        _wrapWithApp(
          storage: storage,
          btc: btc,
          settings: settings,
          journal: journal,
          child: const Scaffold(
            body: MindfulAppPauseDialog(
              packageName: 'com.android.chrome',
              appDisplayName: 'Chrome',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Protect evening rest'), findsOneWidget);

      // Wait out 3-second intention countdown (1s per tick)
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      final continueBtn = tester.widget<OutlinedButton>(
        find.byKey(const Key('btc_mindful_pause_continue_btn')),
      );
      expect(continueBtn.onPressed, isNotNull);

      // When strictBlockMode is enabled, Continue & Snooze bypass buttons are hidden
      await btc.updateMindfulAppPauseConfig(
        btc.mindfulAppPauseConfig.copyWith(strictBlockMode: true),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('btc_mindful_pause_continue_btn')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('btc_mindful_pause_close_btn')),
        findsOneWidget,
      );
    });

    testWidgets('Bahasa Indonesia & Light Theme render cleanly + entry points exist',
        (tester) async {
      await AppLocalizations.ensureDateFormatting();
      final storage = await _initFreshStorage();
      final settings = SettingsProvider(storage);
      await settings.setLanguage(AppLanguage.id);
      await settings.setThemeMode(ThemeMode.light);
      final btc = BreakTheCycleProvider(storage);
      final journal = JournalProvider(storage);

      // 1. MentalWellnessScreen in Bahasa Indonesia + Light theme (stays restful night-sky)
      await tester.pumpWidget(
        _wrapWithApp(
          storage: storage,
          btc: btc,
          settings: settings,
          journal: journal,
          themeMode: ThemeMode.light,
          child: const MentalWellnessScreen(),
        ),
      );
      await _pumpStarry(tester);
      final starryScaffold = tester.widget<Scaffold>(
        find.byKey(const Key('mw_starry_scaffold')),
      );
      expect(starryScaffold.backgroundColor, AppColors.serenNightBottom);
      expect(find.text('Ada apa? Aku di sini menemanimu.'), findsOneWidget);
      expect(find.text('Kewalahan atau cemas'), findsOneWidget);

      // 2. ComfortAndHabitsScreen in Bahasa Indonesia + Light theme
      await tester.pumpWidget(
        _wrapWithApp(
          storage: storage,
          btc: btc,
          settings: settings,
          journal: journal,
          themeMode: ThemeMode.light,
          child: const ComfortAndHabitsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ketenangan & Kebiasaan'), findsOneWidget);

      // 2. QuickCaptureSheet entry chip
      await tester.pumpWidget(
        _wrapWithApp(
          storage: storage,
          btc: btc,
          settings: settings,
          journal: journal,
          child: const Scaffold(body: QuickCaptureSheet()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('qc_mental_aid_chip')), findsOneWidget);

      // 3. SerenWellnessSummaryCard entry button
      await tester.pumpWidget(
        _wrapWithApp(
          storage: storage,
          btc: btc,
          settings: settings,
          journal: journal,
          child: const Scaffold(
            body: SingleChildScrollView(child: SerenWellnessSummaryCard()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('seren_summary_open_mental_wellness_btn')),
        findsOneWidget,
      );
    });
  });
}
