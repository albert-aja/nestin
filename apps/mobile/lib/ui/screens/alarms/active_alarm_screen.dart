import 'dart:async';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/alarm.dart';
import '../../../data/services/widget_sync_service.dart';
import '../../../providers/alarm_provider.dart';
import '../../../providers/seren_relaxation_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../widgets/roo_bedside_gesture_orb.dart';
import '../challenges/challenge_modal_dialog.dart';

class ActiveAlarmScreen extends StatefulWidget {
  final Alarm alarm;
  final bool autoOpenChallenge;

  const ActiveAlarmScreen({
    super.key,
    required this.alarm,
    this.autoOpenChallenge = false,
  });

  @override
  State<ActiveAlarmScreen> createState() => _ActiveAlarmScreenState();
}

class _ActiveAlarmScreenState extends State<ActiveAlarmScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Timer _clockTimer;
  DateTime _now = DateTime.now();
  bool _challengeDialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetSyncService.instance.setAlarmLockScreenMode(true);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    );

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _now = DateTime.now();
        });
      }
    });

    if (widget.autoOpenChallenge) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _maybeAutoOpenChallenge();
      });
    }
  }

  @override
  void didUpdateWidget(covariant ActiveAlarmScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoOpenChallenge && !oldWidget.autoOpenChallenge) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _maybeAutoOpenChallenge();
      });
    }
  }

  void _maybeAutoOpenChallenge() {
    if (_challengeDialogOpen || !mounted) return;
    final alarmProvider = Provider.of<AlarmProvider>(context, listen: false);
    final settingsProvider =
        Provider.of<SettingsProvider>(context, listen: false);
    alarmProvider.clearPendingForceChallengeModal();
    final canSnooze = widget.alarm.maxSnoozeCount == 0 ||
        widget.alarm.snoozeCount < widget.alarm.maxSnoozeCount;
    final challenge =
        widget.alarm.effectiveChallenge(settingsProvider.globalChallengeProfile);
    if (challenge.isEnabled) {
      _openChallenge(
        context,
        alarmProvider,
        settingsProvider,
        canSnooze: canSnooze,
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      if (_pulseController.isAnimating) {
        _pulseController.stop(canceled: false);
      }
      _pulseController.value = 0.0;
    } else if (!_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    // Clear lock-screen flag on unmount, but NEVER stop audio or clear
    // ringingAlarm here — only explicit dismissAlarm / snoozeAlarm may stop audio.
    WidgetSyncService.instance.setAlarmLockScreenMode(false);
    _pulseController.dispose();
    _clockTimer.cancel();
    super.dispose();
  }

  Future<void> _performDismiss(
    BuildContext context,
    AlarmProvider alarmProvider,
  ) async {
    SerenRelaxationProvider? serenProvider;
    try {
      serenProvider = Provider.of<SerenRelaxationProvider>(
        context,
        listen: false,
      );
    } catch (_) {}
    await alarmProvider.dismissAlarm(
      widget.alarm.id,
      serenRelaxationProvider: serenProvider,
    );
  }

  void _performSnooze(AlarmProvider alarmProvider) {
    alarmProvider.snoozeAlarm(widget.alarm.id);
  }

  Future<void> _openChallenge(
    BuildContext context,
    AlarmProvider alarmProvider,
    SettingsProvider settingsProvider, {
    required bool canSnooze,
  }) async {
    if (_challengeDialogOpen) return;
    final challenge =
        widget.alarm.effectiveChallenge(settingsProvider.globalChallengeProfile);

    _challengeDialogOpen = true;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Theme(
        data: AppTheme.darkTheme,
        child: ChallengeModalDialog(
          challenge: challenge,
          onDismissAlarm: () {
            _performDismiss(context, alarmProvider);
          },
          onSnooze: canSnooze ? () => _performSnooze(alarmProvider) : null,
        ),
      ),
    );
    _challengeDialogOpen = false;
  }

  String _serenFollowsCopy(
    AppLocalizations l10n,
    SerenAwakeningHandoffMode mode,
  ) {
    return switch (mode) {
      SerenAwakeningHandoffMode.peacefulMorningSoundscape =>
        l10n.tr('roo_seren_soundscape_follows'),
      SerenAwakeningHandoffMode.gentleMorningBreath =>
        l10n.tr('roo_seren_breath_follows'),
      SerenAwakeningHandoffMode.none => '',
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final alarmProvider = Provider.of<AlarmProvider>(context, listen: false);
    final settingsProvider =
        Provider.of<SettingsProvider>(context, listen: false);
    final challenge =
        widget.alarm.effectiveChallenge(settingsProvider.globalChallengeProfile);
    final hasChallenge = challenge.isEnabled;
    final canSnooze = widget.alarm.maxSnoozeCount == 0 ||
        widget.alarm.snoozeCount < widget.alarm.maxSnoozeCount;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final use24Hour = settingsProvider.use24Hour;
    final timeString = use24Hour
        ? DateFormat('HH:mm').format(_now)
        : DateFormat('hh:mm').format(_now);
    final periodString = use24Hour ? null : DateFormat('a').format(_now);
    final dateString = l10n.formatDate(_now, 'EEEE, MMMM d');

    final handoffMode = widget.alarm.serenAwakeningHandoff;
    final nextSnoozeMins = widget.alarm.nextSnoozeMinutes;
    final snoozeCue = l10n.tr('roo_notif_snooze_xm', {'mins': nextSnoozeMins});
    final upCaption = hasChallenge
        ? l10n.tr('roo_orb_slide_up_solve')
        : l10n.tr('roo_orb_slide_up_dismiss');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {},
      child: Theme(
        data: AppTheme.darkTheme,
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            key: const Key('active_alarm_screen'),
            backgroundColor: AppColors.bedsideBg,
            body: SafeArea(
              child: LayoutBuilder(
                builder: (innerContext, constraints) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      // Subtle, non-strobing ambient coral radial glow
                      Positioned(
                        top: constraints.maxHeight * 0.14,
                        left: 0,
                        right: 0,
                        child: IgnorePointer(
                          child: Center(
                            child: Container(
                              width: 280,
                              height: 280,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    AppColors.rooLight.withValues(alpha: 0.14),
                                    AppColors.roo.withValues(alpha: 0.04),
                                    Colors.transparent,
                                  ],
                                  stops: const [0.0, 0.55, 1.0],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 24,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (constraints.maxHeight - 48)
                                .clamp(0.0, double.infinity),
                          ),
                          child: IntrinsicHeight(
                            child: Column(
                              children: [
                                Text(
                                  dateString,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    color: AppColors.darkTextSecondary,
                                  ),
                                ),
                                if (handoffMode !=
                                    SerenAwakeningHandoffMode.none) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    _serenFollowsCopy(l10n, handoffMode),
                                    key: const Key(
                                      'active_alarm_seren_caption_pill',
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.serenLight,
                                    ),
                                  ),
                                ],
                                const Spacer(flex: 2),

                                // Roo companion with gentle breathing motion
                                AnimatedBuilder(
                                  animation: _pulseController,
                                  builder: (_, child) {
                                    final t = Curves.easeInOutSine
                                        .transform(_pulseController.value);
                                    final scale = disableAnimations
                                        ? 1.0
                                        : (1.0 + (t * 0.032));
                                    return Transform.scale(
                                      scale: scale,
                                      child: child,
                                    );
                                  },
                                  child: SizedBox(
                                    key: const Key('active_alarm_roo_sprite'),
                                    width: 96,
                                    height: 96,
                                    child: Image.asset(
                                      'assets/mascots/sprites/roo/alarm.png',
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.alarm_rounded,
                                        size: 46,
                                        color: AppColors.rooLight,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),

                                // Centered Tabular Bedside Clock (60sp)
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        timeString,
                                        key: const Key(
                                          'active_alarm_clock_text',
                                        ),
                                        style: const TextStyle(
                                          fontSize: 60,
                                          height: 1.04,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: -1.8,
                                          color: AppColors.darkTextPrimary,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      if (periodString != null) ...[
                                        const SizedBox(width: 8),
                                        Text(
                                          periodString,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.darkTextSecondary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),

                                Text(
                                  widget.alarm.title,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.darkTextPrimary,
                                  ),
                                ),
                                if (widget.alarm.description.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.alarm.description,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.darkTextSecondary,
                                    ),
                                  ),
                                ],
                                if (widget.alarm.snoozeCount > 0) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    widget.alarm.maxSnoozeCount > 0
                                        ? l10n.tr('roo_p5_snooze_progress', {
                                            'current': widget.alarm.snoozeCount,
                                            'max': widget.alarm.maxSnoozeCount,
                                          })
                                        : l10n.tr('roo_p5_snooze_count_only', {
                                            'current': widget.alarm.snoozeCount,
                                          }),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w400,
                                      color: AppColors.darkTextMuted,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],

                                const Spacer(flex: 3),

                                // Centered Tactile Coral Gesture Orb
                                RooBedsideGestureOrb(
                                  orbKey: const Key('active_alarm_gesture_orb'),
                                  fallbackPrimaryKey: const Key(
                                    'active_alarm_dismiss_fallback_btn',
                                  ),
                                  fallbackSecondaryKey: const Key(
                                    'active_alarm_snooze_fallback_btn',
                                  ),
                                  orbIcon: hasChallenge
                                      ? Icons.lock_open_rounded
                                      : Icons.keyboard_arrow_up_rounded,
                                  upCaption: upCaption,
                                  horizontalCueLabel:
                                      canSnooze ? snoozeCue : null,
                                  onSlideUp: () {
                                    if (hasChallenge) {
                                      _openChallenge(
                                        innerContext,
                                        alarmProvider,
                                        settingsProvider,
                                        canSnooze: canSnooze,
                                      );
                                    } else {
                                      _performDismiss(
                                        innerContext,
                                        alarmProvider,
                                      );
                                    }
                                  },
                                  onSlideHorizontal: canSnooze
                                      ? () => _performSnooze(alarmProvider)
                                      : null,
                                ),
                                const SizedBox(height: 12),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
