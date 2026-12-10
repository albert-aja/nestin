import 'dart:async';
import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/before_you_go.dart';
import '../../data/models/medication_snooze.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/widget_sync_service.dart';
import '../../providers/before_you_go_provider.dart';
import '../../providers/break_the_cycle_provider.dart';
import '../../providers/device_control_provider.dart';
import '../../providers/hydration_provider.dart';
import '../../providers/inspiration_provider.dart';
import '../../providers/medication_provider.dart';
import '../../providers/reading_provider.dart';
import '../../providers/seren_relaxation_provider.dart';
import '../../providers/settings_provider.dart';
import '../widgets/fade_through_indexed_stack.dart';
import '../widgets/quick_capture_sheet.dart';
import '../widgets/reading_tracker_sheet.dart';
import '../widgets/seren/mindful_app_pause_dialog.dart';
import 'alarms/alarm_edit_screen.dart';
import 'seren/seren_health_screen.dart';
import 'seren/seren_hydration_screen.dart';
import 'seren/seren_medication_screen.dart';
import 'seren/seren_sleep_screen.dart';
import 'alarms/alarms_list_screen.dart';
import 'automation/automation_hub_screen.dart';
import 'scout/before_you_go_screen.dart';
import 'scout/departure_check_in_screen.dart';
import 'scout/location_reminders_screen.dart';
import 'discipline/digital_discipline_screen.dart';
import 'explore/bucket_list_screen.dart';
import 'home/home_dashboard_screen.dart';
import 'inspiration/inspiration_screen.dart';
import 'nest/bird_house_shared.dart';
import 'nest/echo_house_screen.dart';
import 'nest/nest_treehouse_screen.dart';
import 'nest/pippin_house_screen.dart';
import 'nest/roo_house_screen.dart';
import 'nest/scout_house_screen.dart';
import 'nest/seren_house_screen.dart';
import 'nest/twill_house_screen.dart';
import 'organize/collections_list_screen.dart';
import 'organize/money/money_hub_screen.dart';
import 'organize/wishlist_screen.dart';
import 'reminders/reminders_list_screen.dart';
import 'scout/phone_modes_screen.dart';
import 'search/universal_search_screen.dart';
import 'seren/comfort_and_habits_screen.dart';
import 'seren/mental_wellness_screen.dart';
import 'seren/seren_relaxation_screen.dart';
import 'settings/permission_center_screen.dart';
import 'time/calendar_screen.dart';
import 'time/tasks_screen.dart';
import 'timers/timers_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  /// Height of the undocked floating pill dock capsule.
  static const double dockHeight = 60.0;

  /// Horizontal inset of the floating pill navbar from viewport edges (`16–20dp`).
  static const double dockHorizontalMargin = 18.0;

  /// Floating vertical offset above the bottom safe-area inset (`12–16dp`).
  static const double dockBottomMargin = 14.0;

  /// Height the raised center `+` Quick Capture button protrudes above the pill.
  static const double fabProtrusion = 16.0;

  /// Extra bottom clearance above the raised `+` Quick Capture button so bottom
  /// hints and scroll content never crowd the FAB (`>= 24dp`).
  static const double fabExtraClearance = 26.0;

  /// Combined overhang clearance (`42dp`) above the pill top edge.
  static const double fabClearance = fabProtrusion + fabExtraClearance;

  /// Full bottom clearance above the bottom safe-area inset for `extendBody`
  /// screens (`14 + 60 + 16 + 26 = 116dp`).
  static const double floatingDockClearance =
      dockBottomMargin + dockHeight + fabProtrusion + fabExtraClearance;

  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen>
    with WidgetsBindingObserver {
  /// 0 = Dashboard (`HomeDashboardScreen`), 1 = Nest (`NestTreehouseScreen`).
  int _currentIndex = 0;
  StreamSubscription<Uri>? _deepLinkSubscription;
  StreamSubscription<String>? _notifSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _deepLinkSubscription =
        WidgetSyncService.instance.deepLinkStream.listen(_handleDeepLink);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        final notifService =
            Provider.of<NotificationService>(context, listen: false);
        _notifSubscription = notifService.payloadStream.listen((payload) {
          if (!mounted) return;
          if (payload == 'wind_down_ambient' || payload == 'wind_down') {
            _selectDockTab(1);
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SerenSleepScreen(),
              ),
            );
          } else if (payload == 'seren_health_move') {
            _selectDockTab(1);
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SerenHealthScreen(),
              ),
            );
          } else if (payload == 'location_reminders') {
            _selectDockTab(1);
            LocationRemindersScreen.push(context);
          } else if (payload == BeforeYouGoProvider.payloadPrefix ||
              payload.startsWith('${BeforeYouGoProvider.payloadPrefix}|')) {
            final parsed = BeforeYouGoProvider.parsePayload(payload);
            _selectDockTab(1);
            final byg = tryReadProvider<BeforeYouGoProvider>(context);
            final ev = (parsed != null && parsed.eventId.isNotEmpty)
                ? byg?.findEventById(parsed.eventId)
                : null;
            if (ev != null &&
                ev.headsUpStyle == DepartureHeadsUpStyle.fullScreenCheckIn) {
              DepartureCheckInScreen.open(context, event: ev);
            } else {
              BeforeYouGoScreen.push(
                context,
                initialPresetId: parsed?.presetId,
                initialEventId: parsed?.eventId,
              );
            }
          } else if (payload.startsWith(MedicationSnooze.payloadPrefix)) {
            _selectDockTab(1);
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SerenMedicationScreen(),
              ),
            );
          } else if (payload == ReadingProvider.reminderPayload ||
              payload == 'nestin://reading') {
            _selectDockTab(1);
            ReadingTrackerSheet.show(context);
          } else if (payload == 'mental_aid' ||
              payload == 'nestin://mental_aid' ||
              payload == 'mental_wellness') {
            _selectDockTab(1);
            final layer = (payload == 'mental_aid' ||
                    payload == 'nestin://mental_aid')
                ? 1
                : 0;
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => MentalWellnessScreen(initialLayer: layer),
              ),
            );
          } else if (payload.startsWith('nestin://')) {
            final uri = Uri.tryParse(payload);
            if (uri != null) {
              _handleDeepLink(uri);
            }
          }
        });
      } catch (_) {}
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (state == AppLifecycleState.resumed) {
      try {
        Provider.of<MedicationProvider>(context, listen: false)
            .reloadFromStorage();
      } catch (_) {}
      try {
        final byg = Provider.of<BeforeYouGoProvider>(context, listen: false);
        byg.reloadFromStorage().then((_) {
          if (mounted) {
            byg.checkForegroundFullScreenDepartures();
          }
        });
      } catch (_) {}
      try {
        Provider.of<HydrationProvider>(context, listen: false)
            .reloadFromStorage();
      } catch (_) {}
      try {
        Provider.of<DeviceControlProvider>(context, listen: false)
            .refreshCapabilities();
      } catch (_) {}
      try {
        final btc = Provider.of<BreakTheCycleProvider>(context, listen: false);
        btc.reloadFromStorage();
        btc.checkForegroundAppForMindfulPause().then((pkg) {
          if (pkg != null && mounted) {
            MindfulAppPauseDialog.show(
              context,
              packageName: pkg,
              onStepBackToUrgeSupport: () {
                if (!mounted) return;
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MentalWellnessScreen(
                      openUrgeSupportOnInit: true,
                    ),
                  ),
                );
              },
            );
          }
        });
      } catch (_) {}
      try {
        Provider.of<SettingsProvider>(context, listen: false)
            .evaluateAutoLock();
      } catch (_) {}
      try {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final l10n = AppLocalizations.of(context);
        Provider.of<InspirationProvider>(context, listen: false)
            .topUpDailyWallpaperCacheIfNeeded(
          isDark: isDark,
          l10n: l10n,
        );
      } catch (_) {}
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      try {
        Provider.of<SettingsProvider>(context, listen: false)
            .notifyDiaryLeft();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _deepLinkSubscription?.cancel();
    _notifSubscription?.cancel();
    super.dispose();
  }

  void _selectDockTab(int index) {
    final target = index.clamp(0, 1);
    if (_currentIndex == target) return;
    setState(() {
      _currentIndex = target;
    });
  }

  /// Compatibility router bridging legacy 5-tab callbacks (from Dashboard
  /// links) to the 3-slot dock and 6 Bird House destinations.
  void _handleLegacyTabRoute(int tab, [int? subTab]) {
    if (!mounted) return;
    final l10n = context.l10n;
    switch (tab) {
      case 0:
        _selectDockTab(0);
        return;
      case 1:
        _selectDockTab(1);
        final target = switch (subTab) {
          0 => const AlarmsListScreen(),
          1 => const RemindersListScreen(),
          2 => const CalendarScreen(),
          3 => const RooTasksRoutinesScreen(initialIndex: 0),
          4 => const RooTasksRoutinesScreen(initialIndex: 1),
          5 => const TimersScreen(),
          6 => const DigitalDisciplineScreen(),
          _ => const RooHouseScreen(),
        };
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => target),
        );
        return;
      case 2:
        _selectDockTab(1);
        if (subTab == 3) {
          MoneyHubScreen.push(context);
          return;
        }
        final target = switch (subTab) {
          1 => BirdToolPageScaffold(
              title: l10n.tr('house_twill_lists_title'),
              child: const CollectionsListScreen(),
            ),
          2 => BirdToolPageScaffold(
              title: l10n.tr('tab_wishlist'),
              child: const WishlistScreen(),
            ),
          _ => const TwillHouseScreen(),
        };
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => target),
        );
        return;
      case 3:
        _selectDockTab(1);
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const EchoHouseScreen()),
        );
        return;
      case 4:
      default:
        _selectDockTab(1);
        return;
    }
  }

  void _handleDeepLink(Uri uri) {
    if (!mounted) return;

    if (uri.host == 'alarms') {
      _selectDockTab(1);
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const AlarmsListScreen()),
      );
    } else if (uri.host == 'timers') {
      final seg = int.tryParse(uri.queryParameters['tab'] ?? '') ?? 0;
      _selectDockTab(1);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TimersScreen(initialSegment: seg),
        ),
      );
    } else if (uri.host == 'habits') {
      _selectDockTab(1);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const RooTasksRoutinesScreen(initialIndex: 1),
        ),
      );
    } else if (uri.host == 'new_alarm') {
      _selectDockTab(1);
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const AlarmEditScreen()),
      );
    } else if (uri.host == 'wind_down' || uri.host == 'ambient_wind_down') {
      _selectDockTab(1);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const SerenSleepScreen(),
        ),
      );
    } else if (uri.host == 'health') {
      _selectDockTab(1);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const SerenHealthScreen(),
        ),
      );
    } else if (uri.host == 'hydration') {
      _selectDockTab(1);
      if (uri.queryParameters['action'] == 'add_glass') {
        _logQuickGlass();
      } else {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const SerenHydrationScreen(),
          ),
        );
      }
    } else if (uri.host == 'play_sound') {
      _playQuickSound(
        uri.queryParameters['id'] ?? 'rain',
        int.tryParse(uri.queryParameters['minutes'] ?? '') ?? 30,
      );
    } else if (uri.host == 'seren') {
      _selectDockTab(1);
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const SerenRelaxationScreen()),
      );
    } else if (uri.host == 'medication') {
      _selectDockTab(1);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const SerenMedicationScreen(),
        ),
      );
    } else if (uri.host == 'mental_aid' || uri.host == 'mental_wellness') {
      _selectDockTab(1);
      final layer = int.tryParse(uri.queryParameters['layer'] ?? '') ??
          (uri.host == 'mental_aid' ? 1 : 0);
      final openUrgeSupport = uri.queryParameters['urge_support'] == '1';
      if (uri.host == 'mental_wellness' && !openUrgeSupport && layer == 2) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const ComfortAndHabitsScreen(initialTabIndex: 0),
          ),
        );
      } else if (uri.host == 'mental_wellness' &&
          !openUrgeSupport &&
          layer == 3) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const ComfortAndHabitsScreen(initialTabIndex: 1),
          ),
        );
      } else {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MentalWellnessScreen(
              initialLayer: layer,
              openUrgeSupportOnInit: openUrgeSupport,
            ),
          ),
        );
      }
    } else if (uri.host == 'reading') {
      _selectDockTab(1);
      ReadingTrackerSheet.show(context);
    } else if (uri.host == 'bucket_list') {
      _selectDockTab(1);
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const BucketListScreen()),
      );
    } else if (uri.host == 'location_reminders') {
      _selectDockTab(1);
      LocationRemindersScreen.push(context);
    } else if (uri.host == 'before_you_go') {
      _selectDockTab(1);
      BeforeYouGoScreen.push(
        context,
        initialPresetId: uri.queryParameters['presetId'],
        initialEventId: uri.queryParameters['eventId'],
      );
    } else if (uri.host == 'money') {
      _selectDockTab(1);
      MoneyHubScreen.push(context);
    } else if (uri.host == 'quick_capture') {
      final type = uri.queryParameters['type'];
      CaptureType? captureType;
      if (type == 'note') {
        captureType = CaptureType.note;
      } else if (type == 'task') {
        captureType = CaptureType.task;
      } else if (type == 'reminder') {
        captureType = CaptureType.reminder;
      } else if (type == 'journal' || type == 'diary') {
        captureType = CaptureType.journal;
      } else if (type == 'wishlist') {
        captureType = CaptureType.wishlist;
      }
      QuickCaptureSheet.show(context, initialType: captureType);
    } else if (uri.host == 'wellbeing' || uri.host == 'discipline') {
      final rawTab = int.tryParse(uri.queryParameters['tab'] ?? '');
      _selectDockTab(1);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DigitalDisciplineScreen(initialTab: rawTab ?? 0),
        ),
      );
    } else if (uri.host == 'phone_modes') {
      _selectDockTab(1);
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const PhoneModesScreen()),
      );
    } else if (uri.host == 'permissions') {
      _selectDockTab(1);
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const PermissionCenterScreen()),
      );
    } else if (uri.host == 'automation') {
      _selectDockTab(1);
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const AutomationHubScreen()),
      );
    } else if (uri.host == 'inspiration') {
      final quoteId = uri.queryParameters['quoteId'];
      final tabParam = uri.queryParameters['tab'];
      final inspProvider =
          Provider.of<InspirationProvider>(context, listen: false);
      if (quoteId != null && quoteId.isNotEmpty) {
        inspProvider.highlightQuote(quoteId);
      }
      final initialTab = tabParam == 'submissions'
          ? InspirationSectionTab.submissions
          : (tabParam == 'favorites'
              ? InspirationSectionTab.favorites
              : InspirationSectionTab.browse);
      _selectDockTab(1);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => InspirationScreen(initialTab: initialTab),
        ),
      );
    } else if (uri.host == 'house') {
      _selectDockTab(1);
      final bird = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : '';
      final Widget? screen = switch (bird) {
        'roo' => const RooHouseScreen(),
        'scout' => const ScoutHouseScreen(),
        'seren' => const SerenHouseScreen(),
        'pippin' => const PippinHouseScreen(),
        'twill' => const TwillHouseScreen(),
        'echo' => const EchoHouseScreen(),
        _ => null,
      };
      if (screen != null) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => screen),
        );
      }
    }
  }

  /// Launcher shortcut `nestin://hydration?action=add_glass`: logs +250ml.
  Future<void> _logQuickGlass() async {
    try {
      final hydration = Provider.of<HydrationProvider>(context, listen: false);
      await hydration.addGlass();
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(context.l10n.tr('shortcut_water_logged')),
        ),
      );
    } catch (_) {}
  }

  /// Launcher shortcut `nestin://play_sound?id=rain&minutes=30`: instantly
  /// plays one Seren sound with a sleep timer.
  Future<void> _playQuickSound(String soundId, int minutes) async {
    try {
      final seren =
          Provider.of<SerenRelaxationProvider>(context, listen: false);
      await seren.playSingleSound(soundId);
      await seren.startPlaybackTimer(minutes);
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(context.l10n.tr('shortcut_sound_playing')),
        ),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafeInset = MediaQuery.paddingOf(context).bottom;
    final overlayClearance =
        bottomSafeInset + MainNavigationScreen.floatingDockClearance;

    final pages = [
      HomeDashboardScreen(
        onNavigateTab: _handleLegacyTabRoute,
        bottomOverlayClearance: overlayClearance,
      ),
      NestTreehouseScreen(
        isActive: _currentIndex == 1,
        bottomOverlayClearance: overlayClearance,
      ),
    ];

    return Scaffold(
      extendBody: true,
      body: FadeThroughIndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: _ThreeSlotBottomDock(
        currentIndex: _currentIndex,
        onSelectTab: _selectDockTab,
        onQuickCaptureTap: () => QuickCaptureSheet.show(context),
        onQuickCaptureLongPress: () {
          HapticFeedback.mediumImpact();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const UniversalSearchScreen(),
            ),
          );
        },
      ),
    );
  }
}

