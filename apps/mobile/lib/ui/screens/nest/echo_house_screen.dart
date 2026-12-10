import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/interactive_experience_models.dart';
import '../../../data/models/journal_entry.dart';
import '../../../providers/interactive_experience_provider.dart';
import '../../../providers/journal_provider.dart';
import '../echo/gratitude_jar_screen.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../explore/nestin_discover_screen.dart';
import '../explore/strengths_lab_section.dart';
import '../journal/diary_entries_screen.dart';
import '../journal/memories_screen.dart';
import '../journal/timeline_screen.dart';
import 'bird_house_shared.dart';

/// Echo's House — Alive Open-Canvas Sanctuary for Diary, Memories, Gratitude Jar & Labs.
class EchoHouseScreen extends StatelessWidget {
  static const Color echoColor = AppColors.echo;

  const EchoHouseScreen({super.key});

  Future<void> _launchKnowledgeArena(BuildContext context) async {
    final exp = tryReadProvider<InteractiveExperienceProvider>(context);
    if (exp == null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const NestinDiscoverScreen()),
      );
      return;
    }
    final hasDraft = exp.draftFor(ExperienceCatalog.knowledgeArenaId) != null;
    if (hasDraft) {
      await exp.startOrResumeKnowledgeArena(topic: KnowledgeArenaTopic.all);
    } else {
      await exp.startFreshKnowledgeArena(topic: KnowledgeArenaTopic.all);
    }
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const KnowledgeArenaFlowSheet(),
    );
  }

  Future<void> _launchBrainPlayground(BuildContext context) async {
    final exp = tryReadProvider<InteractiveExperienceProvider>(context);
    if (exp == null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const NestinDiscoverScreen()),
      );
      return;
    }
    final hasDraft = exp.draftFor(ExperienceCatalog.brainPlaygroundId) != null;
    if (hasDraft) {
      await exp.startOrResumeBrainPlayground(
        category: BrainPlaygroundCategory.all,
      );
    } else {
      await exp.startFreshBrainPlayground(
        category: BrainPlaygroundCategory.all,
      );
    }
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const BrainPlaygroundFlowSheet(),
    );
  }

  Future<void> _launchStrengthsLab(BuildContext context) async {
    final exp = tryReadProvider<InteractiveExperienceProvider>(context);
    if (exp == null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const NestinDiscoverScreen()),
      );
      return;
    }
    await StrengthsLabWizardSheet.show(
      context,
      expProvider: exp,
      initialDraft: exp.draftFor(ExperienceCatalog.strengthsLifeSkillsId),
    );
  }

  void _openDiary(BuildContext context, AppLocalizations l10n) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const DiaryEntriesScreen(standalone: true),
      ),
    );
  }

  void _openMemoriesTimeline(
    BuildContext context,
    AppLocalizations l10n,
    Color echoAccent, {
    int initialIndex = 0,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BirdTwoTabPageScaffold(
          title: l10n.tr('house_echo_memories_timeline'),
          accentColor: echoAccent,
          firstLabel: l10n.tr('tab_memories'),
          firstIcon: Icons.star_outline_rounded,
          firstChild: const MemoriesScreen(),
          secondLabel: l10n.tr('tab_timeline'),
          secondIcon: Icons.timeline_rounded,
          secondChild: const TimelineScreen(),
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = AppColors.isDark(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final journal = tryWatchProvider<JournalProvider>(context);
    final entries = journal?.journalEntries ?? const <JournalEntry>[];
    final memories = journal?.memories ?? const [];
    final pebbles = journal?.getGratitudePebbles() ?? const [];

    final echoAccent = AppColors.echoAdaptive(context);
    final now = DateTime.now();
    JournalEntry? todayEntry;
    for (final entry in entries) {
      if (entry.date.year == now.year &&
          entry.date.month == now.month &&
          entry.date.day == now.day) {
        todayEntry = entry;
        break;
      }
    }

    return Scaffold(
      key: const Key('echo_house_screen'),
      backgroundColor: AppColors.scaffoldBg(context),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AtmosphericSkyWash.domain(
              tint: AppColors.echo,
              darkTint: AppColors.echoLight,
            ),
          ),
          SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                SanctuaryHouseHeader(
                  backButtonKey: const Key('echo_house_back_btn'),
                  title: l10n.tr('house_echo_title'),
                  subtitle: l10n.tr('nest_echo_subtitle'),
                  brandUpperLabel: l10n.tr('brand_nestin_upper'),
                ),
                const SizedBox(height: 26),

                // Tier 1+2: Daily Reflection & Gratitude Jar Hero + Perched Echo
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _buildHeroCard(
                      context,
                      l10n: l10n,
                      todayEntry: todayEntry,
                      echoAccent: echoAccent,
                      isDark: isDark,
                      disableAnimations: disableAnimations,
                    ),
                    SanctuaryPerchedBird(
                      birdKey: const Key('echo_perched_mascot'),
                      assetPath: 'assets/mascots/sprites/echo/grateful.png',
                      fallbackIcon: Icons.auto_stories_rounded,
                      fallbackColor: echoAccent,
                    ),
                  ],
                ),

                const SizedBox(height: 26),

                Padding(
                  padding: const EdgeInsets.only(left: 2, bottom: 8),
                  child: Text(
                    l10n.tr('house_echo_section'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ),

                SanctuaryHairlineRow(
                  rowKey: const Key('echo_tool_diary'),
                  icon: Icons.book_outlined,
                  iconColor: echoAccent,
                  title: l10n.tr('tab_diary'),
                  trailingValue: l10n.tr(
                    'house_echo_diary_sub',
                    {'count': entries.length},
                  ),
                  trailingTabular: true,
                  dividerIndent: 40,
                  onTap: () => _openDiary(context, l10n),
                ),
                SanctuaryHairlineRow(
                  rowKey: const Key('echo_tool_memories_timeline'),
                  icon: Icons.star_outline_rounded,
                  iconColor: AppColors.sageAdaptive(context),
                  title: l10n.tr('tab_memories'),
                  trailingValue: l10n.tr(
                    'house_echo_memories_sub',
                    {'count': memories.length},
                  ),
                  trailingTabular: true,
                  dividerIndent: 40,
                  onTap: () => _openMemoriesTimeline(
                    context,
                    l10n,
                    echoAccent,
                    initialIndex: 0,
                  ),
                ),
                SanctuaryHairlineRow(
                  rowKey: const Key('echo_tool_timeline'),
                  icon: Icons.timeline_rounded,
                  iconColor: AppColors.scoutAdaptive(context),
                  title: l10n.tr('tab_timeline'),
                  trailingValue: l10n.tr('house_echo_memories_timeline'),
                  dividerIndent: 40,
                  onTap: () => _openMemoriesTimeline(
                    context,
                    l10n,
                    echoAccent,
                    initialIndex: 1,
                  ),
                ),
                SanctuaryHairlineRow(
                  rowKey: const Key('echo_tool_gratitude_jar'),
                  icon: Icons.auto_awesome_outlined,
                  iconColor: echoAccent,
                  title: l10n.tr('gratitude_jar'),
                  trailingValue: l10n.tr(
                    'house_echo_gratitude_jar',
                    {'count': pebbles.length},
                  ),
                  trailingTabular: true,
                  showDivider: false,
                  dividerIndent: 40,
                  onTap: () => GratitudeJarScreen.push(context),
                ),

                const SizedBox(height: 22),

                Container(
                  key: const Key('echo_quiet_mind_lab_card'),
                  decoration: AppColors.sanctuaryHeroCardDecoration(
                    context,
                    radius: 20,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            echoAccent.withValues(alpha: isDark ? 0.11 : 0.06),
                            AppColors.serenAdaptive(context)
                                .withValues(alpha: isDark ? 0.08 : 0.04),
                          ],
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.tr('house_echo_quiet_mind_lab'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.tr('house_echo_quiet_mind_sub'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary(context),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SanctuaryHairlineRow(
                            rowKey: const Key('echo_tool_knowledge_arena'),
                            icon: Icons.school_outlined,
                            iconColor: AppColors.serenAdaptive(context),
                            title: l10n.tr('house_echo_arena_title'),
                            trailingValue: l10n.tr('house_echo_arena_sub'),
                            dividerIndent: 40,
                            onTap: () => _launchKnowledgeArena(context),
                          ),
                          SanctuaryHairlineRow(
                            rowKey: const Key('echo_tool_brain_playground'),
                            icon: Icons.extension_outlined,
                            iconColor: AppColors.serenAdaptive(context),
                            title: l10n.tr('house_echo_brain_title'),
                            trailingValue: l10n.tr('house_echo_brain_sub'),
                            dividerIndent: 40,
                            onTap: () => _launchBrainPlayground(context),
                          ),
                          SanctuaryHairlineRow(
                            rowKey: const Key('echo_tool_strengths_lab'),
                            icon: Icons.psychology_outlined,
                            iconColor: echoAccent,
                            title: l10n.tr('house_echo_strengths_title'),
                            trailingValue: l10n.tr('house_echo_strengths_sub'),
                            showDivider: false,
                            dividerIndent: 40,
                            onTap: () => _launchStrengthsLab(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required JournalEntry? todayEntry,
    required Color echoAccent,
    required bool isDark,
    required bool disableAnimations,
  }) {
    return Container(
      key: const Key('echo_house_hero_card'),
      decoration: AppColors.sanctuaryHeroForEcho(context, radius: 22),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: CustomPaint(
          painter: AtmosphericBackdropPainter(
            style: AtmosphericBackdropStyle.goldenDuskGlow,
            isDark: isDark,
            disableAnimations: disableAnimations,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 88),
                  child: Text(
                    l10n.tr('house_echo_hero_title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(right: 76),
                  child: Text(
                    todayEntry != null
                        ? l10n.tr('house_echo_mood_logged', {
                            'emoji': todayEntry.mood.emoji,
                            'label': todayEntry.mood.label,
                          })
                        : l10n.tr('house_echo_mood_empty'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.35,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('echo_hero_open_diary_btn'),
                        onPressed: () => _openDiary(context, l10n),
                        style: FilledButton.styleFrom(
                          backgroundColor: echoAccent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        icon: const Icon(Icons.edit_note_rounded, size: 17),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            l10n.tr('house_echo_write_entry'),
                            maxLines: 1,
                            softWrap: false,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextButton.icon(
                        key: const Key('echo_hero_gratitude_btn'),
                        onPressed: () => GratitudeJarScreen.push(
                          context,
                          autoShake: true,
                        ),
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.tintedHeroSecondaryPillBg(
                            context,
                            echoAccent,
                          ),
                          foregroundColor:
                              AppColors.tintedHeroSecondaryPillFg(context),
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        icon: Icon(
                          Icons.auto_awesome_rounded,
                          size: 16,
                          color: echoAccent,
                        ),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            l10n.tr('house_echo_draw_pebble'),
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color:
                                  AppColors.tintedHeroSecondaryPillFg(context),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
