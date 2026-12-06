import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/seren_relaxation_models.dart';
import '../../../providers/break_the_cycle_provider.dart';
import '../../../providers/health_wellness_provider.dart';
import '../../../providers/seren_relaxation_provider.dart';
import '../../../providers/timer_provider.dart';
import '../nest/bird_house_shared.dart';

/// Unified Full-Canvas Seren Breathing Studio.
///
/// Consolidates breathing from Seren's House, Mental Wellness Support,
/// Relax & Unwind, and Health Sanctuary into one calm open-canvas experience.
class SerenBreathingScreen extends StatefulWidget {
  final String? initialSessionId;
  final int? initialDurationMinutes;
  final bool autoStart;
  final BreakTheCycleProvider? btc;

  const SerenBreathingScreen({
    super.key,
    this.initialSessionId,
    this.initialDurationMinutes,
    this.autoStart = false,
    this.btc,
  });

  static Future<void> open(
    BuildContext context, {
    String? initialSessionId,
    int? initialDurationMinutes,
    bool autoStart = false,
    BreakTheCycleProvider? btc,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SerenBreathingScreen(
          initialSessionId: initialSessionId,
          initialDurationMinutes: initialDurationMinutes,
          autoStart: autoStart,
          btc: btc,
        ),
      ),
    );
  }

  @override
  State<SerenBreathingScreen> createState() => _SerenBreathingScreenState();
}

class _SerenBreathingScreenState extends State<SerenBreathingScreen> {
  late GuidedRelaxationSession _session;
  late int _durationMinutes;
  bool _isRunning = false;
  bool _isPaused = false;
  bool _voiceGuidance = false;
  int _elapsedSeconds = 0;
  int _phaseIndex = 0;
  int _phaseSecondsRemaining = 5;
  int _completedCycles = 0;
  bool _hasLoggedMindfulMinutes = false;
  Timer? _timer;
  SerenRelaxationProvider? _serenProvider;
  final Object _overlayExclusionToken = Object();
  TimerProvider? _timerProvider;

