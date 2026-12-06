import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/seren_relaxation_models.dart';
import '../../../providers/seren_relaxation_provider.dart';
import 'seren_body_care_shared.dart';

/// Distraction-free Warm Sanctuary reading screen for Seren's bilingual
/// stories, travelogues, seasonal essays, and multi-chapter anthologies.
class SerenStoryReaderScreen extends StatelessWidget {
  const SerenStoryReaderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final seren = context.watch<SerenRelaxationProvider>();
    final activeReading =
        seren.activeReading ?? SerenRelaxationCatalog.readings.first;
    final paragraphs = activeReading.paragraphs;
    final serenAccent = serenAccentAdaptive(context);
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    final secondaryInk = AppColors.serenWarmTextSecondary(context);
    final bottomPad = 48.0 + MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      key: const Key('seren_story_reader_screen'),
      backgroundColor: AppColors.serenWarmCanvas(context),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SerenScreenAppBar(
              title: activeReading.category.label,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    key: Key('seren_bookmark_${activeReading.id}'),
                    tooltip: l10n.tr('seren_action_bookmark'),
                    onPressed: () =>
                        seren.toggleBookmarkReading(activeReading.id),
                    icon: Icon(
                      seren.isReadingBookmarked(activeReading.id)
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      color: seren.isReadingBookmarked(activeReading.id)
                          ? serenAccent
                          : secondaryInk,
                    ),
                  ),
                  IconButton(
                    key: Key('seren_favorite_reading_${activeReading.id}'),
                    tooltip: l10n.tr('seren_action_favorite'),
                    onPressed: () =>
                        seren.toggleFavoriteReading(activeReading.id),
                    icon: Icon(
                      seren.isReadingFavorite(activeReading.id)
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: seren.isReadingFavorite(activeReading.id)
                          ? AppColors.roo
                          : secondaryInk,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                key: const Key('seren_story_reader_list'),
                padding: EdgeInsets.fromLTRB(20, 8, 20, bottomPad),
                children: [
                  Text(
                    activeReading.title,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: primaryInk,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    activeReading.subtitle,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: secondaryInk,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _readerMetadataPill(
                        context,
                        icon: Icons.schedule_rounded,
                        label: l10n.tr('seren_reading_minutes_read', {
                          'minutes': activeReading.estimatedMinutes,
                        }),
                      ),
                      if (activeReading.isMultiChapter)
                        _readerMetadataPill(
                          context,
                          pillKey: const Key('seren_active_chapter_badge'),
                          icon: Icons.menu_book_rounded,
                          label: l10n.tr('seren_reading_chapter_badge', {
                            'current': seren.activeReadingChapterIndex + 1,
                            'total': activeReading.chapterCount,
                          }),
                        ),
                      if (activeReading.seasonTag != null)
                        _readerMetadataPill(
                          context,
                          icon: activeReading.seasonTag!.icon,
                          label: activeReading.seasonTag!.label,
                        ),
                    ],
                  ),
                  if (activeReading.isMultiChapter) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(
                          l10n.tr('seren_reading_chapters_label'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: primaryInk,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          key: const Key('seren_prev_chapter_btn'),
                          tooltip: l10n.tr('seren_reading_prev_chapter'),
                          visualDensity: VisualDensity.compact,
                          onPressed: seren.activeReadingChapterIndex > 0
                              ? seren.previousReadingChapter
                              : null,
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        IconButton(
                          key: const Key('seren_next_chapter_btn'),
                          tooltip: l10n.tr('seren_reading_next_chapter'),
                          visualDensity: VisualDensity.compact,
                          onPressed: seren.activeReadingChapterIndex <
                                  activeReading.chapterCount - 1
                              ? seren.nextReadingChapter
                              : null,
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List.generate(
                          activeReading.chapters.length,
                          (cIdx) {
                            final chapter = activeReading.chapters[cIdx];
                            final isSelected =
                                seren.activeReadingChapterIndex == cIdx;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                key: Key(
                                  'seren_chapter_pill_${activeReading.id}_$cIdx',
                                ),
                                selected: isSelected,
                                selectedColor: serenAccent,
                                backgroundColor: AppColors.serenWarmCard(context),
                                side: BorderSide.none,
                                showCheckmark: false,
                                label: Text(
                                  '${l10n.tr('seren_reading_chapter_short', {'num': cIdx + 1})}: ${chapter.title}',
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : primaryInk,
                                  ),
                                ),
                                onSelected: (_) =>
                                    seren.jumpToReadingChapter(cIdx),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // Compact Warm Sanctuary TTS Control Bar
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: serenWarmCardDecoration(context, radius: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (!seren.isTtsPlaying && !seren.isTtsPaused)
                              FilledButton.icon(
                                key: const Key('seren_tts_play_btn'),
                                onPressed: () =>
                                    seren.startReadingTts(item: activeReading),
                                style: serenPrimaryPillButtonStyle(context),
                                icon: const Icon(
                                  Icons.record_voice_over_rounded,
                                  size: 17,
                                ),
                                label: Text(l10n.tr('seren_tts_read_aloud')),
                              )
                            else ...[
                              FilledButton.tonalIcon(
                                key: const Key('seren_tts_pause_resume_btn'),
                                onPressed: seren.isTtsPaused
                                    ? seren.resumeReadingTts
                                    : seren.pauseReadingTts,
                                style: FilledButton.styleFrom(
                                  backgroundColor:
                                      serenAccent.withValues(alpha: 0.16),
                                  foregroundColor: primaryInk,
                                  minimumSize: const Size(48, 44),
                                  shape: const StadiumBorder(),
                                ),
                                icon: Icon(
                                  seren.isTtsPaused
                                      ? Icons.play_arrow_rounded
                                      : Icons.pause_rounded,
                                ),
                                label: Text(
                                  seren.isTtsPaused
                                      ? l10n.tr('seren_action_resume')
                                      : l10n.tr('seren_action_pause'),
                                ),
                              ),
                              TextButton.icon(
                                key: const Key('seren_tts_stop_btn'),
                                onPressed: seren.stopReadingTts,
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 44),
                                  backgroundColor:
                                      AppColors.recessedSurface(context),
                                  foregroundColor: primaryInk,
                                  shape: const StadiumBorder(),
                                ),
                                icon: const Icon(Icons.stop_rounded, size: 17),
                                label: Text(l10n.tr('seren_action_stop')),
                              ),
                            ],
                            IconButton(
                              key: const Key('seren_tts_prev_paragraph_btn'),
                              tooltip: l10n.tr('seren_tts_prev_paragraph'),
                              onPressed: seren.previousReadingParagraph,
                              icon: const Icon(Icons.skip_previous_rounded),
                            ),
                            IconButton(
                              key: const Key('seren_tts_next_paragraph_btn'),
                              tooltip: l10n.tr('seren_tts_next_paragraph'),
                              onPressed: seren.nextReadingParagraph,
                              icon: const Icon(Icons.skip_next_rounded),
                            ),
                            ActionChip(
                              key: const Key('seren_tts_pair_ambient_btn'),
                              backgroundColor:
                                  AppColors.recessedSurface(context),
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                              avatar: Icon(
                                Icons.music_note_rounded,
                                size: 15,
                                color: serenAccent,
                              ),
                              label: Text(
                                l10n.tr('seren_tts_pair_ambient'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: primaryInk,
                                ),
                              ),
                              onPressed: () => seren.playSingleSound(
                                activeReading.pairedSoundId,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              l10n.tr('seren_tts_speed_label'),
                              style: TextStyle(
                                fontSize: 12,
                                color: secondaryInk,
                              ),
                            ),
                            ...[0.75, 0.9, 1.0, 1.15].map((spd) {
                              final sel = (seren.ttsSpeechRate - spd).abs() < 0.03;
                              return ChoiceChip(
                                selected: sel,
                                selectedColor: serenAccent,
                                backgroundColor:
                                    AppColors.recessedSurface(context),
                                side: BorderSide.none,
                                showCheckmark: false,
                                label: Text(
                                  '${spd}x',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: sel ? Colors.white : primaryInk,
                                  ),
                                ),
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => seren.setTtsSpeechRate(spd),
                              );
                            }),
                          ],
                        ),
                        Row(
                          children: [
                            Icon(
                              Icons.record_voice_over_outlined,
                              size: 16,
                              color: secondaryInk,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              l10n.tr('seren_tts_narration_volume'),
                              style: TextStyle(
                                fontSize: 12,
                                color: secondaryInk,
                              ),
                            ),
                            Expanded(
                              child: Slider(
                                activeColor: serenAccent,
                                value: seren.narrationVolume,
                                onChanged: seren.setNarrationVolume,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.tr('seren_tts_duck_ambient'),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: primaryInk,
                                ),
                              ),
                            ),
                            serenBodySwitch(
                              context: context,
                              switchKey: const Key('seren_tts_duck_ambient'),
                              value: seren.duckAmbientDuringNarration,
                              onChanged: seren.setDuckAmbientDuringNarration,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Spacious Story Paragraphs
                  ...List.generate(paragraphs.length, (idx) {
                    final isCurrent = seren.activeReadingParagraphIndex == idx;
                    final chapterIndex =
                        activeReading.chapterIndexForParagraph(idx);
                    final isChapterStart = activeReading.isMultiChapter &&
                        activeReading.startParagraphIndexForChapter(
                              chapterIndex,
                            ) ==
                            idx;
                    final chapter = isChapterStart
                        ? activeReading.chapters[chapterIndex]
                        : null;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (chapter != null)
                          Padding(
                            key: Key(
                              'seren_chapter_heading_${activeReading.id}_$chapterIndex',
                            ),
                            padding: EdgeInsets.only(
                              top: chapterIndex == 0 ? 4 : 18,
                              bottom: 10,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: serenAccent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    l10n.tr('seren_reading_chapter_short', {
                                      'num': chapterIndex + 1,
                                    }),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: serenAccent,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    chapter.title,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: primaryInk,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => seren.startReadingTts(
                            item: activeReading,
                            startParagraph: idx,
                          ),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isCurrent
                                  ? AppColors.serenHeroSurface(context)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              paragraphs[idx],
                              style: TextStyle(
                                fontSize: 15.5,
                                height: 1.72,
                                color: primaryInk,
                                fontWeight: isCurrent
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _readerMetadataPill(
    BuildContext context, {
    Key? pillKey,
    required IconData icon,
    required String label,
  }) {
    final serenAccent = serenAccentAdaptive(context);
    return Container(
      key: pillKey,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.serenWarmCard(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: serenAccent),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.serenWarmTextPrimary(context),
            ),
          ),
        ],
      ),
    );
  }
}
