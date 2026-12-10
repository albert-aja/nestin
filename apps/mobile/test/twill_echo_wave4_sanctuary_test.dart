import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nestin/core/l10n/app_language.dart';
import 'package:nestin/core/l10n/app_localizations.dart';
import 'package:nestin/core/l10n/app_translations.dart';
import 'package:nestin/core/theme/app_colors.dart';
import 'package:nestin/core/theme/app_theme.dart';
import 'package:nestin/data/models/alarm_category.dart';
import 'package:nestin/data/models/gratitude_pebble.dart';
import 'package:nestin/data/models/interactive_experience_models.dart';
import 'package:nestin/data/models/journal_entry.dart';
import 'package:nestin/data/models/location_reminder.dart';
import 'package:nestin/data/models/memory_item.dart';
import 'package:nestin/data/models/note_item.dart';
import 'package:nestin/data/models/task_item.dart';
import 'package:nestin/data/models/wishlist_item.dart';
import 'package:nestin/data/services/geofencing_service.dart';
import 'package:nestin/data/services/notification_service.dart';
import 'package:nestin/data/services/storage_service.dart';
import 'package:nestin/data/services/weather_service.dart';
import 'package:nestin/providers/before_you_go_provider.dart';
import 'package:nestin/providers/calendar_provider.dart';
import 'package:nestin/providers/collection_provider.dart';
import 'package:nestin/providers/geofence_provider.dart';
import 'package:nestin/providers/interactive_experience_provider.dart';
import 'package:nestin/providers/journal_provider.dart';
import 'package:nestin/providers/money_provider.dart';
import 'package:nestin/providers/note_provider.dart';
import 'package:nestin/providers/reading_provider.dart';
import 'package:nestin/providers/settings_provider.dart';
import 'package:nestin/ui/screens/explore/nestin_discover_screen.dart';
import 'package:nestin/ui/screens/explore/strengths_lab_section.dart';
import 'package:nestin/ui/screens/journal/diary_entries_screen.dart';
import 'package:nestin/ui/screens/journal/memories_screen.dart';
import 'package:nestin/ui/screens/journal/timeline_screen.dart';
import 'package:nestin/ui/screens/organize/collections_list_screen.dart';
import 'package:nestin/ui/screens/organize/money/money_hub_screen.dart';
import 'package:nestin/ui/screens/organize/notes_list_screen.dart';
import 'package:nestin/ui/screens/organize/wishlist_screen.dart';
import 'package:nestin/ui/screens/scout/before_you_go_screen.dart';
import 'package:nestin/ui/screens/scout/location_reminders_screen.dart';
import 'package:nestin/ui/widgets/gratitude_jar_sheet.dart';
import 'package:nestin/ui/widgets/money/money_editor_dialogs.dart';
import 'package:nestin/ui/widgets/sanctuary_primitives.dart';

class _Wave4Env {
  final StorageService storage;
  final SettingsProvider settings;
  final MoneyProvider money;
  final NoteProvider notes;
  final CollectionProvider collections;
  final JournalProvider journal;
  final InteractiveExperienceProvider exp;
  final ReadingProvider reading;
  final BeforeYouGoProvider byg;
  final GeofenceProvider geofence;
  final CalendarProvider calendar;

  _Wave4Env({
    required this.storage,
    required this.settings,
    required this.money,
    required this.notes,
    required this.collections,
    required this.journal,
    required this.exp,
    required this.reading,
    required this.byg,
    required this.geofence,
    required this.calendar,
  });

