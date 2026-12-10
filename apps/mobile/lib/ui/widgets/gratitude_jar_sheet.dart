import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/gratitude_pebble.dart';
import '../../data/models/journal_entry.dart';
import '../../providers/journal_provider.dart';
import '../screens/echo/gratitude_jar_screen.dart';
import '../screens/nest/bird_house_shared.dart';

export '../screens/echo/gratitude_jar_screen.dart'
    show EchoGratitudeJarVisual, GratitudeJarScreen;

/// Compact interactive Echo card displayed in [DiaryEntriesScreen] showing the
/// accumulated gratitude pebbles and pushing full-screen [GratitudeJarScreen] on tap.
class GratitudeJarCard extends StatelessWidget {
  final VoidCallback? onCreateReflection;
  final void Function(GratitudePebble pebble)? onOpenEntry;

  const GratitudeJarCard({
    super.key,
    this.onCreateReflection,
    this.onOpenEntry,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pebbles = Provider.of<JournalProvider>(
      context,
    ).getGratitudePebbles();
    final accentInk = AppColors.echoAdaptive(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: sanctuarySurfaceDecoration(
        context,
        radius: 20,
        lightBaseColor: const Color(0xFFFDF8F0),
        darkBaseColor: const Color(0xFF28231E),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => GratitudeJarScreen.push(
            context,
            onCreateReflection: onCreateReflection,
            onOpenEntry: onOpenEntry,
          ),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                EchoGratitudeJarVisual(
                  pebbles: pebbles,
                  width: 66,
                  height: 80,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            l10n.tr('echo_gratitude_jar'),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: accentInk,
                              letterSpacing: 0.8,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              l10n.tr('msg_2', {
                                'pebbles_length': pebbles.length,
                                'pebbles_pebbles': pebbles.length == 1
                                    ? l10n.tr('w4_jar_unit_one')
                                    : l10n.tr('w4_jar_unit_many'),
                              }),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: accentInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        pebbles.isEmpty
                            ? l10n.tr('drop_your_first_gratitude_note_to')
                            : l10n.tr('tap_to_shake_pick_a_bright'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      if (pebbles.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          '“${pebbles.first.note}”',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 18,
                        color: accentInk,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.tr('shake'),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: accentInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Backward-compatible wrapper delegating to the promoted full-screen
/// [GratitudeJarScreen] so existing callers and widget tests keep working.
class GratitudeJarSheet extends StatelessWidget {
  final JournalMood? triggeredByMood;
  final bool autoShake;
  final Random? random;
  final VoidCallback? onCreateReflection;
  final void Function(GratitudePebble pebble)? onOpenEntry;

  const GratitudeJarSheet({
    super.key,
    this.triggeredByMood,
    this.autoShake = false,
    this.random,
    this.onCreateReflection,
    this.onOpenEntry,
  });

  static Future<void> show(
    BuildContext context, {
    JournalMood? triggeredByMood,
    bool autoShake = false,
    Random? random,
    VoidCallback? onCreateReflection,
    void Function(GratitudePebble pebble)? onOpenEntry,
  }) {
    return GratitudeJarScreen.push(
      context,
      triggeredByMood: triggeredByMood,
      autoShake: autoShake,
      random: random,
      onCreateReflection: onCreateReflection,
      onOpenEntry: onOpenEntry,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GratitudeJarScreen(
      triggeredByMood: triggeredByMood,
      autoShake: autoShake,
      random: random,
      onCreateReflection: onCreateReflection,
      onOpenEntry: onOpenEntry,
    );
  }
}
