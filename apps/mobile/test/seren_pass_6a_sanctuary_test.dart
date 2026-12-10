import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nestin/core/l10n/app_language.dart';
import 'package:nestin/core/l10n/app_localizations.dart';
import 'package:nestin/core/theme/app_colors.dart';
import 'package:nestin/core/theme/app_theme.dart';
import 'package:nestin/data/models/mental_wellness_models.dart';
import 'package:nestin/data/services/ambient_sound_service.dart';
import 'package:nestin/data/services/audio_service.dart';
import 'package:nestin/data/services/notification_service.dart';
import 'package:nestin/data/services/seren_tts_service.dart';
import 'package:nestin/data/services/storage_service.dart';
import 'package:nestin/data/services/widget_sync_service.dart';
import 'package:nestin/providers/alarm_provider.dart';
import 'package:nestin/providers/break_the_cycle_provider.dart';
import 'package:nestin/providers/caffeine_provider.dart';
import 'package:nestin/providers/health_wellness_provider.dart';
import 'package:nestin/providers/hydration_provider.dart';
import 'package:nestin/providers/journal_provider.dart';
import 'package:nestin/providers/medication_provider.dart';
import 'package:nestin/providers/seren_relaxation_provider.dart';
import 'package:nestin/providers/settings_provider.dart';
import 'package:nestin/providers/sleep_wellness_provider.dart';
import 'package:nestin/providers/timer_provider.dart';
import 'package:nestin/providers/wearable_provider.dart';
import 'package:nestin/ui/screens/nest/seren_house_screen.dart';
import 'package:nestin/ui/screens/seren/comfort_and_habits_screen.dart';
import 'package:nestin/ui/screens/seren/mental_wellness_screen.dart';
import 'package:nestin/ui/screens/seren/seren_breathing_screen.dart';
import 'package:nestin/ui/screens/seren/seren_relaxation_screen.dart';
import 'package:nestin/ui/screens/splash/splash_screen.dart';
import 'package:nestin/ui/screens/timers/timers_screen.dart';
import 'package:nestin/ui/widgets/nestin_root_overlay.dart';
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

  @override
  Future<void> previewTone(
    String soundId,
    double volume, {
    String? customFilePath,
  }) async {}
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

class _Pass6ATestEnv {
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
  final BreakTheCycleProvider btc;
  final SerenRelaxationProvider relax;
  final TimerProvider timer;

  _Pass6ATestEnv._({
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
    required this.btc,
    required this.relax,
    required this.timer,
  });