  static Future<_Wave4Env> create({
    AppLanguage language = AppLanguage.en,
  }) async {
    SharedPreferences.setMockInitialValues({});
    await AppLocalizations.ensureDateFormatting();
    final storage = await StorageService.init();
    final settings = SettingsProvider(storage);
    await settings.setLanguage(language);
    final notifications = NotificationService();
    final byg = BeforeYouGoProvider(
      storage,
      notifications,
      weatherService: LocalWeatherService(
        initialScenario: LocalWeatherScenario.clearWarm,
      ),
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

    return _Wave4Env(
      storage: storage,
      settings: settings,
      money: MoneyProvider(storage),
      notes: NoteProvider(storage),
      collections: CollectionProvider(storage),
      journal: JournalProvider(storage),
      exp: InteractiveExperienceProvider(storage),
      reading: ReadingProvider(storage),
      byg: byg,
      geofence: geofence,
      calendar: CalendarProvider(storage),
    );
  }

  Widget wrap(Widget child, {ThemeMode themeMode = ThemeMode.light}) {
    return MultiProvider(
      providers: [
        Provider<StorageService>.value(value: storage),
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ChangeNotifierProvider<MoneyProvider>.value(value: money),
        ChangeNotifierProvider<NoteProvider>.value(value: notes),
        ChangeNotifierProvider<CollectionProvider>.value(value: collections),
        ChangeNotifierProvider<JournalProvider>.value(value: journal),
        ChangeNotifierProvider<InteractiveExperienceProvider>.value(value: exp),
        ChangeNotifierProvider<ReadingProvider>.value(value: reading),
        ChangeNotifierProvider<BeforeYouGoProvider>.value(value: byg),
        ChangeNotifierProvider<GeofenceProvider>.value(value: geofence),
        ChangeNotifierProvider<CalendarProvider>.value(value: calendar),
      ],
      child: Consumer<SettingsProvider>(
        builder: (_, s, _) => MaterialApp(
          locale: s.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: child,
        ),
      ),
    );
  }

  void dispose() {
    byg.dispose();
    geofence.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Wave 4 — Scout Micro-Fixes', () {
    testWidgets(
      'Scout BeforeYouGo Hero, denimSkyClouds painter & LocationReminders concise title render with zero overflow at 360dp',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final env = await _Wave4Env.create(language: AppLanguage.en);
        addTearDown(env.dispose);

        await tester.pumpWidget(env.wrap(const BeforeYouGoScreen()));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('byg_perched_scout')), findsOneWidget);
        expect(find.byKey(const Key('byg_hero_card')), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(env.wrap(const LocationRemindersScreen()));
        await tester.pumpAndSettle();
        expect(find.text('Location Reminders'), findsOneWidget);
        expect(find.text('Scout Location Reminders'), findsNothing);
        expect(tester.takeException(), isNull);

        await env.settings.setLanguage(AppLanguage.id);
        await tester.pumpAndSettle();
        expect(find.text('Pengingat Lokasi'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 320,
                height: 160,
                child: CustomPaint(
                  painter: AtmosphericBackdropPainter(
                    style: AtmosphericBackdropStyle.denimSkyClouds,
                    isDark: false,
                    disableAnimations: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Wave 4 — Twill Inner Screens (360dp Light/Dark EN/ID)', () {
    testWidgets(
      'MoneyHubScreen, NotesListScreen, CollectionsListScreen & WishlistScreen have header + buttons, zero FABs & zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final env = await _Wave4Env.create(language: AppLanguage.en);
        addTearDown(env.dispose);

        await env.notes.addNote(
          NoteItem(
            id: 'note-w4',
            title: 'Spring Budget Plan',
            content: '- [ ] Review offline ledger\n- [x] Sync envelopes',
            category: AlarmCategory.fromType(AlarmCategoryType.personal),
            isPinned: true,
            createdAt: DateTime(2026, 4, 1),
            updatedAt: DateTime(2026, 4, 1),
          ),
        );
        await env.collections.addWishlistItem(
          WishlistItem(
            id: 'wish-w4',
            title: 'Desk Reading Lamp',
            targetPrice: 45,
            category: AlarmCategory.fromType(AlarmCategoryType.personal),
            priority: TaskPriority.medium,
            createdAt: DateTime(2026, 4, 2),
          ),
        );

        // 1. MoneyHubScreen standalone (Light EN — zero duplicate banner, header controls, Reports & Modals)
        await tester.pumpWidget(
          env.wrap(const MoneyHubScreen(standalone: true)),
        );
        await tester.pumpAndSettle();
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(find.text('Twill Money Organizer'), findsNothing);
        expect(find.byKey(const Key('money_header_currency_btn')), findsOneWidget);
        expect(
          find.byKey(const Key('money_header_categories_btn')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('money_header_add_btn')), findsOneWidget);
        expect(find.byKey(const Key('money_overview_hero_card')), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Open Categories & Account & Transaction sheets at 360dp to verify zero green outlines/overflow
        await tester.tap(find.byKey(const Key('money_header_categories_btn')));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byIcon(Icons.close_rounded).first);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('money_header_add_btn')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byIcon(Icons.close_rounded).first);
        await tester.pumpAndSettle();

        await tester.runAsync(() async {});
        await tester.tap(find.text('Reports'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await env.settings.setLanguage(AppLanguage.id);
        await tester.pumpWidget(
          env.wrap(const MoneyHubScreen(standalone: true), themeMode: ThemeMode.dark),
        );
        await tester.pumpAndSettle();
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          env.wrap(
            Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () => showMoneyAccountDialog(ctx),
                    child: const Text('NewWallet'),
                  ),
                ),
              ),
            ),
            themeMode: ThemeMode.dark,
          ),
        );
        await tester.tap(find.text('NewWallet'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 2. NotesListScreen standalone
        await env.settings.setLanguage(AppLanguage.en);
        await tester.pumpWidget(
          env.wrap(const NotesListScreen(standalone: true)),
        );
        await tester.pumpAndSettle();
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(find.byKey(const Key('notes_header_add_btn')), findsOneWidget);
        expect(find.text('Spring Budget Plan'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 3. CollectionsListScreen standalone (Dark ID)
        await env.settings.setLanguage(AppLanguage.id);
        await tester.pumpWidget(
          env.wrap(
            const CollectionsListScreen(standalone: true),
            themeMode: ThemeMode.dark,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(
          find.byKey(const Key('collections_header_add_btn')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // 4. WishlistScreen standalone
        await env.settings.setLanguage(AppLanguage.en);
        await tester.pumpWidget(
          env.wrap(const WishlistScreen(standalone: true)),
        );
        await tester.pumpAndSettle();
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(find.byKey(const Key('wishlist_header_add_btn')), findsOneWidget);
        expect(find.text('Desk Reading Lamp'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Wave 4 — Echo Inner Screens, Gratitude Jar & Quiet Mind Labs', () {
    testWidgets(
      'Diary, Memories, Timeline, GratitudeJar Drop/Archive & Labs render with zero FABs & zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final env = await _Wave4Env.create(language: AppLanguage.en);
        addTearDown(env.dispose);

        await env.journal.addJournalEntry(
          JournalEntry(
            id: 'entry-w4',
            title: 'Evening Walk',
            content: 'Breezy air near the old trees.',
            gratitudeNote: 'Warm tea after rain.',
            date: DateTime(2026, 4, 3),
            mood: JournalMood.good,
            createdAt: DateTime(2026, 4, 3),
            updatedAt: DateTime(2026, 4, 3),
          ),
        );
        await env.journal.addMemory(
          MemoryItem(
            id: 'mem-w4',
            title: 'First Sketchbook Page',
            description: 'Started drawing again calmly.',
            date: DateTime(2026, 4, 2),
            isMilestone: true,
            tags: const ['Milestone'],
            createdAt: DateTime(2026, 4, 2),
          ),
        );

        // 1. DiaryEntriesScreen standalone — zero inline trash icons, swipe-to-delete + Undo, modal check
        await tester.pumpWidget(
          env.wrap(const DiaryEntriesScreen(standalone: true)),
        );
        await tester.pumpAndSettle();
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(find.byKey(const Key('diary_header_add_btn')), findsOneWidget);
        expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
        await tester.scrollUntilVisible(
          find.text('Evening Walk'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Evening Walk'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const ValueKey('diary_swipe_entry-w4')),
        );
        await tester.pumpAndSettle();
        await tester.timedDrag(
          find.byKey(const ValueKey('diary_swipe_entry-w4')),
          const Offset(-300, 0),
          const Duration(milliseconds: 250),
        );
        await tester.pumpAndSettle();
        expect(find.text('Evening Walk'), findsNothing);
        await tester.tap(find.byType(SnackBarAction));
        await tester.pumpAndSettle();
        expect(find.text('Evening Walk'), findsOneWidget);

        await tester.tap(find.byKey(const Key('diary_header_add_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('diary_tpl_chip_free')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byIcon(Icons.close_rounded).first);
        await tester.pumpAndSettle();

        // 2. MemoriesScreen standalone (Dark ID)
        await env.settings.setLanguage(AppLanguage.id);
        await tester.pumpWidget(
          env.wrap(
            const MemoriesScreen(standalone: true),
            themeMode: ThemeMode.dark,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(
          find.byKey(const Key('memories_header_add_btn')),
          findsOneWidget,
        );
        expect(find.text('First Sketchbook Page'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 3. TimelineScreen
        await env.settings.setLanguage(AppLanguage.en);
        await tester.pumpWidget(env.wrap(const TimelineScreen()));
        await tester.pumpAndSettle();
        expect(find.text('Evening Walk'), findsOneWidget);
        expect(find.text('First Sketchbook Page'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 4. GratitudeJarScreen Drop a Pebble + direct Open-Canvas Saved Pebbles list
        await tester.pumpWidget(
          env.wrap(const GratitudeJarScreen()),
        );
        await tester.pumpAndSettle();
        expect(GratitudePebble.palette.contains(AppColors.tealLight), isFalse);
        expect(GratitudePebble.palette.contains(AppColors.sky), isFalse);
        final beforePebbles = env.journal.getGratitudePebbles().length;
        await tester.enterText(
          find.byKey(const Key('echo_jar_drop_input')),
          'Sunlight on my desk.',
        );
        await tester.tap(find.byKey(const Key('echo_jar_drop_btn')));
        await tester.pumpAndSettle();
        expect(
          env.journal.getGratitudePebbles().length,
          equals(beforePebbles + 1),
        );

        expect(
          find.byKey(const Key('echo_jar_saved_section_header')),
          findsOneWidget,
        );
        expect(find.text('Sunlight on my desk.'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 5. StrengthsLabHeroCard + KnowledgeArenaFlowSheet
        await tester.pumpWidget(
          env.wrap(
            Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: StrengthsLabHeroCard(
                  expProvider: env.exp,
                  draft: null,
                  latestResult: null,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('exp_strengths_lab_hero_card')),
          findsOneWidget,
        );
        expect(find.text('🦉'), findsNothing);
        expect(tester.takeException(), isNull);

        await env.exp.startFreshKnowledgeArena(topic: KnowledgeArenaTopic.all);
        await tester.pumpWidget(
          env.wrap(const Scaffold(body: KnowledgeArenaFlowSheet())),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('btn_ka_save_and_exit')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Wave 4 — Localization Lockstep & Zero .pick()', () {
    test(
      'All Wave 4 keys exist in lockstep across app_translations.dart, app_en.arb & app_id.arb',
      () {
        final enFile = jsonDecode(
          File('assets/l10n/app_en.arb').readAsStringSync(),
        ) as Map<String, dynamic>;
        final idFile = jsonDecode(
          File('assets/l10n/app_id.arb').readAsStringSync(),
        ) as Map<String, dynamic>;

        final wave4Keys = (kNestinTranslations['en'] ?? const {})
            .keys
            .where((k) => k == 'scout_loc_title_short' || k.startsWith('w4_'))
            .toList();

        expect(wave4Keys.length, greaterThanOrEqualTo(60));
        final idMap = kNestinTranslations['id'] ?? const {};
        for (final key in wave4Keys) {
          expect(
            idMap.containsKey(key),
            isTrue,
            reason: 'Missing Indonesian key $key in kNestinTranslations',
          );
          expect(
            enFile.containsKey(key),
            isTrue,
            reason: 'Missing key $key in app_en.arb',
          );
          expect(
            idFile.containsKey(key),
            isTrue,
            reason: 'Missing key $key in app_id.arb',
          );
          expect(kNestinTranslations['en']![key], equals(enFile[key]));
          expect(idMap[key], equals(idFile[key]));
        }
      },
    );

    test('Zero .pick() localization bypasses in Wave 4 UI files', () {
      const files = [
        'lib/ui/screens/organize/money/money_hub_screen.dart',
        'lib/ui/screens/organize/money/money_transactions_accounts_views.dart',
        'lib/ui/screens/organize/money/money_budgets_recurring_reports_views.dart',
        'lib/ui/screens/organize/notes_list_screen.dart',
        'lib/ui/screens/organize/collections_list_screen.dart',
        'lib/ui/screens/organize/wishlist_screen.dart',
        'lib/ui/screens/journal/diary_entries_screen.dart',
        'lib/ui/screens/journal/memories_screen.dart',
        'lib/ui/screens/journal/timeline_screen.dart',
        'lib/ui/widgets/journal_prompt_carousel.dart',
        'lib/ui/widgets/throwback_section.dart',
        'lib/ui/screens/echo/gratitude_jar_screen.dart',
        'lib/ui/widgets/gratitude_jar_sheet.dart',
        'lib/ui/screens/explore/strengths_lab_section.dart',
        'lib/ui/screens/nest/bird_house_shared.dart',
      ];
      for (final path in files) {
        final content = File(path).readAsStringSync();
        expect(
          content.contains('.pick('),
          isFalse,
          reason: 'Found .pick( in $path',
        );
      }
    });
  });
}
