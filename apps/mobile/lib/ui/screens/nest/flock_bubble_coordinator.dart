import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/money_budget.dart';
import '../../../data/services/weather_service.dart';
import '../../../providers/hydration_provider.dart';
import '../../../providers/money_provider.dart';
import '../../../providers/reading_provider.dart';
import '../../../providers/routine_provider.dart';

/// Represents an ambient icon-only thought bubble OR a live contextual speech
/// balloon displayed above a single bird at a time.
@immutable
class FlockBubbleData {
  final String birdId;
  final String ambientIcon;
  final String? contextualText;
  final bool showSpeechText;
  final Color accentColor;
  final VoidCallback onTap;

  const FlockBubbleData({
    required this.birdId,
    required this.ambientIcon,
    required this.contextualText,
    required this.showSpeechText,
    required this.accentColor,
    required this.onTap,
  });

  bool get isSpeechBubble =>
      showSpeechText &&
      contextualText != null &&
      contextualText!.trim().isNotEmpty;
}

/// Pure deterministic builder resolving each bird's ambient icon (`☕`, `📖`,
/// `✨`, `🧭`, `🎵`, `zZz`) and live contextual speech bubble copy from real
/// provider state (100% localized EN/ID).
class FlockBubbleBuilder {
  const FlockBubbleBuilder._();

  static const List<String> rotationOrder = [
    'roo',
    'scout',
    'seren',
    'pippin',
    'twill',
    'echo',
  ];

  static String ambientIconForBird(String birdId, {required bool isSleeping}) {
    if (isSleeping) return 'zZz';
    return switch (birdId) {
      'roo' => '⏰',
      'scout' => '🧭',
      'seren' => '☕',
      'pippin' => '📖',
      'twill' => '✨',
      'echo' => '🎵',
      _ => '✨',
    };
  }

  static String? contextualTextForBird({
    required String birdId,
    required AppLocalizations l10n,
    required bool isSleeping,
    required DateTime now,
    String? nextAlarmTime,
    int todayTasksCount = 0,
    RoutineProvider? routineProvider,
    WeatherInfo? weather,
    HydrationProvider? hydrationProvider,
    bool isSerenPlaying = false,
    ReadingProvider? readingProvider,
    MoneyProvider? moneyProvider,
    int notesCount = 0,
    int pebblesCount = 0,
    bool hasLoggedTodayReflection = false,
  }) {
    if (isSleeping) return null;

    switch (birdId) {
      case 'scout':
        if (weather != null) {
          if (weather.isRainy) {
            return l10n.tr('bubble_scout_rain');
          }
          if (weather.isCool) {
            return l10n.tr('bubble_scout_cool');
          }
          return l10n.tr('bubble_scout_clear', {
            'temp': weather.temperatureCelsius.round(),
          });
        }
        return l10n.tr('bubble_scout_ready');

      case 'seren':
        if (isSerenPlaying) {
          return l10n.tr('bubble_seren_wind_down');
        }
        final glasses = hydrationProvider?.glassesConsumed ?? 0;
        final goal = hydrationProvider?.dailyGoalGlasses ?? 8;
        final remaining = goal - glasses;
        if (remaining <= 0) {
          return l10n.tr('bubble_seren_hydrated');
        }
        if (now.hour >= 20) {
          return l10n.tr('bubble_seren_wind_down');
        }
        return l10n.tr(
          remaining == 1
              ? 'bubble_seren_glass_left_one'
              : 'bubble_seren_glasses_left',
          {'left': remaining},
        );

      case 'roo':
        int bestStreak = 0;
        if (routineProvider != null) {
          for (final r in routineProvider.routines) {
            if (r.streakCount > bestStreak) {
              bestStreak = r.streakCount;
            }
          }
        }
        if (bestStreak >= 3) {
          return l10n.tr('bubble_roo_streak', {'days': bestStreak});
        }
        if (nextAlarmTime != null) {
          return l10n.tr('bubble_roo_next_alarm', {'time': nextAlarmTime});
        }
        if (todayTasksCount > 0) {
          return l10n.tr(
            todayTasksCount == 1
                ? 'bubble_roo_task_one'
                : 'bubble_roo_tasks',
            {'count': todayTasksCount},
          );
        }
        return l10n.tr('bubble_roo_calm');

      case 'pippin':
        final activeBook = readingProvider?.primaryActiveBook;
        if (activeBook != null && activeBook.totalPages > 0) {
          return l10n.tr('bubble_pippin_reading', {
            'page': activeBook.safeCurrentPage,
            'total': activeBook.totalPages,
          });
        }
        if (readingProvider?.isDailyGoalMet == true) {
          return l10n.tr('bubble_pippin_goal_done');
        }
        final goalPages = readingProvider?.dailyPageGoal ?? 15;
        return l10n.tr('bubble_pippin_goal', {'pages': goalPages});

      case 'twill':
        if (moneyProvider != null) {
          final overview =
              moneyProvider.budgetOverviewForMonth(now.year, now.month);
          final budgets = <BudgetUtilizationSummary>[
            if (overview.overallBudget != null) overview.overallBudget!,
            ...overview.categoryBudgets,
          ];
          if (budgets.isNotEmpty) {
            final exceeded = budgets.any(
              (b) => b.status == BudgetHealthStatus.exceeded,
            );
            final caution = budgets.any(
              (b) => b.status == BudgetHealthStatus.nearLimit,
            );
            if (exceeded || caution) {
              return l10n.tr('bubble_twill_budget_warn');
            }
            return l10n.tr('bubble_twill_budget_ok');
          }
        }
        if (notesCount > 0) {
          return l10n.tr(
            notesCount == 1 ? 'bubble_twill_note_one' : 'bubble_twill_notes',
            {'count': notesCount},
          );
        }
        return l10n.tr('bubble_twill_tidy');

      case 'echo':
        if (!hasLoggedTodayReflection && now.hour >= 17) {
          return l10n.tr('bubble_echo_prompt');
        }
        if (pebblesCount > 0) {
          return l10n.tr(
            pebblesCount == 1
                ? 'bubble_echo_pebble_one'
                : 'bubble_echo_pebbles',
            {'count': pebblesCount},
          );
        }
        return l10n.tr('bubble_echo_prompt');

      default:
        return null;
    }
  }
}

