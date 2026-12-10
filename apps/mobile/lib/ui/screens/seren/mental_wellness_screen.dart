import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/mental_wellness_models.dart';
import '../../../data/services/storage_service.dart';
import '../../../providers/break_the_cycle_provider.dart';
import '../../../providers/journal_provider.dart';
import '../../../providers/seren_relaxation_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/timer_provider.dart';
import '../../widgets/security_pin_gate_sheet.dart';
import '../echo/gratitude_jar_screen.dart';
import 'comfort_and_habits_screen.dart';
import 'mental_wellness_level2_sheets.dart';
import 'mental_wellness_level3_4_sheets.dart';
import 'mental_wellness_sheets.dart';
import 'mental_wellness_support_sheets.dart';
import 'seren_breathing_screen.dart';
import 'seren_relaxation_screen.dart';

enum _StarryNeedDoor {
  overwhelmedAnxious,
  racingThoughts,
  feelingUrge,
  heavyLonelyLow,
  quietComfort,
}

class _Beat2Selection {
  final _StarryNeedDoor door;
  final FeltStateType? feltState;

  const _Beat2Selection({
    required this.door,
    this.feltState,
  });
}

/// Tab-free **Starry Night-Sky Mental Support Sanctuary** (`EFA-01..08`,
/// `BTC-02`, `GS-04`, `GS-05`).
///
/// Designed for low-glare late-night and overstimulated distress moments with
/// an unhurried 2-beat Seren flow and zero tab clutter, quiz scoring, or
/// streaks. Deeper Comfort Kit, People, Habits, and Guides live in
/// [ComfortAndHabitsScreen].
class MentalWellnessScreen extends StatefulWidget {
  /// Kept for route/deep-link backward compatibility.
  final int initialLayer;

  /// When `true` (e.g. launched via native `NestinShieldActivity` Step Back),
  /// lands directly on the Urge Support beat and opens `UrgeSurfingSheet`.
  final bool openUrgeSupportOnInit;

  const MentalWellnessScreen({
    super.key,
    this.initialLayer = 1,
    this.openUrgeSupportOnInit = false,
  });

  @override
  State<MentalWellnessScreen> createState() => _MentalWellnessScreenState();
}

