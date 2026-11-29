import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/challenge_profile.dart';
import '../../../domain/challenge/challenge_engine.dart';

class MemoryChallengeWidget extends StatefulWidget {
  final ChallengeDifficulty difficulty;
  final VoidCallback onCompleted;

  const MemoryChallengeWidget({
    super.key,
    required this.difficulty,
    required this.onCompleted,
  });

  @override
  State<MemoryChallengeWidget> createState() => _MemoryChallengeWidgetState();
}

enum _MemoryPhase { watching, yourTurn, wrong, verified }

class _MemoryChallengeWidgetState extends State<MemoryChallengeWidget> {
  late List<int> _targetSequence;
  final List<int> _playerInputs = [];
  bool _isDemonstrating = true;
  int? _activeFlashingIndex;
  _MemoryPhase _phase = _MemoryPhase.watching;

  // Desaturated earthy sanctuary pad palette
  static const List<Color> _padColors = [
    AppColors.twill, // Warm Honey Ochre
    AppColors.roo, // Muted Terracotta
    AppColors.pippin, // Earthy Sage
    AppColors.scout, // Dusty Denim
  ];

  @override
  void initState() {
    super.initState();
    _startNewGame();
  }

  void _startNewGame() {
    _targetSequence =
        ChallengeEngine.generateMemorySequence(widget.difficulty);
    _playerInputs.clear();
    _playDemonstration();
  }

  Future<void> _playDemonstration() async {
    setState(() {
      _isDemonstrating = true;
      _phase = _MemoryPhase.watching;
      _playerInputs.clear();
    });

    await Future.delayed(const Duration(milliseconds: 550));

    for (int i = 0; i < _targetSequence.length; i++) {
      if (!mounted) return;
      setState(() {
        _activeFlashingIndex = _targetSequence[i];
      });
      await Future.delayed(const Duration(milliseconds: 480));
      if (!mounted) return;
      setState(() {
        _activeFlashingIndex = null;
      });
      await Future.delayed(const Duration(milliseconds: 240));
    }

    if (mounted) {
      setState(() {
        _isDemonstrating = false;
        _phase = _MemoryPhase.yourTurn;
      });
    }
  }

  void _onPadTapped(int index) {
    if (_isDemonstrating) return;
    HapticFeedback.lightImpact();

    setState(() {
      _activeFlashingIndex = index;
    });
    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted && !_isDemonstrating && _activeFlashingIndex == index) {
        setState(() => _activeFlashingIndex = null);
      }
    });

    _playerInputs.add(index);
    final currentStep = _playerInputs.length - 1;

    if (_targetSequence[currentStep] != index) {
      HapticFeedback.mediumImpact();
      setState(() {
        _phase = _MemoryPhase.wrong;
      });
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) _playDemonstration();
      });
      return;
    }

    if (_playerInputs.length == _targetSequence.length) {
      setState(() {
        _phase = _MemoryPhase.verified;
      });
      Future.delayed(const Duration(milliseconds: 380), () {
        if (mounted) widget.onCompleted();
      });
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = AppColors.isDark(context);
    final statusText = switch (_phase) {
      _MemoryPhase.watching => l10n.tr('roo_p5_mem_watch'),
      _MemoryPhase.yourTurn => l10n.tr('roo_p5_mem_your_turn'),
      _MemoryPhase.wrong => l10n.tr('roo_p5_mem_wrong'),
      _MemoryPhase.verified => l10n.tr('roo_p5_mem_verified'),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          statusText,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: _phase == _MemoryPhase.wrong
                ? AppColors.rooAdaptive(context)
                : (_isDemonstrating
                    ? AppColors.twillAdaptive(context)
                    : AppColors.textPrimary(context)),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.tr('roo_p5_mem_input_progress', {
            'current': _playerInputs.length,
            'total': _targetSequence.length,
          }),
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary(context),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 236, maxHeight: 236),
          child: AspectRatio(
            aspectRatio: 1.0,
            child: GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              physics: const NeverScrollableScrollPhysics(),
              children: List.generate(4, (index) {
                final isLit = _activeFlashingIndex == index;
                final baseColor = _padColors[index];
                final idleFill =
                    baseColor.withValues(alpha: isDark ? 0.22 : 0.16);

                return GestureDetector(
                  onTap: () => _onPadTapped(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      color: isLit ? baseColor : idleFill,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: isLit ? 38 : 26,
                        height: isLit ? 38 : 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isLit
                              ? Colors.white.withValues(alpha: 0.92)
                              : baseColor.withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}
