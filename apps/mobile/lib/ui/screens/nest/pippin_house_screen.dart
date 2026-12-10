import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/bucket_list_provider.dart';
import '../../../providers/hobby_provider.dart';
import '../../../providers/reading_provider.dart';
import '../../widgets/hobby_practice_sheet.dart';
import '../../widgets/reading_tracker_sheet.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../explore/bucket_list_screen.dart';
import '../explore/nestin_discover_screen.dart';
import '../inspiration/inspiration_screen.dart';
import 'bird_house_shared.dart';

/// Pippin's House — Alive Open-Canvas Sanctuary for Reading, Hobbies & Exploration.
class PippinHouseScreen extends StatelessWidget {
  static const Color pippinColor = AppColors.pippin;

  const PippinHouseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = AppColors.isDark(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final reading = tryWatchProvider<ReadingProvider>(context);
    final hobby = tryWatchProvider<HobbyProvider>(context);
    final bucket = tryWatchProvider<BucketListProvider>(context);

    final pippinAccent = AppColors.pippinAdaptive(context);
    final activeBook = reading?.primaryActiveBook;
    final topHobby = (hobby != null && hobby.activeHobbies.isNotEmpty)
        ? hobby.activeHobbies.first
        : null;

    return Scaffold(
      key: const Key('pippin_house_screen'),
      backgroundColor: AppColors.scaffoldBg(context),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AtmosphericSkyWash.domain(
              tint: AppColors.pippin,
              darkTint: AppColors.pippinLight,
            ),
          ),
          SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                SanctuaryHouseHeader(
                  backButtonKey: const Key('pippin_house_back_btn'),
                  title: l10n.tr('house_pippin_title'),
                  subtitle: l10n.tr('nest_pippin_subtitle'),
                  brandUpperLabel: l10n.tr('brand_nestin_upper'),
                ),
                const SizedBox(height: 26),

                // Tier 1+2: Current Reading / Hobby Focal Card + Perched Pippin
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _buildHeroProgressCard(
                      context,
                      l10n: l10n,
                      reading: reading,
                      activeBook: activeBook,
                      topHobby: topHobby,
                      pippinAccent: pippinAccent,
                      isDark: isDark,
                      disableAnimations: disableAnimations,
                    ),
                    SanctuaryPerchedBird(
                      birdKey: const Key('pippin_perched_mascot'),
                      assetPath: 'assets/mascots/sprites/pippin/reading.png',
                      fallbackIcon: Icons.menu_book_rounded,
                      fallbackColor: pippinAccent,
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                // Signature: 2-column side-by-side feature pair (Daily Inspiration + Nestin Discover)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _PippinFeatureCard(
                        cardKey: const Key('pippin_tool_inspiration'),
                        icon: Icons.format_quote_rounded,
                        iconColor: AppColors.serenAdaptive(context),
                        washTint: pippinAccent,
                        title: l10n.tr('house_pippin_inspiration_title'),
                        subtitle: l10n.tr('house_pippin_inspiration_sub'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const InspirationScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _PippinFeatureCard(
                        cardKey: const Key('pippin_tool_discover'),
                        icon: Icons.explore_outlined,
                        iconColor: pippinAccent,
                        washTint: pippinAccent,
                        title: l10n.tr('house_pippin_discover_title'),
                        subtitle: l10n.tr('house_pippin_discover_sub'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const NestinDiscoverScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                Padding(
                  padding: const EdgeInsets.only(left: 2, bottom: 8),
                  child: Text(
                    l10n.tr('house_pippin_section'),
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
                  rowKey: const Key('pippin_tool_reading'),
                  icon: Icons.menu_book_outlined,
                  iconColor: pippinAccent,
                  title: l10n.tr('house_pippin_reading_title'),
                  trailingValue: l10n.tr('house_pippin_reading_sub', {
                    'today': reading?.todayPagesRead ?? 0,
                    'goal': reading?.dailyPageGoal ?? 20,
                  }),
                  trailingTabular: true,
                  dividerIndent: 40,
                  onTap: () => ReadingTrackerSheet.show(context),
                ),
                SanctuaryHairlineRow(
                  rowKey: const Key('pippin_tool_hobby'),
                  icon: Icons.palette_outlined,
                  iconColor: AppColors.scoutAdaptive(context),
                  title: l10n.tr('house_pippin_hobby_title'),
                  trailingValue: l10n.tr('house_pippin_hobby_sub', {
                    'hours':
                        (hobby?.totalCumulativeHours ?? 0).toStringAsFixed(1),
                    'badges': hobby?.totalBadgesUnlocked ?? 0,
                  }),
                  trailingTabular: true,
                  dividerIndent: 40,
                  onTap: () => HobbyPracticeSheet.show(context),
                ),
                SanctuaryHairlineRow(
                  rowKey: const Key('pippin_tool_bucket'),
                  icon: Icons.outlined_flag_rounded,
                  iconColor: AppColors.twillAdaptive(context),
                  title: l10n.tr('house_pippin_bucket_title'),
                  trailingValue: l10n.tr('house_pippin_bucket_sub', {
                    'done': bucket?.completedCount ?? 0,
                    'total': bucket?.totalCount ?? 0,
                  }),
                  trailingTabular: true,
                  showDivider: false,
                  dividerIndent: 40,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const BucketListScreen(),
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

  Widget _buildHeroProgressCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required ReadingProvider? reading,
    required dynamic activeBook,
    required dynamic topHobby,
    required Color pippinAccent,
    required bool isDark,
    required bool disableAnimations,
  }) {
    final hasBook = activeBook != null;
    final hasHobby = topHobby != null;

    void openPrimary() {
      if (hasBook) {
        ReadingTrackerSheet.show(context);
      } else {
        HobbyPracticeSheet.show(context);
      }
    }

    return Container(
      key: const Key('pippin_house_hero_card'),
      decoration: AppColors.sanctuaryHeroForPippin(context, radius: 22),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: openPrimary,
            borderRadius: BorderRadius.circular(22),
            child: CustomPaint(
              painter: AtmosphericBackdropPainter(
                style: AtmosphericBackdropStyle.sunlitCanopy,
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
                      child: BirdStatusPill(
                        pillKey: const Key('pippin_hero_status_pill'),
                        label: hasBook
                            ? l10n.tr('house_pippin_hero_reading')
                            : l10n.tr('house_pippin_hero_hobby'),
                        dotColor: pippinAccent,
                        onTintedHero: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (hasBook) ...[
                      Padding(
                        padding: const EdgeInsets.only(right: 72),
                        child: Text(
                          activeBook.title as String,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.25,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        l10n.tr('house_pippin_page_progress', {
                          'current': activeBook.safeCurrentPage,
                          'total': activeBook.totalPages,
                          'streak': reading?.currentStreak ?? 0,
                        }),
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary(context),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: (activeBook.progressFraction as double)
                              .clamp(0.0, 1.0),
                          backgroundColor: AppColors.trackSurface(context),
                          valueColor:
                              AlwaysStoppedAnimation<Color>(pippinAccent),
                          minHeight: 4,
                        ),
                      ),
                    ] else if (hasHobby) ...[
                      Padding(
                        padding: const EdgeInsets.only(right: 72),
                        child: Text(
                          '${topHobby.iconEmoji} ${topHobby.name}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.25,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        l10n.tr('house_pippin_hobby_progress', {
                          'hours': (topHobby.totalHoursPracticed as double)
                              .toStringAsFixed(1),
                          'target': topHobby.targetHours,
                        }),
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary(context),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: (topHobby.progressToTarget as double)
                              .clamp(0.0, 1.0),
                          backgroundColor: AppColors.trackSurface(context),
                          valueColor:
                              AlwaysStoppedAnimation<Color>(pippinAccent),
                          minHeight: 4,
                        ),
                      ),
                    ] else ...[
                      Padding(
                        padding: const EdgeInsets.only(right: 72),
                        child: Text(
                          l10n.tr('house_pippin_hero_empty'),
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      key: const Key('pippin_hero_resume_btn'),
                      onPressed: openPrimary,
                      style: FilledButton.styleFrom(
                        backgroundColor: pippinAccent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(48, 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      icon: Icon(
                        hasBook
                            ? Icons.menu_book_rounded
                            : Icons.play_arrow_rounded,
                        size: 17,
                      ),
                      label: Text(
                        l10n.tr('house_pippin_resume_cta'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PippinFeatureCard extends StatelessWidget {
  final Key cardKey;
  final IconData icon;
  final Color iconColor;
  final Color washTint;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _PippinFeatureCard({
    required this.cardKey,
    required this.icon,
    required this.iconColor,
    required this.washTint,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Container(
      key: cardKey,
      constraints: const BoxConstraints(minHeight: 108),
      decoration: AppColors.sanctuaryHeroCardDecoration(context, radius: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    washTint.withValues(alpha: isDark ? 0.13 : 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, size: 22, color: iconColor),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.25,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
