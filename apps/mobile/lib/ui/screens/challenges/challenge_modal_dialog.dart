import 'package:material_ui/material_ui.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/challenge_profile.dart';
import 'math_challenge_widget.dart';
import 'memory_challenge_widget.dart';
import 'typing_challenge_widget.dart';

class ChallengeModalDialog extends StatelessWidget {
  final WakeUpChallengeProfile challenge;
  final VoidCallback onDismissAlarm;
  final VoidCallback? onSnooze;

  const ChallengeModalDialog({
    super.key,
    required this.challenge,
    required this.onDismissAlarm,
    this.onSnooze,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = AppColors.isDark(context);
    final rooAccent = AppColors.rooAdaptive(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {},
      child: Dialog(
        key: const Key('challenge_modal_dialog'),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        backgroundColor:
            isDark ? AppColors.bedsideSheet : AppColors.sheetSurface(context),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: rooAccent.withValues(alpha: isDark ? 0.16 : 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.psychology_rounded,
                        color: rooAccent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.tr('roo_p5_wake_challenge_title'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${challenge.typeLabel} · ${challenge.difficultyLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (challenge.type == ChallengeType.math)
                  MathChallengeWidget(
                    difficulty: challenge.difficulty,
                    totalQuestions: challenge.questionsCount,
                    onCompleted: () {
                      Navigator.of(context).pop();
                      onDismissAlarm();
                    },
                  )
                else if (challenge.type == ChallengeType.memory)
                  MemoryChallengeWidget(
                    difficulty: challenge.difficulty,
                    onCompleted: () {
                      Navigator.of(context).pop();
                      onDismissAlarm();
                    },
                  )
                else
                  TypingChallengeWidget(
                    difficulty: challenge.difficulty,
                    onCompleted: () {
                      Navigator.of(context).pop();
                      onDismissAlarm();
                    },
                  ),
                if (challenge.allowSnoozeDuringChallenge &&
                    onSnooze != null) ...[
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onSnooze!();
                    },
                    icon: const Icon(Icons.snooze_rounded, size: 16),
                    label: Text(l10n.tr('roo_p5_snooze_few_mins')),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 44),
                      foregroundColor: AppColors.textSecondary(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