class _MentalWellnessScreenState extends State<MentalWellnessScreen>
    with SingleTickerProviderStateMixin {
  bool _calmMode = false;
  bool _showMoreStates = false;
  _Beat2Selection? _selection;

  late final AnimationController _starController;
  BreakTheCycleProvider? _ownedBtcProvider;
  final Object _overlayExclusionToken = Object();
  TimerProvider? _timerProvider;

  @override
  void initState() {
    super.initState();
    _starController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
    if (widget.openUrgeSupportOnInit) {
      _selection = const _Beat2Selection(door: _StarryNeedDoor.feelingUrge);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _timerProvider = _tryRead<TimerProvider>(context);
      _timerProvider?.registerOverlayExclusion(_overlayExclusionToken);
      if (widget.openUrgeSupportOnInit) {
        final btc = _resolveBtc(context);
        if (btc != null) {
          UrgeSurfingSheet.show(context, btc: btc);
        }
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncStarAnimation();
  }

  @override
  void dispose() {
    _starController.dispose();
    _timerProvider?.unregisterOverlayExclusion(_overlayExclusionToken);
    _ownedBtcProvider?.dispose();
    super.dispose();
  }

  T? _tryRead<T>(BuildContext context, {bool listen = false}) {
    try {
      return Provider.of<T>(context, listen: listen);
    } catch (_) {
      return null;
    }
  }

  BreakTheCycleProvider? _resolveBtc(BuildContext context) {
    final fromTree = _tryRead<BreakTheCycleProvider>(context, listen: true);
    if (fromTree != null) return fromTree;
    if (_ownedBtcProvider != null) return _ownedBtcProvider;

    final storage = _tryRead<StorageService>(context, listen: false);
    if (storage != null) {
      _ownedBtcProvider = BreakTheCycleProvider(storage);
      return _ownedBtcProvider;
    }
    return null;
  }

  bool _isReducedMotion(BuildContext context, SerenRelaxationProvider? seren) {
    return (seren?.lowMotionVisuals ?? false) ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
  }

  void _syncStarAnimation([SerenRelaxationProvider? serenOverride]) {
    final seren =
        serenOverride ?? _tryRead<SerenRelaxationProvider>(context);
    final reducedMotion = _isReducedMotion(context, seren);
    final shouldAnimate = !reducedMotion && !_calmMode;
    if (shouldAnimate) {
      if (!_starController.isAnimating) {
        _starController.repeat();
      }
    } else {
      if (_starController.isAnimating) {
        _starController.stop();
      }
    }
  }

  void _selectDoor(
    _StarryNeedDoor door,
    BreakTheCycleProvider btc, {
    FeltStateType? feltState,
  }) {
    if (feltState != null) {
      btc.selectFeltState(feltState);
    }
    setState(() {
      _selection = _Beat2Selection(door: door, feltState: feltState);
    });
  }

  void _openComfortAndHabits({int initialTabIndex = 0}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ComfortAndHabitsScreen(initialTabIndex: initialTabIndex),
      ),
    );
  }

  Future<void> _handleReadMyWhy(BreakTheCycleProvider btc) async {
    final settings = _tryRead<SettingsProvider>(context, listen: false);
    if (settings != null &&
        settings.isDiaryLockEnabled &&
        !settings.isDiaryUnlocked) {
      final ok = await SecurityPinGateSheet.verifyOrPrompt(context);
      if (!ok || !mounted) return;
    }
    await showMyWhyViewerSheet(context, btc: btc);
  }

  @override
  Widget build(BuildContext context) {
    final btc = _resolveBtc(context);
    if (btc == null) {
      return const AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.serenNightBottom,
          body: Center(
            child: CircularProgressIndicator(color: AppColors.serenLight),
          ),
        ),
      );
    }

    return ChangeNotifierProvider<BreakTheCycleProvider>.value(
      value: btc,
      child: Consumer<BreakTheCycleProvider>(
        builder: (context, provider, _) => _buildSanctuary(context, provider),
      ),
    );
  }

  Widget _buildSanctuary(BuildContext context, BreakTheCycleProvider btc) {
    final l10n = context.l10n;
    final seren = _tryRead<SerenRelaxationProvider>(context, listen: true);
    final reducedMotion = _isReducedMotion(context, seren);
    _syncStarAnimation(seren);
    final animateStars = !reducedMotion && !_calmMode;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        key: const Key('mw_starry_scaffold'),
        backgroundColor: AppColors.serenNightBottom,
        body: Stack(
          children: [
            // Cozy twilight indigo-charcoal gradient + soft periwinkle nebula
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.serenNightTop,
                      AppColors.serenNightMid,
                      AppColors.serenNightBottom,
                    ],
                  ),
                ),
                child: AnimatedBuilder(
                  animation: _starController,
                  builder: (context, _) {
                    return CustomPaint(
                      key: const Key('mw_starry_sky_canvas'),
                      painter: _StarryNightSkyPainter(
                        phase: animateStars ? _starController.value : 0.25,
                        calmDim: _calmMode,
                      ),
                    );
                  },
                ),
              ),
            ),

            // Calm foreground content
            SafeArea(
              child: Column(
                children: [
                  _buildTopBar(context, l10n),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: AnimatedSwitcher(
                        duration: reducedMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 240),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeOutCubic,
                        child: _selection == null
                            ? _buildBeat1Prompt(context, l10n, btc)
                            : _buildBeat2FollowUp(
                                context,
                                l10n,
                                btc,
                                seren,
                                _selection!,
                              ),
                      ),
                    ),
                  ),
                  _buildPinnedCrisisFooter(context, l10n, btc),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 12, 4),
      child: Row(
        children: [
          IconButton(
            key: const Key('mw_back_btn'),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.serenNightTextPrimary,
            ),
          ),
          const Spacer(),
          IconButton(
            key: const Key('mw_open_comfort_habits_btn'),
            tooltip: l10n.tr('mw_comfort_habits_title'),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => _openComfortAndHabits(),
            icon: const Icon(
              Icons.bookmarks_outlined,
              size: 20,
              color: AppColors.serenNightTextSecondary,
            ),
          ),
          IconButton(
            key: const Key('mw_calm_mode_toggle'),
            tooltip: l10n.tr(
              _calmMode ? 'mw_calm_mode_on' : 'mw_calm_mode_off',
            ),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              setState(() => _calmMode = !_calmMode);
              _syncStarAnimation();
            },
            icon: Icon(
              _calmMode ? Icons.visibility_rounded : Icons.spa_outlined,
              size: 21,
              color: _calmMode
                  ? AppColors.serenLight
                  : AppColors.serenNightTextSecondary,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            key: const Key('mw_quick_exit_btn'),
            borderRadius: BorderRadius.circular(999),
            onTap: () => Navigator.of(context).maybePop(),
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.serenNightGlassSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.logout_rounded,
                    size: 15,
                    color: AppColors.serenNightTextSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.tr('mw_quick_exit'),
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.serenNightTextPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSerenHaloSprite({
    required String assetPath,
    double size = 104,
  }) {
    return Container(
      width: size + 44,
      height: size + 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            AppColors.seren.withValues(alpha: _calmMode ? 0.10 : 0.16),
            Colors.transparent,
          ],
        ),
      ),
      child: SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          assetPath,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Icon(
            Icons.spa_rounded,
            size: 56,
            color: AppColors.serenLight,
          ),
        ),
      ),
    );
  }

  Widget _buildBeat1Prompt(
    BuildContext context,
    AppLocalizations l10n,
    BreakTheCycleProvider btc,
  ) {
    const extraStates = [
      FeltStateType.anxious,
      FeltStateType.lonely,
      FeltStateType.justNeedAMoment,
    ];

    return Column(
      key: const Key('mw_starry_beat_1'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 4),
        Center(
          child: _buildSerenHaloSprite(
            assetPath: 'assets/mascots/sprites/seren/peace.png',
            size: 104,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.tr('mw_starry_greeting'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
            color: AppColors.serenNightTextPrimary,
          ),
        ),
        if (!_calmMode) ...[
          const SizedBox(height: 6),
          Text(
            l10n.tr('mw_starry_reassurance'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppColors.serenNightTextSecondary,
            ),
          ),
        ],
        const SizedBox(height: 22),

        // 5 Clear Starting Need Pills
        _starryNeedPill(
          buttonKey: const Key('mw_felt_state_overwhelmed'),
          icon: Icons.waves_rounded,
          label: l10n.tr('mw_starry_need_overwhelmed'),
          onTap: () => _selectDoor(
            _StarryNeedDoor.overwhelmedAnxious,
            btc,
            feltState: FeltStateType.overwhelmed,
          ),
        ),
        const SizedBox(height: 10),
        _starryNeedPill(
          buttonKey: const Key('mw_felt_state_racingThoughts'),
          icon: Icons.blur_on_rounded,
          label: l10n.tr('mw_starry_need_racing'),
          onTap: () => _selectDoor(
            _StarryNeedDoor.racingThoughts,
            btc,
            feltState: FeltStateType.racingThoughts,
          ),
        ),
        const SizedBox(height: 10),
        _starryNeedPill(
          buttonKey: const Key('mw_felt_state_urge'),
          icon: Icons.hourglass_bottom_rounded,
          label: l10n.tr('mw_starry_need_urge'),
          onTap: () => _selectDoor(_StarryNeedDoor.feelingUrge, btc),
        ),
        const SizedBox(height: 10),
        _starryNeedPill(
          buttonKey: const Key('mw_felt_state_difficultDay'),
          icon: Icons.nights_stay_rounded,
          label: l10n.tr('mw_starry_need_heavy'),
          onTap: () => _selectDoor(
            _StarryNeedDoor.heavyLonelyLow,
            btc,
            feltState: FeltStateType.difficultDay,
          ),
        ),
        const SizedBox(height: 10),
        _starryNeedPill(
          buttonKey: const Key('mw_felt_state_needComfort'),
          icon: Icons.local_cafe_rounded,
          label: l10n.tr('mw_starry_need_comfort'),
          onTap: () => _selectDoor(
            _StarryNeedDoor.quietComfort,
            btc,
            feltState: FeltStateType.needComfort,
          ),
        ),

        const SizedBox(height: 10),
        Center(
          child: TextButton.icon(
            key: const Key('mw_more_states_toggle'),
            onPressed: () =>
                setState(() => _showMoreStates = !_showMoreStates),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 44),
              foregroundColor: AppColors.serenLight,
            ),
            icon: Icon(
              _showMoreStates
                  ? Icons.expand_less_rounded
                  : Icons.expand_more_rounded,
              size: 18,
            ),
            label: Text(
              l10n.tr(_showMoreStates ? 'mw_less_states' : 'mw_more_states'),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),

        if (_showMoreStates) ...[
          const SizedBox(height: 4),
          ...extraStates.map((state) {
            final door = switch (state) {
              FeltStateType.anxious => _StarryNeedDoor.overwhelmedAnxious,
              FeltStateType.lonely => _StarryNeedDoor.heavyLonelyLow,
              _ => _StarryNeedDoor.quietComfort,
            };
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _starryNeedPill(
                buttonKey: Key('mw_felt_state_${state.name}'),
                icon: state.icon,
                label: l10n.tr(state.titleKey),
                onTap: () => _selectDoor(door, btc, feltState: state),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildBeat2FollowUp(
    BuildContext context,
    AppLocalizations l10n,
    BreakTheCycleProvider btc,
    SerenRelaxationProvider? seren,
    _Beat2Selection selection,
  ) {
    final journal = _tryRead<JournalProvider>(context, listen: false);
    final String spritePath;
    final String ackText;
    final String encText;

    if (selection.feltState != null) {
      ackText = l10n.tr(selection.feltState!.acknowledgementKey);
      encText = l10n.tr(selection.feltState!.encouragementKey);
    } else {
      ackText = l10n.tr('mw_ack_urge');
      encText = l10n.tr('mw_enc_urge');
    }

    switch (selection.door) {
      case _StarryNeedDoor.feelingUrge:
        spritePath = 'assets/mascots/sprites/seren/urge_wave_breath.png';
        break;
      case _StarryNeedDoor.heavyLonelyLow:
      case _StarryNeedDoor.quietComfort:
        spritePath = 'assets/mascots/sprites/seren/open_arms_welcome.png';
        break;
      case _StarryNeedDoor.overwhelmedAnxious:
      case _StarryNeedDoor.racingThoughts:
        spritePath = 'assets/mascots/sprites/seren/peace.png';
        break;
    }

    final actions = _buildBeat2Actions(
      context,
      l10n: l10n,
      btc: btc,
      seren: seren,
      journal: journal,
      door: selection.door,
    );

    return Column(
      key: const Key('mw_starry_beat_2'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('mw_beat2_back_btn'),
            onPressed: () => setState(() => _selection = null),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: AppColors.serenLight,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            icon: const Icon(Icons.arrow_back_rounded, size: 17),
            label: Text(
              l10n.tr('mw_starry_choose_else'),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        Center(
          child: _buildSerenHaloSprite(assetPath: spritePath, size: 96),
        ),
        const SizedBox(height: 8),
        Text(
          ackText,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 18,
            height: 1.35,
            fontWeight: FontWeight.w600,
            color: AppColors.serenNightTextPrimary,
          ),
        ),
        if (!_calmMode) ...[
          const SizedBox(height: 8),
          Text(
            encText,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppColors.serenNightTextSecondary,
            ),
          ),
        ],
        const SizedBox(height: 24),
        ...actions,
      ],
    );
  }

  List<Widget> _buildBeat2Actions(
    BuildContext context, {
    required AppLocalizations l10n,
    required BreakTheCycleProvider btc,
    required SerenRelaxationProvider? seren,
    required JournalProvider? journal,
    required _StarryNeedDoor door,
  }) {
    Widget openBreathe({bool primary = false}) => _starryToolActionPill(
          buttonKey: const Key('mw_action_breathe'),
          icon: Icons.air_rounded,
          label: l10n.tr('mw_action_breathe_seren'),
          isPrimary: primary,
          onTap: () => SerenBreathingScreen.open(context, btc: btc),
        );

    Widget openGrounding({bool primary = false}) => _starryToolActionPill(
          buttonKey: const Key('mw_action_grounding'),
          icon: Icons.filter_5_rounded,
          label: l10n.tr('mw_action_grounding_54321'),
          isPrimary: primary,
          onTap: () => SensoryGroundingSheet.show(context, btc: btc),
        );

    Widget openSounds({bool primary = false}) => _starryToolActionPill(
          buttonKey: const Key('mw_action_sounds'),
          icon: Icons.surround_sound_rounded,
          label: l10n.tr('mw_action_calm_sounds'),
          isPrimary: primary,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const SerenRelaxationScreen(),
            ),
          ),
        );

    Widget openSmallStep() => _starryToolActionPill(
          buttonKey: const Key('mw_action_small_step'),
          icon: Icons.directions_walk_rounded,
          label: l10n.tr('mw_action_one_small_step'),
          onTap: () => showSmallNextStepPickerSheet(context, btc: btc),
        );

    Widget openReset() => _starryToolActionPill(
          buttonKey: const Key('mw_action_reset'),
          icon: Icons.timer_outlined,
          label: l10n.tr('mw_action_emotional_reset'),
          onTap: () => EmotionalResetSheet.show(
            context,
            btc: btc,
            seren: seren,
          ),
        );

    Widget openComfortKit({bool primary = false}) => _starryToolActionPill(
          buttonKey: const Key('mw_action_comfort_kit'),
          icon: Icons.bookmarks_outlined,
          label: l10n.tr('mw_action_open_comfort_kit'),
          isPrimary: primary,
          onTap: () => showQuickComfortKitSheet(
            context,
            btc: btc,
            seren: seren,
            onOpenFullComfortKit: () =>
                _openComfortAndHabits(initialTabIndex: 0),
          ),
        );

    final List<Widget> list;
    switch (door) {
      case _StarryNeedDoor.overwhelmedAnxious:
        list = [
          openBreathe(primary: true),
          openGrounding(),
          openSounds(),
          openSmallStep(),
        ];
        break;
      case _StarryNeedDoor.racingThoughts:
        list = [
          _starryToolActionPill(
            buttonKey: const Key('mw_action_let_it_out'),
            icon: Icons.edit_note_rounded,
            label: l10n.tr('mw_action_let_it_out_dissolve'),
            isPrimary: true,
            onTap: () => EphemeralWritingSheet.show(
              context,
              btc: btc,
              initialMode: EphemeralWritingMode.letItOut,
            ),
          ),
          openGrounding(),
          openReset(),
          openSounds(),
        ];
        break;
      case _StarryNeedDoor.feelingUrge:
        list = [
          _starryToolActionPill(
            buttonKey: const Key('mw_immediate_urge_support_btn'),
            icon: Icons.waves_rounded,
            label: l10n.tr('mw_action_start_urge_surfing'),
            isPrimary: true,
            onTap: () => UrgeSurfingSheet.show(context, btc: btc),
          ),
          openBreathe(),
          _starryToolActionPill(
            buttonKey: const Key('mw_action_env_reset'),
            icon: Icons.meeting_room_outlined,
            label: l10n.tr('mw_action_env_reset'),
            onTap: () => showEnvironmentResetPickerSheet(context, btc: btc),
          ),
          _starryToolActionPill(
            buttonKey: const Key('mw_action_my_why'),
            icon: Icons.favorite_outline_rounded,
            label: l10n.tr('mw_action_read_my_why'),
            onTap: () => _handleReadMyWhy(btc),
          ),
        ];
        break;
      case _StarryNeedDoor.heavyLonelyLow:
        list = [
          openComfortKit(primary: true),
          _starryToolActionPill(
            buttonKey: const Key('mw_action_reach_out'),
            icon: Icons.person_outline_rounded,
            label: l10n.tr('mw_action_reach_out_someone'),
            onTap: () {
              if (btc.trustedContacts.isNotEmpty) {
                QuickReachOutSheet.show(
                  context,
                  btc: btc,
                  contact: btc.trustedContacts.first,
                );
              } else {
                CrisisSupportBridgeSheet.show(context, btc: btc);
              }
            },
          ),
          _starryToolActionPill(
            buttonKey: const Key('mw_action_pebble'),
            icon: Icons.auto_awesome_rounded,
            label: l10n.tr('mw_action_echo_pebble'),
            onTap: () => GratitudeJarScreen.push(context, autoShake: true),
          ),
          openBreathe(),
        ];
        break;
      case _StarryNeedDoor.quietComfort:
        list = [
          openSounds(primary: true),
          openBreathe(),
          openComfortKit(),
          openReset(),
        ];
        break;
    }

    return list
        .map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: item,
          ),
        )
        .toList();
  }

  Widget _starryNeedPill({
    required Key buttonKey,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: buttonKey,
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.serenNightGlass,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.serenLight),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.serenNightTextPrimary,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 19,
              color: AppColors.serenNightTextSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _starryToolActionPill({
    required Key buttonKey,
    required IconData icon,
    required String label,
    bool isPrimary = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: buttonKey,
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isPrimary
              ? AppColors.seren.withValues(alpha: 0.36)
              : AppColors.serenNightGlass,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isPrimary
                  ? AppColors.serenNightTextPrimary
                  : AppColors.serenLight,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.serenNightTextPrimary,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 19,
              color: AppColors.serenNightTextSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPinnedCrisisFooter(
    BuildContext context,
    AppLocalizations l10n,
    BreakTheCycleProvider btc,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: InkWell(
        key: const Key('mw_l4_open_crisis_bridge_btn'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => CrisisSupportBridgeSheet.show(context, btc: btc),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.serenNightGlassSoft,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.health_and_safety_outlined,
                size: 18,
                color: AppColors.rooLight,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.tr('mw_starry_reach_out_crisis'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.serenNightTextPrimary,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.serenNightTextSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StarSpec {
  final double nx;
  final double ny;
  final double radius;
  final double phaseOffset;
  final bool isLavender;

  const _StarSpec(
    this.nx,
    this.ny,
    this.radius,
    this.phaseOffset,
    this.isLavender,
  );
}

class _StarryNightSkyPainter extends CustomPainter {
  final double phase;
  final bool calmDim;

  _StarryNightSkyPainter({
    required this.phase,
    required this.calmDim,
  });

  static final List<_StarSpec> _stars = List<_StarSpec>.generate(42, (i) {
    final rng = math.Random(20261206 + i * 37);
    return _StarSpec(
      0.04 + rng.nextDouble() * 0.92,
      0.03 + rng.nextDouble() * 0.62,
      0.8 + rng.nextDouble() * 1.4,
      rng.nextDouble() * math.pi * 2,
      i % 4 == 0,
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Soft muted periwinkle nebula glow behind Seren
    final nebulaCenter = Offset(size.width * 0.5, size.height * 0.24);
    final nebulaRadius = math.max(size.width * 0.55, 180.0);
    final nebulaPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.seren.withValues(alpha: calmDim ? 0.08 : 0.13),
          AppColors.seren.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(center: nebulaCenter, radius: nebulaRadius),
      );
    canvas.drawCircle(nebulaCenter, nebulaRadius, nebulaPaint);

    final starPaint = Paint()..style = PaintingStyle.fill;
    final theta = phase * math.pi * 2;
    final dimFactor = calmDim ? 0.5 : 1.0;

    for (final star in _stars) {
      final twinkle =
          0.35 + 0.65 * (0.5 + 0.5 * math.sin(theta + star.phaseOffset));
      final driftX = math.sin(theta * 0.5 + star.phaseOffset) * 1.8;
      final driftY = math.cos(theta * 0.5 + star.phaseOffset) * 1.2;
      final baseColor = star.isLavender
          ? AppColors.serenLight
          : AppColors.serenNightTextPrimary;
      starPaint.color = baseColor.withValues(
        alpha: (twinkle * 0.55 * dimFactor).clamp(0.08, 0.65),
      );

      canvas.drawCircle(
        Offset(star.nx * size.width + driftX, star.ny * size.height + driftY),
        star.radius,
        starPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarryNightSkyPainter oldDelegate) {
    return oldDelegate.phase != phase || oldDelegate.calmDim != calmDim;
  }
}