class _ThreeSlotBottomDock extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onQuickCaptureTap;
  final VoidCallback onQuickCaptureLongPress;

  const _ThreeSlotBottomDock({
    required this.currentIndex,
    required this.onSelectTab,
    required this.onQuickCaptureTap,
    required this.onQuickCaptureLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = AppColors.isDark(context);
    final selectedColor = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;
    final quickCaptureColor = AppColors.rooAdaptive(context);
    final unselectedColor = AppColors.textSecondary(context);
    final pillRadius = BorderRadius.circular(30);

    final pillInner = Material(
      type: MaterialType.transparency,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.dockSurface(context),
          borderRadius: pillRadius,
        ),
        child: Row(
          children: [
            // Left Slot: Dashboard (icons-only, 48x48dp target + Semantics)
            Expanded(
              child: _DockTabItem(
                itemKey: const Key('nav_slot_dashboard'),
                icon: Icons.grid_view_outlined,
                activeIcon: Icons.grid_view_rounded,
                label: l10n.tr('nav_dashboard'),
                isSelected: currentIndex == 0,
                selectedColor: selectedColor,
                unselectedColor: unselectedColor,
                onTap: () => onSelectTab(0),
              ),
            ),
            // Spacer reserving clean breathing room for center sage (+) button
            const SizedBox(width: 76),
            // Right Slot: Nest (icons-only, 48x48dp target + Semantics)
            Expanded(
              child: _DockTabItem(
                itemKey: const Key('nav_slot_nest'),
                icon: Icons.cottage_outlined,
                activeIcon: Icons.cottage_rounded,
                label: l10n.tr('nav_nest'),
                isSelected: currentIndex == 1,
                selectedColor: selectedColor,
                unselectedColor: unselectedColor,
                onTap: () => onSelectTab(1),
              ),
            ),
          ],
        ),
      ),
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          MainNavigationScreen.dockHorizontalMargin,
          0,
          MainNavigationScreen.dockHorizontalMargin,
          MainNavigationScreen.dockBottomMargin,
        ),
        child: SizedBox(
          height:
              MainNavigationScreen.dockHeight + MainNavigationScreen.fabProtrusion,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // Undocked floating pill capsule
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: MainNavigationScreen.dockHeight,
                child: Container(
                  key: const Key('main_floating_pill_dock'),
                  decoration: BoxDecoration(
                    borderRadius: pillRadius,
                    boxShadow: isDark
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.44),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ]
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.09),
                              blurRadius: 22,
                              offset: const Offset(0, 8),
                            ),
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                  ),
                  child: ClipRRect(
                    borderRadius: pillRadius,
                    child: isDark
                        ? BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                            child: pillInner,
                          )
                        : pillInner,
                  ),
                ),
              ),
              // Center Slot: Raised Muted Terracotta (+) Quick Capture Button
              Positioned(
                top: 0,
                child: Tooltip(
                  message: l10n.tr('nav_quick_capture_hint'),
                  child: Semantics(
                    button: true,
                    label: l10n.tr('quick_capture'),
                    child: GestureDetector(
                      key: const Key('nav_slot_quick_capture'),
                      onTap: onQuickCaptureTap,
                      onLongPress: onQuickCaptureLongPress,
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: quickCaptureColor,
                          boxShadow: [
                            BoxShadow(
                              color: quickCaptureColor
                                  .withValues(alpha: isDark ? 0.34 : 0.28),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockTabItem extends StatelessWidget {
  final Key itemKey;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final Color selectedColor;
  final Color unselectedColor;
  final VoidCallback onTap;

  const _DockTabItem({
    required this.itemKey,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.selectedColor,
    required this.unselectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? selectedColor : unselectedColor;
    final isDark = AppColors.isDark(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: InkWell(
          key: itemKey,
          onTap: onTap,
          borderRadius: BorderRadius.circular(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: SizedBox.expand(
              child: Center(
                child: AnimatedContainer(
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? selectedColor.withValues(alpha: isDark ? 0.12 : 0.08)
                        : Colors.transparent,
                  ),
                  child: Icon(
                    isSelected ? activeIcon : icon,
                    size: 22,
                    color: color,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