  static Future<_Pass6ATestEnv> create({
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
    return _Pass6ATestEnv._(
      storage: storage,
      settings: settings,
      health: HealthWellnessProvider(storage, notifications),
      hydration: HydrationProvider(storage, notifications),
      sleep: SleepWellnessProvider(
        storage,
        notifications,
        audio,
      ),
      medication: MedicationProvider(storage, notifications),
      caffeine: CaffeineProvider(storage, notifications),
      alarm: AlarmProvider(storage, silentAudio, notifications),
      wearable: WearableProvider(storage),
      journal: JournalProvider(storage),
      btc: BreakTheCycleProvider(storage),
      relax: SerenRelaxationProvider(
        storage,
        ambientSoundService: audio,
        ttsService: SerenTtsService(),
      ),
      timer: TimerProvider(storage, notifications, silentAudio, audio),
    );
  }

  Widget wrap(
    Widget child, {
    ThemeMode themeMode = ThemeMode.light,
    bool disableAnimations = false,
    bool withRootOverlay = false,
    bool suppressTimerChip = false,
    GlobalKey<NavigatorState>? navigatorKey,
    EdgeInsets systemGestureInsets = EdgeInsets.zero,
    EdgeInsets padding = EdgeInsets.zero,
  }) {
    return MultiProvider(
      providers: [
        Provider<StorageService>.value(value: storage),
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ChangeNotifierProvider<HealthWellnessProvider>.value(value: health),
        ChangeNotifierProvider<HydrationProvider>.value(value: hydration),
        ChangeNotifierProvider<SleepWellnessProvider>.value(value: sleep),
        ChangeNotifierProvider<MedicationProvider>.value(value: medication),
        ChangeNotifierProvider<CaffeineProvider>.value(value: caffeine),
        ChangeNotifierProvider<AlarmProvider>.value(value: alarm),
        ChangeNotifierProvider<WearableProvider>.value(value: wearable),
        ChangeNotifierProvider<JournalProvider>.value(value: journal),
        ChangeNotifierProvider<BreakTheCycleProvider>.value(value: btc),
        ChangeNotifierProvider<SerenRelaxationProvider>.value(value: relax),
        ChangeNotifierProvider<TimerProvider>.value(value: timer),
      ],
      child: Consumer<SettingsProvider>(
        builder: (_, s, _) => MediaQuery(
          data: MediaQueryData(
            size: const Size(360, 780),
            padding: padding,
            systemGestureInsets: systemGestureInsets,
            disableAnimations: disableAnimations,
          ),
          child: MaterialApp(
            navigatorKey: navigatorKey,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            locale: s.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: withRootOverlay
                ? (context, navChild) => MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        size: const Size(360, 780),
                        padding: padding,
                        systemGestureInsets: systemGestureInsets,
                        disableAnimations: disableAnimations,
                      ),
                      child: NestinRootOverlay(
                        rootNavigatorKey: navigatorKey,
                        suppressTimerChip: suppressTimerChip,
                        child: navChild ?? const SizedBox.shrink(),
                      ),
                    )
                : null,
            home: child,
          ),
        ),
      ),
    );
  }

  void dispose() {
    timer.dispose();
    relax.dispose();
    alarm.dispose();
    sleep.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    WidgetSyncService.instance.methodInvoker = (method, args) async {
      if (method == 'consumeInitialRingingLaunch') return null;
      return true;
    };
  });

  tearDown(() {
    WidgetSyncService.instance.methodInvoker = null;
  });

  group('Pass 6A — Unified SerenBreathingScreen Studio', () {
    testWidgets(
      'Ticks breathing phases, logs >=1 mindful minute on End, and respects reduced-motion',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final env = await _Pass6ATestEnv.create();

        await tester.pumpWidget(
          env.wrap(
            const SerenBreathingScreen(
              initialSessionId: 'breath_coherent',
              initialDurationMinutes: 2,
              autoStart: true,
            ),
            disableAnimations: true,
          ),
        );
        await tester.pump();

        expect(find.byKey(const Key('seren_breathing_screen')), findsOneWidget);
        expect(
          find.byKey(const Key('seren_breathing_static_arc')),
          findsOneWidget,
        );
        expect(find.text('Inhale Gently'), findsOneWidget);
        expect(find.text('02:00'), findsOneWidget);

        // Advance 62 seconds (>= 1 mindful minute + phase transitions)
        await tester.pump(const Duration(seconds: 62));
        expect(find.text('00:58'), findsOneWidget);

        await tester.tap(find.byKey(const Key('seren_breathing_end_btn')));
        await tester.pumpAndSettle();

        expect(env.health.todayActivity.mindfulMinutes, greaterThanOrEqualTo(1));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );

    testWidgets('Switches presets and renders cleanly in Dark Mode + ID at 360dp',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final env = await _Pass6ATestEnv.create(language: AppLanguage.id);

      await tester.pumpWidget(
        env.wrap(
          const SerenBreathingScreen(initialDurationMinutes: 3),
          themeMode: ThemeMode.dark,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('seren_breathing_preset_pill')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('seren_breathing_preset_breath_box')));
      await tester.pumpAndSettle();

      expect(find.text('Pernapasan Kotak Tenang'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      env.dispose();
    });
  });

  group('Pass 6A — SerenHouseScreen & Dark Relax Player Control', () {
    testWidgets(
      'Shows perched Seren, starry Mental Support, dark Relax & Unwind card, and toggles mixer playback live',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final env = await _Pass6ATestEnv.create();

        for (final mode in [ThemeMode.light, ThemeMode.dark]) {
          await tester.pumpWidget(
            env.wrap(const SerenHouseScreen(), themeMode: mode),
          );
          await tester.pumpAndSettle();

          expect(find.byKey(const Key('seren_perched_mascot')), findsOneWidget);
          expect(find.byKey(const Key('seren_house_mental_hero')), findsOneWidget);
          expect(
            find.byKey(const Key('seren_hero_quick_breath_btn')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('seren_hero_comfort_habits_footer')),
            findsOneWidget,
          );
          expect(find.byKey(const Key('seren_relax_audio_card')), findsOneWidget);
          expect(find.byKey(const Key('seren_relax_play_toggle')), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        // Toggle Relax & Unwind playback via warm-ivory circular button
        expect(env.relax.isMixerPlaying, isFalse);
        await tester.tap(find.byKey(const Key('seren_relax_play_toggle')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(env.relax.isMixerPlaying, isTrue);

        await tester.tap(find.byKey(const Key('seren_relax_play_toggle')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(env.relax.isMixerPlaying, isFalse);

        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );
  });

  group('Pass 6A — SerenRelaxationScreen 4-Room & Floating Mini-Player', () {
    testWidgets(
      'Progressive Spatial & EQ toggle, floating mini-player, and 4 rooms render with zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final env = await _Pass6ATestEnv.create();

        await tester.pumpWidget(
          env.wrap(const SerenRelaxationScreen(), themeMode: ThemeMode.dark),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('seren_floating_mini_player')), findsNothing);
        expect(find.byKey(const Key('seren_spatial_eq_toggle_rain')), findsNothing);
        await tester.tap(find.byKey(const Key('seren_mixer_expand_toggle')));
        await tester.pump();

        expect(find.byKey(const Key('seren_track_warmth_rain')), findsNothing);
        await tester.tap(find.byKey(const Key('seren_spatial_eq_toggle_rain')));
        await tester.pump();
        expect(find.byKey(const Key('seren_track_warmth_rain')), findsOneWidget);

        await tester.tap(find.byKey(const Key('seren_hero_play_toggle')));
        await tester.pump();
        expect(
          find.byKey(const Key('seren_floating_mini_player')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('seren_mini_player_stop')));
        await tester.pump();
        expect(env.relax.isMixerPlaying, isFalse);
        expect(find.byKey(const Key('seren_floating_mini_player')), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );
  });

  group('Pass 6A — Starry MentalWellnessScreen, ComfortAndHabitsScreen & MindfulAppPauseDialog', () {
    testWidgets(
      'Starry MentalWellnessScreen is tab-free with 2-beat flow, ComfortAndHabitsScreen has 2 tabs + collapsed library, and MindfulAppPauseDialog shows breath ring',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final env = await _Pass6ATestEnv.create();

        await env.btc.saveCommitment(
          PersonalCommitmentGoal(
            id: 'c1',
            behaviorTitle: 'Doomscrolling',
            intention: ChangeIntentionType.reduce,
            myWhy: 'Keep my evening peaceful',
            createdAt: DateTime(2026, 12, 1),
            updatedAt: DateTime(2026, 12, 1),
          ),
        );

        // 1. Starry Night-Sky MentalWellnessScreen (even when ThemeMode.light)
        await tester.pumpWidget(
          env.wrap(const MentalWellnessScreen(), themeMode: ThemeMode.light),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        final scaffold = tester.widget<Scaffold>(
          find.byKey(const Key('mw_starry_scaffold')),
        );
        expect(scaffold.backgroundColor, AppColors.serenNightBottom);
        expect(find.byKey(const Key('mw_starry_sky_canvas')), findsOneWidget);
        expect(find.byKey(const Key('mw_starry_beat_1')), findsOneWidget);
        expect(find.byKey(const Key('mw_layer_chip_1')), findsNothing);
        expect(find.byKey(const Key('mw_layer_chip_2')), findsNothing);
        expect(find.byKey(const Key('mw_layer_chip_3')), findsNothing);
        expect(find.byKey(const Key('mw_more_states_toggle')), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(
          find.byKey(const Key('mw_more_states_toggle')),
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('mw_more_states_toggle')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          find.byKey(const Key('mw_felt_state_justNeedAMoment')),
          findsOneWidget,
        );

        // Tap "Feeling an urge" -> Beat 2 with Urge Surfing door
        await tester.ensureVisible(find.byKey(const Key('mw_felt_state_urge')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('mw_felt_state_urge')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(const Key('mw_starry_beat_2')), findsOneWidget);
        expect(
          find.byKey(const Key('mw_immediate_urge_support_btn')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // 2. Dedicated ComfortAndHabitsScreen (2-tab open canvas)
        await tester.pumpWidget(
          env.wrap(const ComfortAndHabitsScreen(), themeMode: ThemeMode.light),
        );
        await tester.pumpAndSettle();

        final chScaffold = tester.widget<Scaffold>(
          find.byKey(const Key('comfort_and_habits_screen')),
        );
        expect(chScaffold.backgroundColor, AppColors.lightCanvas);
        expect(find.text('Comfort & Habits'), findsOneWidget);
        expect(find.byKey(const Key('ch_tab_comfort_people')), findsOneWidget);
        expect(find.byKey(const Key('ch_tab_habits_guides')), findsOneWidget);
        expect(
          find.byKey(const Key('mw_comfort_kit_add_item_btn')),
          findsOneWidget,
        );
        final verticalScrollable = find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('ch_row_message_templates')),
          250,
          scrollable: verticalScrollable,
        );
        expect(
          find.byKey(const Key('ch_row_message_templates')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // Switch to Tab 2 (Habits & Guides) — 7 guides collapsed to 1 row & preview pause dialog
        await tester.tap(find.byKey(const Key('ch_tab_habits_guides')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('mw_l3_quick_guide_guide_stress')),
          findsNothing,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('mw_l3_open_edu_library_btn')),
          250,
          scrollable: verticalScrollable,
        );
        expect(
          find.byKey(const Key('mw_l3_open_edu_library_btn')),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(
          find.byKey(const Key('mw_btc_preview_mindful_pause_btn')),
          -250,
          scrollable: verticalScrollable,
        );
        await tester.ensureVisible(
          find.byKey(const Key('mw_btc_preview_mindful_pause_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('mw_btc_preview_mindful_pause_btn')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(
          find.byKey(const Key('btc_mindful_pause_breath_ring')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(MindfulAppPauseDialog),
            matching: find.text('Keep my evening peaceful'),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );
  });

  group('Pass 6A — Draggable Inset Timer Chip & Exclusions', () {
    testWidgets(
      'Active-only chip renders compact dot+MM:SS, hides when paused/stopped/excluded, snaps with safe margin, and hides without stopping countdown',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final env = await _Pass6ATestEnv.create(language: AppLanguage.en);
        final navKey = GlobalKey<NavigatorState>();

        await tester.pumpWidget(
          env.wrap(
            const SerenHouseScreen(),
            themeMode: ThemeMode.light,
            withRootOverlay: true,
            navigatorKey: navKey,
            disableAnimations: true,
            systemGestureInsets: const EdgeInsets.only(left: 20, right: 20),
          ),
        );
        await tester.pumpAndSettle();

        // Idle: chip must not render
        expect(
          find.byKey(const Key('nestin_floating_mini_timer_pill')),
          findsNothing,
        );

        // Start Pomodoro with custom task label -> chip shows ONLY MM:SS (no label, no play/pause btn)
        env.timer.setPomodoroTaskLabel('French Press Coffee');
        await env.timer.startPomodoro();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final chipFinder =
            find.byKey(const Key('nestin_floating_mini_timer_pill'));
        expect(chipFinder, findsOneWidget);
        expect(find.text('French Press Coffee'), findsNothing);
        expect(
          find.byKey(const Key('nestin_mini_timer_play_pause_btn')),
          findsNothing,
        );
        final chipRect = tester.getRect(chipFinder);
        expect(chipRect.height, closeTo(34.0, 1.0));
        expect(chipRect.width, lessThanOrEqualTo(96.0));
        // Default resting spot: upper-right with safe margin max(12, 20+4) = 24dp
        expect(360.0 - chipRect.right, closeTo(24.0, 1.5));

        // Pause -> auto-hide immediately
        await env.timer.pausePomodoro();
        await tester.pump();
        expect(chipFinder, findsNothing);

        // Resume -> appears again; push excluded routes -> auto-hide
        await env.timer.resumePomodoro();
        await tester.pump();
        expect(chipFinder, findsOneWidget);

        Future<void> pumpRouteFrames() async {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await tester.pump();
          await tester.pump();
        }

        // Excluded route: MentalWellnessScreen
        navKey.currentState!.push(
          MaterialPageRoute<void>(builder: (_) => const MentalWellnessScreen()),
        );
        await pumpRouteFrames();
        expect(chipFinder, findsNothing);
        navKey.currentState!.pop();
        await pumpRouteFrames();
        expect(chipFinder, findsOneWidget);

        // Excluded route: SerenBreathingScreen
        navKey.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const SerenBreathingScreen(initialDurationMinutes: 2),
          ),
        );
        await pumpRouteFrames();
        expect(chipFinder, findsNothing);
        navKey.currentState!.pop();
        await pumpRouteFrames();
        expect(chipFinder, findsOneWidget);

        // Excluded route: TimersScreen(PomodoroView)
        navKey.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const TimersScreen(initialSegment: 0),
          ),
        );
        await pumpRouteFrames();
        expect(chipFinder, findsNothing);
        navKey.currentState!.pop();
        await pumpRouteFrames();
        expect(chipFinder, findsOneWidget);

        // Drag toward left edge -> snaps to left safe margin >= 24dp
        await tester.drag(chipFinder, const Offset(-260, 40));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final snappedLeftRect = tester.getRect(chipFinder);
        expect(snappedLeftRect.left, closeTo(24.0, 1.5));

        // Drag onto bottom-center Hide drop target -> hides chip without stopping timer
        final gesture = await tester.startGesture(tester.getCenter(chipFinder));
        await gesture.moveBy(const Offset(0, 24));
        await tester.pump();
        final hideTargetFinder =
            find.byKey(const Key('nestin_timer_chip_hide_target'));
        expect(hideTargetFinder, findsOneWidget);
        final deltaToHide =
            tester.getCenter(hideTargetFinder) - tester.getCenter(chipFinder);
        await gesture.moveBy(deltaToHide);
        await tester.pump();
        await gesture.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(chipFinder, findsNothing);
        expect(env.timer.isPomodoroRunning, isTrue);
        expect(env.timer.isPomodoroPaused, isFalse);

        // Reset & start again -> dismissal resets automatically on new start
        await env.timer.resetPomodoro();
        await env.timer.startPomodoro();
        await tester.pump();
        expect(chipFinder, findsOneWidget);

        await env.timer.resetPomodoro();
        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );

    testWidgets(
      'Floating timer chip stays hidden when suppressTimerChip or SplashScreen is active',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final env = await _Pass6ATestEnv.create();
        await env.timer.startPomodoro();

        await tester.pumpWidget(
          env.wrap(
            SplashScreen(
              minDuration: Duration.zero,
              onFinish: () {},
            ),
            withRootOverlay: true,
            suppressTimerChip: true,
            disableAnimations: true,
          ),
        );
        await tester.pump();
        expect(
          find.byKey(const Key('nestin_floating_mini_timer_pill')),
          findsNothing,
        );

        await env.timer.resetPomodoro();
        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );
  });

  group('Pass 6A — SerenHouseScreen Hero Row, Starry Mental Support & ComfortAndHabits 360dp ID Parity', () {
    testWidgets(
      'SerenHouseScreen places Mental Support & 1-Tap 60s Breath side-by-side + Comfort footer at 360dp in EN and ID',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        for (final lang in [AppLanguage.en, AppLanguage.id]) {
          final env = await _Pass6ATestEnv.create(language: lang);
          await tester.pumpWidget(
            env.wrap(const SerenHouseScreen(), themeMode: ThemeMode.dark),
          );
          await tester.pumpAndSettle();

          final supportRect = tester.getRect(
            find.byKey(const Key('seren_hero_open_support_btn')),
          );
          final breathRect = tester.getRect(
            find.byKey(const Key('seren_hero_quick_breath_btn')),
          );
          final footerRect = tester.getRect(
            find.byKey(const Key('seren_hero_comfort_habits_footer')),
          );
          expect((supportRect.top - breathRect.top).abs(), lessThan(2.0));
          expect(supportRect.right, lessThan(breathRect.left));
          expect(breathRect.right, lessThanOrEqualTo(360.0));
          expect(footerRect.height, greaterThanOrEqualTo(48.0));
          expect(footerRect.top, greaterThan(supportRect.bottom));
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(const SizedBox.shrink());
          env.dispose();
        }
      },
    );

    testWidgets(
      'Starry MentalWellnessScreen and ComfortAndHabitsScreen render cleanly without overflow at 360dp in ID Dark Mode',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final env = await _Pass6ATestEnv.create(language: AppLanguage.id);
        await tester.pumpWidget(
          env.wrap(const MentalWellnessScreen(), themeMode: ThemeMode.dark),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Keluar Cepat'), findsOneWidget);
        expect(find.text('Ada apa? Aku di sini menemanimu.'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          env.wrap(const ComfortAndHabitsScreen(), themeMode: ThemeMode.dark),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ketenangan & Kebiasaan'), findsOneWidget);
        expect(find.text('Nyaman & Orang'), findsOneWidget);
        expect(find.text('Kebiasaan & Panduan'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        env.dispose();
      },
    );
  });
}
