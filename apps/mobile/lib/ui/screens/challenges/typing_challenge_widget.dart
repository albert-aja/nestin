import 'package:material_ui/material_ui.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/challenge_profile.dart';
import '../../../domain/challenge/challenge_engine.dart';

class TypingChallengeWidget extends StatefulWidget {
  final ChallengeDifficulty difficulty;
  final VoidCallback onCompleted;

  const TypingChallengeWidget({
    super.key,
    required this.difficulty,
    required this.onCompleted,
  });

  @override
  State<TypingChallengeWidget> createState() => _TypingChallengeWidgetState();
}

class _TypingChallengeWidgetState extends State<TypingChallengeWidget> {
  late String _targetPhrase;
  final TextEditingController _textController = TextEditingController();
  bool _isMatched = false;

  @override
  void initState() {
    super.initState();
    _targetPhrase = ChallengeEngine.generateTypingPhrase(widget.difficulty);
    _textController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final current = _textController.text.trim();
    final matched =
        current.toLowerCase() == _targetPhrase.trim().toLowerCase();
    setState(() {
      _isMatched = matched;
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Widget _buildHighlightedTargetPhrase(BuildContext context) {
    final typed = _textController.text;
    final target = _targetPhrase;
    if (typed.isEmpty) {
      return Text(
        target,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          height: 1.4,
          color: AppColors.textPrimary(context),
        ),
      );
    }

    final matchedColor = AppColors.pippinAdaptive(context);
    final mismatchColor = AppColors.rooAdaptive(context);
    final pendingColor = AppColors.textPrimary(context);

    final spans = <TextSpan>[];
    for (var i = 0; i < target.length; i++) {
      Color charColor = pendingColor;
      if (i < typed.length) {
        final ok = target[i].toLowerCase() == typed[i].toLowerCase();
        charColor = ok ? matchedColor : mismatchColor;
      }
      spans.add(
        TextSpan(
          text: target[i],
          style: TextStyle(
            color: charColor,
            fontWeight: i < typed.length ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      );
    }

    return Text.rich(
      TextSpan(
        style: const TextStyle(fontSize: 16, height: 1.4),
        children: spans,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rooAccent = AppColors.rooAdaptive(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.tr('roo_p5_typing_prompt'),
          style: TextStyle(
            fontSize: 12.5,
            color: AppColors.textSecondary(context),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),

        // Borderless Warm Target Phrase Card with live character highlighting
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.recessedSurface(context),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.format_quote_rounded,
                color: AppColors.twillAdaptive(context),
                size: 20,
              ),
              const SizedBox(height: 6),
              _buildHighlightedTargetPhrase(context),
            ],
          ),
        ),
        const SizedBox(height: 14),

        TextField(
          controller: _textController,
          autofocus: true,
          scrollPadding: const EdgeInsets.only(bottom: 120),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary(context),
          ),
          decoration: InputDecoration(
            hintText: l10n.tr('roo_p5_typing_hint'),
            filled: true,
            fillColor: AppColors.recessedSurface(context),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            prefixIcon: Icon(
              Icons.edit_note_rounded,
              color: AppColors.textSecondary(context),
            ),
            suffixIcon: _isMatched
                ? Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.pippinAdaptive(context),
                  )
                : null,
          ),
          minLines: 1,
          maxLines: 2,
        ),
        const SizedBox(height: 16),

        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: _isMatched ? widget.onCompleted : null,
            style: FilledButton.styleFrom(
              backgroundColor: rooAccent,
              disabledBackgroundColor: AppColors.trackSurface(context),
              shape: const StadiumBorder(),
              elevation: 0,
            ),
            child: Text(
              _isMatched
                  ? l10n.tr('roo_p5_typing_confirm')
                  : l10n.tr('roo_p5_typing_incomplete'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: _isMatched
                    ? Colors.white
                    : AppColors.textSecondary(context),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
