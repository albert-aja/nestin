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
import '../../widgets/category_badge.dart';
import '../challenges/challenge_modal_dialog.dart';

class ActiveAlarmScreen extends StatefulWidget {
  final Alarm alarm;

  const ActiveAlarmScreen({super.key, required this.alarm});

  @override
  State<ActiveAlarmScreen> createState() => _ActiveAlarmScreenState();
}

class _ActiveAlarmScreenState extends State<ActiveAlarmScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Timer _clockTimer;
  DateTime _now = DateTime.now();
  late SerenAwakeningHandoffMode _selectedHandoffMode;

  @override
  void initState() {
    super.initState();
    WidgetSyncService.instance.setAlarmLockScreenMode(true);
    _selectedHandoffMode = widget.alarm.serenAwakeningHandoff;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _now = DateTime.now();
        });
      }
    });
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
    WidgetSyncService.instance.setAlarmLockScreenMode(false);
    _pulseController.dispose();
    _clockTimer.cancel();
    super.dispose();
  }

  Future<void> _performDismiss(
    BuildContext context,
    AlarmProvider alarmProvider,
  ) async {
    unawaited(WidgetSyncService.instance.setAlarmLockScreenMode(false));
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
      overrideHandoffMode: _selectedHandoffMode,
    );
  }

  void _performSnooze(AlarmProvider alarmProvider) {
    WidgetSyncService.instance.setAlarmLockScreenMode(false);
    alarmProvider.snoozeAlarm(widget.alarm.id);
  }

  void _openChallenge(
    BuildContext context,
    AlarmProvider alarmProvider,
    SettingsProvider settingsProvider, {
    required bool canSnooze,
  }) {
    final challenge =
        widget.alarm.effectiveChallenge(settingsProvider.globalChallengeProfile);

    showDialog<void>(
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
  }

  IconData _handoffIcon(SerenAwakeningHandoffMode mode) {
    return switch (mode) {
      SerenAwakeningHandoffMode.none => Icons.alarm_off_rounded,
      SerenAwakeningHandoffMode.peacefulMorningSoundscape =>
        Icons.music_note_rounded,
      SerenAwakeningHandoffMode.gentleMorningBreath => Icons.air_rounded,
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

    return Theme(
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
                  children: [
                    // Subtle, non-strobing ambient terracotta radial glow
                    Positioned(
                      top: constraints.maxHeight * 0.12,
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
                                  AppColors.roo.withValues(alpha: 0.05),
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
                        vertical: 20,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight - 40)
                              .clamp(0.0, double.infinity),
                        ),
                        child: IntrinsicHeight(
                          child: Column(
                            children: [
                              CategoryBadge(category: widget.alarm.category),
                              const SizedBox(height: 10),
                              Text(
                                dateString,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w400,
                                  color: AppColors.darkTextSecondary,
                                ),
                              ),
                              const Spacer(),

                              // Un-haloed Roo companion with gentle breathing motion
                              AnimatedBuilder(
                                animation: _pulseController,
                                builder: (_, child) {
                                  final t = Curves.easeInOutSine
                                      .transform(_pulseController.value);
                                  final scale = disableAnimations
                                      ? 1.0
                                      : (1.0 + (t * 0.038));
                                  return Transform.scale(
                                    scale: scale,
                                    child: child,
                                  );
                                },
                                child: SizedBox(
                                  key: const Key('active_alarm_roo_sprite'),
                                  width: 112,
                                  height: 112,
                                  child: Image.asset(
                                    'assets/mascots/sprites/roo/alarm.png',
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => Container(
                                      decoration: BoxDecoration(
                                        color: AppColors.rooLight
                                            .withValues(alpha: 0.14),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.alarm_rounded,
                                        size: 48,
                                        color: AppColors.rooLight,
                                      ),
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
                                      key: const Key('active_alarm_clock_text'),
                                      style: const TextStyle(
                                        fontSize: 60,
                                        height: 1.05,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -1.5,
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
                                          fontSize: 20,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.rooLight,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Alarm Label & Optional Description
                              Text(
                                widget.alarm.title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.darkTextPrimary,
                                ),
                              ),
                              if (widget.alarm.description.isNotEmpty) ...[
                                const SizedBox(height: 5),
                                Text(
                                  widget.alarm.description,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: AppColors.darkTextSecondary,
                                  ),
                                ),
                              ],

                              // Muted-periwinkle caption pill when Seren awakening handoff is active
                              if (_selectedHandoffMode !=
                                  SerenAwakeningHandoffMode.none) ...[
                                const SizedBox(height: 10),
                                Container(
                                  key: const Key(
                                    'active_alarm_seren_caption_pill',
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.serenLight
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.spa_outlined,
                                        size: 13,
                                        color: AppColors.serenLight,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          l10n.tr(
                                            'roo_p5_seren_follows_pill',
                                            {
                                              'mode': l10n.tr(
                                                _selectedHandoffMode.labelKey,
                                              ),
                                            },
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.darkTextPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              if (widget.alarm.snoozeCount > 0) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.darkCard,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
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
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.twillLight,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],

                              const Spacer(),
                              const SizedBox(height: 16),

                              // Borderless Seren Peaceful Awakening Handoff Selector
                              Container(
                                key: const ValueKey(
                                  'active_alarm_seren_handoff_selector',
                                ),
                                margin: const EdgeInsets.only(bottom: 14),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.darkCard,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.wb_twilight_rounded,
                                          size: 15,
                                          color: AppColors.serenLight,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            l10n.tr(
                                              'alarm_handoff_active_banner',
                                            ),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.darkTextPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Row(
                                        children: [
                                          for (final mode
                                              in SerenAwakeningHandoffMode
                                                  .values)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                right: 8,
                                              ),
                                              child: ChoiceChip(
                                                key: ValueKey(
                                                  'active_alarm_handoff_chip_${mode.name}',
                                                ),
                                                selected:
                                                    _selectedHandoffMode ==
                                                        mode,
                                                showCheckmark: false,
                                                avatar: Icon(
                                                  _handoffIcon(mode),
                                                  size: 14,
                                                  color: _selectedHandoffMode ==
                                                          mode
                                                      ? AppColors
                                                          .darkTextPrimary
                                                      : AppColors.serenLight,
                                                ),
                                                label: Text(
                                                  l10n.tr(mode.labelKey),
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight:
                                                        _selectedHandoffMode ==
                                                                mode
                                                            ? FontWeight.w600
                                                            : FontWeight.w400,
                                                    color:
                                                        _selectedHandoffMode ==
                                                                mode
                                                            ? AppColors
                                                                .darkTextPrimary
                                                            : AppColors
                                                                .darkTextSecondary,
                                                  ),
                                                ),
                                                backgroundColor:
                                                    AppColors.darkRecessed,
                                                selectedColor: AppColors
                                                    .serenLight
                                                    .withValues(alpha: 0.24),
                                                side: BorderSide.none,
                                                shape: const StadiumBorder(),
                                                onSelected: (_) {
                                                  HapticFeedback
                                                      .selectionClick();
                                                  setState(() {
                                                    _selectedHandoffMode = mode;
                                                  });
                                                },
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Primary Sleepy-Thumb Dismiss Pill (58dp, 999dp radius, Muted Terracotta)
                              if (hasChallenge)
                                SizedBox(
                                  width: double.infinity,
                                  height: 58,
                                  child: FilledButton.icon(
                                    key: const ValueKey(
                                      'btn_active_alarm_solve_challenge',
                                    ),
                                    onPressed: () => _openChallenge(
                                      innerContext,
                                      alarmProvider,
                                      settingsProvider,
                                      canSnooze: canSnooze,
                                    ),
                                    icon: const Icon(
                                      Icons.psychology_rounded,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                    label: Text(
                                      l10n.tr('roo_p5_solve_to_dismiss', {
                                        'type': challenge.typeLabel,
                                      }),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.roo,
                                      foregroundColor: Colors.white,
                                      shape: const StadiumBorder(),
                                      elevation: 0,
                                    ),
                                  ),
                                )
                              else
                                SizedBox(
                                  width: double.infinity,
                                  height: 58,
                                  child: FilledButton.icon(
                                    key: const ValueKey(
                                      'btn_active_alarm_dismiss',
                                    ),
                                    onPressed: () {
                                      _performDismiss(
                                        innerContext,
                                        alarmProvider,
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.alarm_off_rounded,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                    label: Text(
                                      l10n.tr('roo_p5_dismiss_alarm'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.roo,
                                      foregroundColor: Colors.white,
                                      shape: const StadiumBorder(),
                                      elevation: 0,
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 12),

                              // Secondary Snooze Pill (#222120 warm charcoal surface, 999dp radius)
                              SizedBox(
                                width: double.infinity,
                                height: 52,
                                child: FilledButton.icon(
                                  key: const ValueKey(
                                    'btn_active_alarm_snooze',
                                  ),
                                  onPressed: canSnooze
                                      ? () => _performSnooze(alarmProvider)
                                      : null,
                                  icon: Icon(
                                    Icons.snooze_rounded,
                                    size: 19,
                                    color: canSnooze
                                        ? AppColors.darkTextPrimary
                                        : AppColors.darkTextMuted,
                                  ),
                                  label: Text(
                                    canSnooze
                                        ? l10n.tr(
                                            'snooze_for_x_mins',
                                            {
                                              'mins':
                                                  widget.alarm.nextSnoozeMinutes,
                                            },
                                          )
                                        : l10n.tr('snooze_limit_reached'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w500,
                                      color: canSnooze
                                          ? AppColors.darkTextPrimary
                                          : AppColors.darkTextMuted,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.darkCard,
                                    disabledBackgroundColor: AppColors
                                        .darkRecessed
                                        .withValues(alpha: 0.7),
                                    foregroundColor: AppColors.darkTextPrimary,
                                    shape: const StadiumBorder(),
                                    elevation: 0,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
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
    );
  }
}
