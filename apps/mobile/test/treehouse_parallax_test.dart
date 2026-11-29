import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nestin/core/l10n/app_language.dart';
import 'package:nestin/core/l10n/app_localizations.dart';
import 'package:nestin/core/theme/app_theme.dart';
import 'package:nestin/data/models/user_preferences.dart';
import 'package:nestin/data/services/oem_hardening_service.dart';
import 'package:nestin/data/services/storage_service.dart';
import 'package:nestin/providers/oem_hardening_provider.dart';
import 'package:nestin/providers/settings_provider.dart';
import 'package:nestin/providers/sound_provider.dart';
import 'package:nestin/providers/wearable_provider.dart';
import 'package:nestin/ui/screens/nest/nest_treehouse_scene_view.dart';
import 'package:nestin/ui/screens/settings/settings_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  List<TreehouseSceneBirdHotspot> sampleBirds() => [
        TreehouseSceneBirdHotspot(
          key: const Key('nest_scene_bird_roo'),
          roomKey: const Key('nest_scene_room_roo'),
          name: 'Roo',
          compactMetric: '06:30',
          accentColor: const Color(0xFFE04A3A),
          spriteAsset: 'assets/mascots/sprites/roo/welcome.png',
          fallbackIcon: Icons.alarm_rounded,
          fx: TreehouseSceneAnchors.rooPerch.dx,
          fy: TreehouseSceneAnchors.rooPerch.dy,
          roomBounds: TreehouseSceneAnchors.rooRoomBounds,
          onTap: () {},
        ),
      ];

  Widget wrapScene(
    Widget child, {
    bool disableAnimations = false,
  }) {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          disableAnimations: disableAnimations,
        ),
        child: Scaffold(body: child),
      ),
    );
  }

  group('Treehouse Illustrated 9:16 Canvases & Parallax', () {
    test('all 4 Dawn/Day/Sunset/Night 9:16 illustrated canvases exist on disk', () {
      for (final phase in TreehouseDayPhase.values) {
        final assetPath = phase.backdropAsset;
        expect(assetPath, startsWith('assets/images/treehouse_'));
        expect(assetPath, endsWith('.jpg'));
        final file = File(assetPath);
        expect(file.existsSync(), isTrue, reason: 'Missing $assetPath');
        expect(file.lengthSync(), greaterThan(500 * 1024));
      }
    });

    test('UserPreferences persists treehouseParallaxEnabled with legacy default true', () async {
      final prefs = UserPreferences.defaults().copyWith(
        treehouseParallaxEnabled: false,
      );
      final json = prefs.toJson();
      expect(json['treehouseParallaxEnabled'], isFalse);

      final restored = UserPreferences.fromJson(json);
      expect(restored.treehouseParallaxEnabled, isFalse);

      json.remove('treehouseParallaxEnabled');
      final legacy = UserPreferences.fromJson(json);
      expect(legacy.treehouseParallaxEnabled, isTrue);

      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.init();
      final settings = SettingsProvider(storage);
      expect(settings.treehouseParallaxEnabled, isTrue);

      await settings.setTreehouseParallaxEnabled(false);
      final reloaded = SettingsProvider(storage);
      expect(reloaded.treehouseParallaxEnabled, isFalse);

      settings.dispose();
      reloaded.dispose();
    });

    testWidgets(
      'backdropAssetPath overrides phase canvas and gyroscope tilt drives multi-plane parallax',
      (tester) async {
        final tiltController =
            StreamController<TreehouseTiltSample>.broadcast();
        addTearDown(tiltController.close);

        await tester.pumpWidget(
          wrapScene(
            NestTreehouseSceneView(
              phase: TreehouseDayPhase.sunset,
              backdropAssetPath: 'assets/images/treehouse_dawn.jpg',
              enableParallax: true,
              parallaxTiltStream: tiltController.stream,
              nextAlarmTime: '06:30',
              weather: null,
              birds: sampleBirds(),
              onOpenRooHouse: () {},
              onOpenScoutHouse: () {},
            ),
          ),
        );
        await tester.pump();

        // Explicit backdropAssetPath is rendered inside Image.asset
        final image = tester.widget<Image>(
          find.byKey(const Key('nest_scene_art_sunset')),
        );
        expect(
          (image.image as AssetImage).assetName,
          'assets/images/treehouse_dawn.jpg',
        );

        // Emit gyroscope tilt samples and verify multi-plane shift (atmosphere > world)
        tiltController.add(const TreehouseTiltSample(1.0, -0.5));
        await tester.pump();
        tiltController.add(const TreehouseTiltSample(1.0, -0.5));
        await tester.pump();

        final worldTransform = tester.widget<Transform>(
          find.byKey(const Key('nest_scene_parallax_world')),
        );
        final atmoTransform = tester.widget<Transform>(
          find.byKey(const Key('nest_scene_parallax_atmosphere')),
        );

        final worldTx = worldTransform.transform.getTranslation().x;
        final worldTy = worldTransform.transform.getTranslation().y;
        final atmoTx = atmoTransform.transform.getTranslation().x;
        final atmoTy = atmoTransform.transform.getTranslation().y;

        expect(worldTx, greaterThan(1.0));
        expect(worldTy, lessThan(-0.5));
        expect(atmoTx, greaterThan(worldTx));
        expect(atmoTy, lessThan(worldTy));
        expect(worldTransform.transform.getMaxScaleOnAxis(), greaterThan(1.005));
      },
    );

    testWidgets(
      'touch drag shifts parallax smoothly and springs back to center on release',
      (tester) async {
        await tester.pumpWidget(
          wrapScene(
            NestTreehouseSceneView(
              phase: TreehouseDayPhase.day,
              enableParallax: true,
              parallaxTiltStream: const Stream<TreehouseTiltSample>.empty(),
              nextAlarmTime: '07:00',
              weather: null,
              birds: sampleBirds(),
              onOpenRooHouse: () {},
              onOpenScoutHouse: () {},
            ),
          ),
        );
        await tester.pump();

        final gesture = await tester.startGesture(const Offset(195, 420));
        await gesture.moveBy(const Offset(60, -40));
        await tester.pump();

        final draggedWorld = tester.widget<Transform>(
          find.byKey(const Key('nest_scene_parallax_world')),
        );
        expect(draggedWorld.transform.getTranslation().x, greaterThan(2.0));
        expect(draggedWorld.transform.getTranslation().y, lessThan(-1.0));

        // Release pointer and let 380ms easeOutCubic spring-back finish
        await gesture.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        final resetWorld = tester.widget<Transform>(
          find.byKey(const Key('nest_scene_parallax_world')),
        );
        expect(resetWorld.transform.getTranslation().x, closeTo(0.0, 0.05));
        expect(resetWorld.transform.getTranslation().y, closeTo(0.0, 0.05));
      },
    );

    testWidgets(
      'reduced motion and enableParallax=false lock parallax strictly to zero',
      (tester) async {
        final tiltController =
            StreamController<TreehouseTiltSample>.broadcast();
        addTearDown(tiltController.close);

        // Case 1: Reduced Motion enabled
        await tester.pumpWidget(
          wrapScene(
            NestTreehouseSceneView(
              phase: TreehouseDayPhase.night,
              enableParallax: true,
              parallaxTiltStream: tiltController.stream,
              nextAlarmTime: '06:30',
              weather: null,
              birds: sampleBirds(),
              onOpenRooHouse: () {},
              onOpenScoutHouse: () {},
            ),
            disableAnimations: true,
          ),
        );
        await tester.pump();

        tiltController.add(const TreehouseTiltSample(1.0, 1.0));
        final gesture = await tester.startGesture(const Offset(195, 420));
        await gesture.moveBy(const Offset(80, 60));
        await gesture.up();
        await tester.pump();

        final reducedWorld = tester.widget<Transform>(
          find.byKey(const Key('nest_scene_parallax_world')),
        );
        expect(reducedWorld.transform.getTranslation().x, 0.0);
        expect(reducedWorld.transform.getTranslation().y, 0.0);
        expect(reducedWorld.transform.getMaxScaleOnAxis(), closeTo(1.0, 0.001));

        // Case 2: enableParallax = false
        await tester.pumpWidget(
          wrapScene(
            NestTreehouseSceneView(
              phase: TreehouseDayPhase.night,
              enableParallax: false,
              parallaxTiltStream: tiltController.stream,
              nextAlarmTime: '06:30',
              weather: null,
              birds: sampleBirds(),
              onOpenRooHouse: () {},
              onOpenScoutHouse: () {},
            ),
            disableAnimations: false,
          ),
        );
        await tester.pump();

        tiltController.add(const TreehouseTiltSample(-1.0, -1.0));
        await tester.pump();

        final disabledWorld = tester.widget<Transform>(
          find.byKey(const Key('nest_scene_parallax_world')),
        );
        expect(disabledWorld.transform.getTranslation().x, 0.0);
        expect(disabledWorld.transform.getTranslation().y, 0.0);
        expect(disabledWorld.transform.getMaxScaleOnAxis(), closeTo(1.0, 0.001));
      },
    );

    testWidgets('SettingsScreen toggles Treehouse Depth Parallax in EN and ID', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await AppLocalizations.ensureDateFormatting();
      final storage = await StorageService.init();
      final settings = SettingsProvider(storage);
      final oem = OemHardeningProvider(storage, MockOemHardeningService());
      final sound = SoundProvider(storage);
      final wearable = WearableProvider(storage);
      addTearDown(() {
        settings.dispose();
        oem.dispose();
        sound.dispose();
        wearable.dispose();
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<SettingsProvider>.value(value: settings),
            ChangeNotifierProvider<OemHardeningProvider>.value(value: oem),
            ChangeNotifierProvider<SoundProvider>.value(value: sound),
            ChangeNotifierProvider<WearableProvider>.value(value: wearable),
          ],
          child: Consumer<SettingsProvider>(
            builder: (_, s, _) => MaterialApp(
              theme: AppTheme.lightTheme,
              locale: s.locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const SettingsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final toggleFinder = find.byKey(
        const Key('settings_treehouse_parallax_switch'),
      );
      await tester.scrollUntilVisible(
        toggleFinder,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('Treehouse Depth Parallax'), findsOneWidget);
      expect(settings.treehouseParallaxEnabled, isTrue);

      await tester.tap(toggleFinder);
      await tester.pumpAndSettle();
      expect(settings.treehouseParallaxEnabled, isFalse);

      await settings.setLanguage(AppLanguage.id);
      await tester.pumpAndSettle();
      expect(find.text('Paralaks Kedalaman Rumah Pohon'), findsOneWidget);
    });
  });
}
