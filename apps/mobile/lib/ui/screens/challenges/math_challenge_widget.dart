import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/challenge_profile.dart';
import '../../../domain/challenge/challenge_engine.dart';

class MathChallengeWidget extends StatefulWidget {
  final ChallengeDifficulty difficulty;
  final int totalQuestions;
  final VoidCallback onCompleted;

  const MathChallengeWidget({
    super.key,
    required this.difficulty,
    required this.totalQuestions,
    required this.onCompleted,
  });

  @override
  State<MathChallengeWidget> createState() => _MathChallengeWidgetState();
}

class _MathChallengeWidgetState extends State<MathChallengeWidget> {
  int _currentQuestionIndex = 0;
  late MathQuestion _currentQuestion;
  String _inputBuffer = '';
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadNextQuestion();
  }

  void _loadNextQuestion() {
    setState(() {
      _currentQuestion =
          ChallengeEngine.generateMathQuestion(widget.difficulty);
      _inputBuffer = '';
      _hasError = false;
    });
  }

  void _appendDigit(String digit) {
    if (_inputBuffer.length >= 6) return;
    HapticFeedback.selectionClick();
    setState(() {
      _inputBuffer += digit;
      _hasError = false;
    });
  }

  void _deleteDigit() {
    if (_inputBuffer.isNotEmpty) {
      HapticFeedback.selectionClick();
      setState(() {
        _inputBuffer = _inputBuffer.substring(0, _inputBuffer.length - 1);
        _hasError = false;
      });
    }
  }

  void _submitAnswer() {
    if (_inputBuffer.isEmpty) return;
    final parsed = int.tryParse(_inputBuffer);
    if (parsed == _currentQuestion.correctAnswer) {
      HapticFeedback.lightImpact();
      if (_currentQuestionIndex + 1 >= widget.totalQuestions) {
        widget.onCompleted();
      } else {
        setState(() {
          _currentQuestionIndex++;
        });
        _loadNextQuestion();
      }
    } else {
      HapticFeedback.mediumImpact();
      setState(() {
        _hasError = true;
        _inputBuffer = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rooAccent = AppColors.rooAdaptive(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                l10n.tr('roo_p5_math_question_of', {
                  'current': _currentQuestionIndex + 1,
                  'total': widget.totalQuestions,
                }),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: rooAccent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              widget.difficulty.name.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary(context),
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: (_currentQuestionIndex + 1) / widget.totalQuestions,
            backgroundColor: AppColors.trackSurface(context),
            valueColor: AlwaysStoppedAnimation<Color>(rooAccent),
            minHeight: 5,
          ),
        ),
        const SizedBox(height: 16),

        // Borderless Problem Display Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
          decoration: BoxDecoration(
            color: AppColors.recessedSurface(context),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Text(
                _currentQuestion.questionText,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  color: AppColors.textPrimary(context),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: _hasError
                      ? AppColors.rooAdaptive(context).withValues(alpha: 0.14)
                      : AppColors.cardSurface(context),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(
                  _inputBuffer.isEmpty
                      ? l10n.tr('roo_p5_math_tap_digits')
                      : _inputBuffer,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: _inputBuffer.isEmpty ? 13 : 21,
                    fontWeight: _inputBuffer.isEmpty
                        ? FontWeight.w400
                        : FontWeight.w600,
                    color: _inputBuffer.isEmpty
                        ? AppColors.textMuted(context)
                        : AppColors.textPrimary(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (_hasError) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.tr('roo_p5_math_wrong'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: rooAccent,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Borderless Numeric Keypad
        _buildKeypad(context, rooAccent),
      ],
    );
  }

  Widget _buildKeypad(BuildContext context, Color rooAccent) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['DEL', '0', 'GO'],
    ];

    return Column(
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: row.map((key) {
                final isGo = key == 'GO';
                final isDel = key == 'DEL';
                final bg = isGo
                    ? rooAccent
                    : (isDel
                        ? AppColors.recessedSurface(context)
                        : AppColors.elevatedSurface(context));

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Material(
                      color: bg,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: () {
                          if (isDel) {
                            _deleteDigit();
                          } else if (isGo) {
                            _submitAnswer();
                          } else {
                            _appendDigit(key);
                          }
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          height: 50,
                          child: Center(
                            child: isDel
                                ? Icon(
                                    Icons.backspace_outlined,
                                    size: 19,
                                    color: AppColors.textPrimary(context),
                                  )
                                : (isGo
                                    ? const Icon(
                                        Icons.check_rounded,
                                        size: 24,
                                        color: Colors.white,
                                      )
                                    : Text(
                                        key,
                                        style: TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary(context),
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      )),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}
