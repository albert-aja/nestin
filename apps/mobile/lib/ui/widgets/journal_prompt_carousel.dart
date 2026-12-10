import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/journal_prompt.dart';
import '../../providers/settings_provider.dart';
import '../screens/nest/bird_house_shared.dart';

class JournalPromptCarousel extends StatefulWidget {
  final ValueChanged<JournalPrompt> onAnswerPrompt;

  const JournalPromptCarousel({
    super.key,
    required this.onAnswerPrompt,
  });

  @override
  State<JournalPromptCarousel> createState() => _JournalPromptCarouselState();
}

class _JournalPromptCarouselState extends State<JournalPromptCarousel> {
  late final PageController _pageController;
  int _currentIndex = 0;
  final List<JournalPrompt> _prompts = JournalPrompt.defaultPrompts;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.92);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _shufflePrompt() {
    HapticFeedback.selectionClick();
    final next = (_currentIndex + 1) % _prompts.length;
    _pageController.animateToPage(
      next,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);

    if (!settings.showJournalPrompts) {
      return const SizedBox.shrink();
    }

    final echoAccent = AppColors.echoAdaptive(context);
    final l10n = context.l10n;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 16,
                  color: echoAccent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.tr('w4_prompt_daily_title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: _shufflePrompt,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.casino_outlined,
                          size: 14,
                          color: echoAccent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          l10n.tr('w4_prompt_shuffle'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: echoAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Horizontal Carousel
          SizedBox(
            height: 132,
            child: PageView.builder(
              controller: _pageController,
              itemCount: _prompts.length,
              onPageChanged: (idx) => setState(() => _currentIndex = idx),
              itemBuilder: (context, index) {
                final item = _prompts[index];
                final itemAccent = AppColors.adaptive(
                  context,
                  dark: item.color,
                  light: Color.lerp(item.color, Colors.black, 0.25) ?? item.color,
                );
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: sanctuarySurfaceDecoration(
                      context,
                      radius: 20,
                      lightBaseColor: const Color(0xFFFDF6EA),
                      darkBaseColor: const Color(0xFF28221C),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Flat category dot + label (no nested box)
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: echoAccent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(item.icon, size: 13, color: itemAccent),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                item.category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: itemAccent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${index + 1}/${_prompts.length}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: AppColors.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Prompt Text
                        Expanded(
                          child: Text(
                            item.prompt,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(context),
                              height: 1.3,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                        // Action button
                        Align(
                          alignment: Alignment.centerRight,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              widget.onAnswerPrompt(item);
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: echoAccent.withValues(
                                  alpha: AppColors.isDark(context) ? 0.18 : 0.12,
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.edit_note_rounded,
                                    size: 14,
                                    color: echoAccent,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    l10n.tr('w4_prompt_answer_cta'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: echoAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