  @override
  void initState() {
    super.initState();
    _session = _resolveInitialSession(widget.initialSessionId);
    _durationMinutes =
        (widget.initialDurationMinutes ?? _session.defaultDurationMinutes)
            .clamp(1, 30);
    _phaseSecondsRemaining = _session.breathingSteps.isNotEmpty
        ? _session.breathingSteps.first.seconds
        : 4;
    if (widget.autoStart) {
      _isRunning = true;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _serenProvider = tryReadProvider<SerenRelaxationProvider>(context);
      _timerProvider = tryReadProvider<TimerProvider>(context);
      _timerProvider?.registerOverlayExclusion(_overlayExclusionToken);
      if (_serenProvider != null) {
        setState(() {
          _voiceGuidance = _serenProvider!.guidedNarrationEnabled;
        });
      }
      if (widget.autoStart) {
        _startSession();
      }
    });
  }

  GuidedRelaxationSession _resolveInitialSession(String? id) {
    final sessions = SerenRelaxationCatalog.guidedSessions;
    if (id == null || id.isEmpty) return sessions.first;
    final normalized = id == 'breath_coherent' ? 'breath_slow' : id;
    return sessions.firstWhere(
      (s) => s.id == normalized,
      orElse: () => sessions.first,
    );
  }

  @override
  void dispose() {
    _timerProvider?.unregisterOverlayExclusion(_overlayExclusionToken);
    _timer?.cancel();
    if (_voiceGuidance) {
      _serenProvider?.ttsService.stop();
    }
    super.dispose();
  }

  BreathingPhaseStep? get _currentStep {
    if (_session.breathingSteps.isEmpty) return null;
    return _session.breathingSteps[_phaseIndex % _session.breathingSteps.length];
  }

  int get _remainingTotalSeconds {
    final total = _durationMinutes * 60;
    return (total - _elapsedSeconds).clamp(0, total);
  }

  String _formatMmSs(int totalSeconds) {
    final mins = totalSeconds ~/ 60;
    final secs = totalSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  List<int> get _durationOptions {
    final base = <int>[
      if (widget.initialDurationMinutes == 1 || _durationMinutes == 1) 1,
      2,
      3,
      5,
      8,
      10,
    ];
    return base.toSet().toList()..sort();
  }

  void _startSession() {
    _timer?.cancel();
    try {
      HapticFeedback.selectionClick();
    } catch (_) {}
    setState(() {
      _isRunning = true;
      _isPaused = false;
      _hasLoggedMindfulMinutes = false;
      _elapsedSeconds = 0;
      _phaseIndex = 0;
      _completedCycles = 0;
      _phaseSecondsRemaining = _session.breathingSteps.isNotEmpty
          ? _session.breathingSteps.first.seconds
          : 4;
    });
    _speakIfEnabled();
    _startTickTimer();
  }

  void _startTickTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _tickOneSecond();
    });
  }

  void _tickOneSecond() {
    if (!_isRunning || _isPaused) return;
    final nextElapsed = _elapsedSeconds + 1;
    final total = _durationMinutes * 60;

    if (nextElapsed >= total) {
      setState(() {
        _elapsedSeconds = total;
      });
      _endSession(popAfter: false);
      return;
    }

    var nextPhaseIndex = _phaseIndex;
    var nextPhaseRemaining = _phaseSecondsRemaining;
    var nextCycles = _completedCycles;

    if (nextPhaseRemaining > 1) {
      nextPhaseRemaining--;
    } else if (_session.breathingSteps.isNotEmpty) {
      nextPhaseIndex = (_phaseIndex + 1) % _session.breathingSteps.length;
      if (nextPhaseIndex == 0) {
        nextCycles++;
      }
      nextPhaseRemaining = _session.breathingSteps[nextPhaseIndex].seconds;
      try {
        HapticFeedback.selectionClick();
      } catch (_) {}
    }

    setState(() {
      _elapsedSeconds = nextElapsed;
      _phaseIndex = nextPhaseIndex;
      _phaseSecondsRemaining = nextPhaseRemaining;
      _completedCycles = nextCycles;
    });
  }

  void _togglePlayPause() {
    if (!_isRunning) {
      _startSession();
      return;
    }
    if (_isPaused) {
      setState(() => _isPaused = false);
      if (_voiceGuidance) {
        _serenProvider?.ttsService.resume();
      }
      _startTickTimer();
    } else {
      _timer?.cancel();
      setState(() => _isPaused = true);
      if (_voiceGuidance) {
        _serenProvider?.ttsService.pause();
      }
    }
  }

  Future<void> _endSession({bool popAfter = false}) async {
    _timer?.cancel();
    _timer = null;
    final health = tryReadProvider<HealthWellnessProvider>(context);
    if (_voiceGuidance) {
      await _serenProvider?.ttsService.stop();
    }

    final elapsed = _elapsedSeconds;
    if (!_hasLoggedMindfulMinutes && elapsed >= 60) {
      _hasLoggedMindfulMinutes = true;
      final minutes = math.max(1, elapsed ~/ 60);
      await health?.addMindfulMinutes(minutes);
    }
    if (elapsed > 0 && widget.btc != null) {
      await widget.btc!.recordBreathingBreakCompleted();
    }

    if (!mounted) return;
    setState(() {
      _isRunning = false;
      _isPaused = false;
      _elapsedSeconds = 0;
      _phaseIndex = 0;
      _phaseSecondsRemaining = _session.breathingSteps.isNotEmpty
          ? _session.breathingSteps.first.seconds
          : 4;
    });

    if (popAfter && mounted) {
      Navigator.of(context).maybePop();
    }
  }

  void _speakIfEnabled() {
    if (!_voiceGuidance) return;
    final seren = _serenProvider;
    if (seren == null || _session.localizedPrompts.isEmpty) return;
    seren.ttsService.speakParagraphs(
      _session.localizedPrompts,
      rate: seren.ttsSpeechRate,
      volume: seren.narrationVolume,
      languageCode: seren.ttsLanguageCode,
    );
  }

  void _selectSession(GuidedRelaxationSession next) {
    _timer?.cancel();
    if (_voiceGuidance) {
      _serenProvider?.ttsService.stop();
    }
    setState(() {
      _session = next;
      _isRunning = false;
      _isPaused = false;
      _elapsedSeconds = 0;
      _phaseIndex = 0;
      _completedCycles = 0;
      _phaseSecondsRemaining = next.breathingSteps.isNotEmpty
          ? next.breathingSteps.first.seconds
          : 4;
    });
  }

  void _selectDuration(int minutes) {
    setState(() {
      _durationMinutes = minutes;
      if (_elapsedSeconds >= _durationMinutes * 60) {
        _elapsedSeconds = 0;
      }
    });
  }

  Future<void> _showPresetPicker(BuildContext context) async {
    final l10n = context.l10n;
    final serenAccent = AppColors.serenAdaptive(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.72,
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          decoration: BoxDecoration(
            color: AppColors.sheetSurface(ctx),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppColors.scrimHandle(ctx),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                l10n.tr('seren_breathing_choose_preset'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary(ctx),
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: SerenRelaxationCatalog.guidedSessions.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    thickness: 0.5,
                    color: AppColors.divider(ctx),
                  ),
                  itemBuilder: (_, idx) {
                    final item = SerenRelaxationCatalog.guidedSessions[idx];
                    final selected = item.id == _session.id;
                    return InkWell(
                      key: Key('seren_breathing_preset_${item.id}'),
                      onTap: () {
                        _selectSession(item);
                        Navigator.of(ctx).pop();
                      },
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 56),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              Icon(
                                item.icon,
                                size: 20,
                                color: selected
                                    ? serenAccent
                                    : AppColors.textSecondary(ctx),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary(ctx),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.subtitle,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary(ctx),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (selected)
                                Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: serenAccent,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final serenWatch = tryWatchProvider<SerenRelaxationProvider>(context);
    final serenAccent = AppColors.serenAdaptive(context);
    final sageAccent = AppColors.sageAdaptive(context);
    final isDark = AppColors.isDark(context);
    final reducedMotion = (serenWatch?.lowMotionVisuals ?? false) ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    final step = _currentStep;
    final totalSec = _durationMinutes * 60;
    final sessionProgress =
        totalSec > 0 ? (_elapsedSeconds / totalSec).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      key: const Key('seren_breathing_screen'),
      backgroundColor: AppColors.openCanvas(context),
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.1),
                    radius: 0.95,
                    colors: [
                      serenAccent.withValues(alpha: 0.12),
                      sageAccent.withValues(alpha: 0.05),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Bar: Back + Preset Switcher Pill
                  Row(
                    children: [
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: IconButton(
                          key: const Key('seren_breathing_back_btn'),
                          tooltip: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          onPressed: () => _endSession(popAfter: true),
                          icon: Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Center(
                          child: InkWell(
                            key: const Key('seren_breathing_preset_pill'),
                            onTap: () => _showPresetPicker(context),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.heroWashForAccent(
                                  context,
                                  AppColors.seren,
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _session.icon,
                                    size: 16,
                                    color: serenAccent,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      _session.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary(context),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 18,
                                    color: AppColors.textSecondary(context),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Duration Selector Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _durationOptions.map((mins) {
                        final selected = _durationMinutes == mins;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InkWell(
                            key: Key('seren_breathing_duration_$mins'),
                            onTap: () => _selectDuration(mins),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? serenAccent
                                    : AppColors.recessedSurface(context),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$mins${l10n.tr('seren_unit_min').substring(0, 1)}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: selected
                                      ? Colors.white
                                      : AppColors.textPrimary(context),
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  // Center Hero Breathing Ring
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _session.subtitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary(context),
                              ),
                            ),
                            const SizedBox(height: 24),
                            _buildHeroRing(
                              context,
                              serenAccent: serenAccent,
                              sageAccent: sageAccent,
                              isDark: isDark,
                              reducedMotion: reducedMotion,
                              step: step,
                              sessionProgress: sessionProgress,
                            ),
                            const SizedBox(height: 24),
                            Text(
                              _isRunning && step != null
                                  ? step.label
                                  : l10n.tr('seren_breathing_phase_ready'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _formatMmSs(_remainingTotalSeconds),
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary(context),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Voice Guidance Toggle
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.record_voice_over_outlined,
                        size: 17,
                        color: AppColors.textSecondary(context),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          l10n.tr('seren_breathing_voice_cue'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Switch(
                        key: const Key('seren_breathing_voice_switch'),
                        value: _voiceGuidance,
                        activeThumbColor: Colors.white,
                        activeTrackColor: serenAccent,
                        onChanged: (val) {
                          setState(() => _voiceGuidance = val);
                          _serenProvider?.setGuidedNarrationEnabled(val);
                          if (!val) {
                            _serenProvider?.ttsService.stop();
                          } else if (_isRunning && !_isPaused) {
                            _speakIfEnabled();
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Bottom Controls
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          key: const Key('seren_breathing_play_pause_btn'),
                          onPressed: _togglePlayPause,
                          style: FilledButton.styleFrom(
                            backgroundColor: serenAccent,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(48, 52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          icon: Icon(
                            (_isRunning && !_isPaused)
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 20,
                          ),
                          label: Text(
                            _isRunning
                                ? (_isPaused
                                    ? l10n.tr('seren_action_resume')
                                    : l10n.tr('seren_action_pause'))
                                : l10n.tr('seren_action_begin_session'),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      if (_isRunning || _elapsedSeconds > 0) ...[
                        const SizedBox(width: 10),
                        FilledButton.tonalIcon(
                          key: const Key('seren_breathing_end_btn'),
                          onPressed: () => _endSession(popAfter: false),
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                serenAccent.withValues(alpha: 0.14),
                            foregroundColor: AppColors.textPrimary(context),
                            minimumSize: const Size(48, 52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          icon: const Icon(Icons.stop_rounded, size: 18),
                          label: Text(
                            l10n.tr('seren_action_end_session'),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.tr('seren_prompt_stop_if_uncomfortable'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary(context),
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

  Widget _buildHeroRing(
    BuildContext context, {
    required Color serenAccent,
    required Color sageAccent,
    required bool isDark,
    required bool reducedMotion,
    required BreathingPhaseStep? step,
    required double sessionProgress,
  }) {
    final targetScale =
        (_isRunning && !_isPaused && step != null) ? step.targetScale : 1.0;
    final phaseDuration = Duration(
      seconds: (step?.seconds ?? 4).clamp(1, 10),
    );

    final innerContent = Container(
      width: 176,
      height: 176,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            serenAccent.withValues(alpha: isDark ? 0.28 : 0.20),
            sageAccent.withValues(alpha: isDark ? 0.10 : 0.08),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isRunning && step != null)
              Text(
                '$_phaseSecondsRemaining',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary(context),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              )
            else
              SizedBox(
                width: 68,
                height: 68,
                child: Image.asset(
                  'assets/mascots/sprites/seren/peace.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Icon(
                    Icons.spa_rounded,
                    size: 40,
                    color: serenAccent,
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (reducedMotion) {
      return SizedBox(
        key: const Key('seren_breathing_static_arc'),
        width: 210,
        height: 210,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 196,
              height: 196,
              child: CircularProgressIndicator(
                value: _isRunning ? sessionProgress : 0.0,
                strokeWidth: 4,
                backgroundColor: serenAccent.withValues(alpha: 0.16),
                valueColor: AlwaysStoppedAnimation<Color>(serenAccent),
              ),
            ),
            innerContent,
          ],
        ),
      );
    }

    return SizedBox(
      width: 224,
      height: 224,
      child: Center(
        child: AnimatedScale(
          scale: targetScale,
          duration: phaseDuration,
          curve: Curves.easeInOut,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: serenAccent.withValues(alpha: 0.08),
            ),
            child: innerContent,
          ),
        ),
      ),
    );
  }
}
