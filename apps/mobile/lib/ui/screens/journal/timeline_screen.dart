import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/journal_provider.dart';
import '../../../providers/settings_provider.dart';
import '../nest/bird_house_shared.dart';

class TimelineScreen extends StatelessWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final echoAccent = AppColors.echoAdaptive(context);
    final journalProvider = Provider.of<JournalProvider>(context);
    final settings = Provider.of<SettingsProvider>(context);
    final timelineItems = journalProvider.getUnifiedTimeline();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg(context),
      body: timelineItems.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 32,
                  ),
                  decoration: sanctuarySurfaceDecoration(context, radius: 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: echoAccent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.timeline_rounded,
                          size: 24,
                          color: echoAccent,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.tr('w4_timeline_empty'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary(context),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.tr('w4_timeline_empty_sub'),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary(context),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: timelineItems.length,
              itemBuilder: (context, index) {
                final item = timelineItems[index];
                final isLast = index == timelineItems.length - 1;
                final matchingEntry = journalProvider.findEntryById(item.id);
                final isLocked =
                    matchingEntry != null && settings.isEntryLocked(matchingEntry);
                final nodeColor = matchingEntry != null ? echoAccent : item.color;

                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Timeline 0.5dp vertical hairline spine & borderless amber-walnut node
                      Column(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: nodeColor.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(item.icon, size: 16, color: nodeColor),
                          ),
                          if (!isLast)
                            Expanded(
                              child: Container(
                                width: 0.5,
                                color: AppColors.hairline(context),
                                margin: const EdgeInsets.symmetric(vertical: 4),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 14),

                      // Borderless 20dp Content Card
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Container(
                            padding: const EdgeInsets.all(15),
                            decoration: sanctuarySurfaceDecoration(context, radius: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: BirdStatusPill(
                                          label: item.typeTag,
                                          dotColor: nodeColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      DateFormat('MMM d, yyyy').format(item.date),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                        color: AppColors.textSecondary(context),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  isLocked
                                      ? l10n.tr('w4_timeline_locked_title')
                                      : item.title,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary(context),
                                  ),
                                ),
                                if (isLocked) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    l10n.tr('w4_timeline_locked_sub'),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary(context),
                                      height: 1.4,
                                    ),
                                  ),
                                ] else if (item.description.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    item.description,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textPrimary(context),
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