/// Native Flutter mini thought pill or contextual speech balloon rendered above
/// a single bird at a time with smooth fade + subtle scale transition.
class FlockBubblePill extends StatelessWidget {
  final FlockBubbleData? bubble;
  final double maxWidth;

  const FlockBubblePill({
    super.key,
    required this.bubble,
    this.maxWidth = 152.0,
  });

  @override
  Widget build(BuildContext context) {
    final visible = bubble != null;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 280);

    return AnimatedOpacity(
      opacity: visible ? 1.0 : 0.0,
      duration: duration,
      curve: Curves.easeOutCubic,
      child: AnimatedScale(
        scale: visible ? 1.0 : 0.86,
        duration: duration,
        curve: Curves.easeOutBack,
        alignment: Alignment.bottomCenter,
        child: bubble == null ? const SizedBox.shrink() : _buildCard(context, bubble!),
      ),
    );
  }

  Widget _buildCard(BuildContext context, FlockBubbleData data) {
    final isDark = AppColors.isDark(context);
    final bg = isDark
        ? const Color(0xEB151822)
        : Colors.white.withValues(alpha: 0.96);
    final borderColor = data.accentColor.withValues(alpha: isDark ? 0.45 : 0.35);

    return GestureDetector(
      key: Key('flock_bubble_${data.birdId}'),
      behavior: HitTestBehavior.opaque,
      onTap: data.onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: data.isSpeechBubble ? 9 : 8,
                vertical: data.isSpeechBubble ? 5 : 4,
              ),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(data.isSpeechBubble ? 12 : 999),
                border: Border.all(color: borderColor, width: 1.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.38 : 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: data.isSpeechBubble
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          data.ambientIcon,
                          style: const TextStyle(fontSize: 11),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            data.contextualText!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Text(
                      data.ambientIcon,
                      key: Key('flock_thought_icon_${data.birdId}'),
                      style: TextStyle(
                        fontSize: data.ambientIcon == 'zZz' ? 10 : 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
            ),
          ),
          // Tiny subtle speech-bubble pointer dot
          Container(
            width: 5,
            height: 5,
            margin: const EdgeInsets.only(top: 1.5),
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}
