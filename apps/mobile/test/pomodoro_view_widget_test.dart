import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nestin/data/services/audio_service.dart';
import 'package:nestin/data/services/device_control_service.dart';
import 'package:nestin/data/services/notification_service.dart';
import 'package:nestin/data/services/storage_service.dart';
import 'package:nestin/providers/device_control_provider.dart';
import 'package:nestin/providers/settings_provider.dart';
import 'package:nestin/providers/timer_provider.dart';
import 'package:nestin/ui/screens/discipline/digital_discipline_screen.dart';
import 'package:nestin/ui/screens/timers/timers_screen.dart';
import 'package:nestin/ui/widgets/nestin_root_overlay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('xyz.luan/audioplayers.global'),
    (call) async => 1,
  );
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('xyz.luan/audioplayers'),
    (call) async => 1,
  );

  testWidgets(
      'TimersScreen renders Open-Canvas Pomodoro (Focus | Progress | Settings), Ambient Sound sheet with localized Off, and Quick Start -> Full-Screen Active Timer + Mini Pill',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storageService = StorageService(prefs);
    final notificationService = NotificationService();
    final audioService = AudioService();
    final timerProvider = TimerProvider(
      storageService,
      notificationService,
      audioService,
    );
    final rootNavKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(
      ChangeNotifierProvider<TimerProvider>.value(
        value: timerProvider,
        child: MaterialApp(
          navigatorKey: rootNavKey,
          builder: (context, child) => NestinRootOverlay(
            rootNavigatorKey: rootNavKey,
            child: child!,
          ),
          home: const TimersScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify compact top switcher items
    expect(find.text('Pomodoro'), findsOneWidget);
    expect(find.text('Timers'), findsOneWidget);

    // Verify Pomodoro View initial state & bottom 3-pill switcher
    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('Focus'), findsOneWidget);
    expect(find.text('Progress'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    // Open Ambient Sound bottom sheet & verify localized 'Off' (zero raw key)
    await tester.tap(find.byKey(const Key('pomodoro_top_sound_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Ambient Sound'), findsOneWidget);
    expect(find.text('Off'), findsWidgets);
    expect(find.text('seren_sound_none_label'), findsNothing);
    expect(find.text('Gentle Rain'), findsOneWidget);
    Navigator.of(rootNavKey.currentContext!).pop();
    await tester.pumpAndSettle();

    // Switch to Progress and Settings sub-views
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('ACTIVITY MAP'), findsOneWidget);
    expect(find.text('WEEKLY FOCUS'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Auto-start next phase'), findsOneWidget);

    // Switch to Custom Timers Tab
    await tester.tap(find.text('Timers'));
    await tester.pumpAndSettle();

    expect(find.text('QUICK START'), findsOneWidget);
    expect(find.text('1m Tea'), findsOneWidget);
    expect(find.text('3m Eggs'), findsOneWidget);

    // 1-tap Quick Start launches straight into Full-Screen Active Timer View
    await tester.tap(find.text('1m Tea'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byKey(const Key('full_screen_custom_timer_view')), findsOneWidget);

    // Minimize -> returns to list
    await tester.tap(find.byKey(const Key('custom_timer_minimize_btn')));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    timerProvider.dispose();
  });

  testWidgets(
      'PomodoroView displays Focus Lock caption and opens DigitalDisciplineScreen Locks tab',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storageService = StorageService(prefs);
    final notificationService = NotificationService();
    final audioService = AudioService();
    final timerProvider = TimerProvider(
      storageService,
      notificationService,
      audioService,
    );
    final settingsProvider = SettingsProvider(storageService);
    final dcProvider = DeviceControlProvider(
      storageService,
      service: MockDeviceControlService(),
      notifications: notificationService,
      autoRefresh: false,
    );
    await dcProvider.refreshAll();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsProvider>.value(value: settingsProvider),
          ChangeNotifierProvider<TimerProvider>.value(value: timerProvider),
          ChangeNotifierProvider<DeviceControlProvider>.value(value: dcProvider),
        ],
        child: const MaterialApp(
          home: TimersScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('pomodoro_focus_lock_pill')), findsOneWidget);

    await tester.tap(find.byKey(const Key('pomodoro_focus_lock_pill')));
    await tester.pumpAndSettle();

    expect(find.byType(DigitalDisciplineScreen), findsOneWidget);
    expect(find.text('Focus Lock & Roo Pomodoro Sync'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    dcProvider.dispose();
    timerProvider.dispose();
  });
}
