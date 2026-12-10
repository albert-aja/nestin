import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/memory_item.dart';
import '../../../providers/journal_provider.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../../widgets/throwback_section.dart';
import '../nest/bird_house_shared.dart';

class MemoriesScreen extends StatelessWidget {
  final bool standalone;

  const MemoriesScreen({super.key, this.standalone = false});

  void _showAddMemoryDialog(BuildContext context) {
    final l10n = context.l10n;
    final echoAccent = AppColors.echoAdaptive(context);
    final titleController = TextEditingController();
    final descController = TextEditingController();
    bool isMilestone = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              padding: EdgeInsets.only(
                top: 20,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: AppColors.sheetSurface(context),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.tr('w4_mem_preserve'),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleController,
                      autofocus: true,
                      decoration: sanctuarySoftInputDecoration(
                        context,
                        focusColor: echoAccent,
                        labelText: l10n.tr('w4_mem_title_label'),
                        prefixIcon: Icons.star_outline_rounded,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descController,
                      maxLines: 3,
                      decoration: sanctuarySoftInputDecoration(
                        context,
                        focusColor: echoAccent,
                        labelText: l10n.tr('w4_mem_desc_label'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.tr('w4_mem_milestone_toggle'),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                        ),
                        sanctuarySwitch(
                          context: context,
                          activeTrackColor: echoAccent,
                          value: isMilestone,
                          onChanged: (val) => setState(() => isMilestone = val),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () {
                        final t = titleController.text.trim();
                        if (t.isNotEmpty) {
                          Provider.of<JournalProvider>(context, listen: false).addMemory(
                            MemoryItem(
                              id: const Uuid().v4(),
                              title: t,
                              description: descController.text.trim(),
                              date: DateTime.now(),
                              isMilestone: isMilestone,
                              createdAt: DateTime.now(),
                            ),
                          );
                          Navigator.of(ctx).pop();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: echoAccent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(
                        l10n.tr('w4_mem_preserve'),
                        style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final echoAccent = AppColors.echoAdaptive(context);
    final journalProvider = Provider.of<JournalProvider>(context);
    final memories = journalProvider.memories;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg(context),
      body: Stack(
        children: [
          if (standalone)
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
            top: standalone,
            bottom: false,
            child: Column(
              children: [
                SanctuaryInnerHeader(
                  title: l10n.tr('tab_memories'),
                  showBackButton: standalone,
                  actions: [
                    sanctuarySculptedAddButton(
                      context: context,
                      buttonKey: const Key('memories_header_add_btn'),
                      accentColor: echoAccent,
                      tooltip: l10n.tr('w4_mem_preserve'),
                      onPressed: () => _showAddMemoryDialog(context),
                    ),
                  ],
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    children: [
                      const ThrowbackSection(),
                      if (memories.isEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 36,
                          ),
                          decoration: sanctuarySurfaceDecoration(context, radius: 20),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: echoAccent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  Icons.auto_awesome_outlined,
                                  size: 24,
                                  color: echoAccent,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                l10n.tr('w4_mem_empty'),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary(context),
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.tr('w4_mem_empty_sub'),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary(context),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      else
                        ...memories.map((mem) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: sanctuarySurfaceDecoration(context, radius: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      mem.isMilestone
                                          ? Icons.star_rounded
                                          : Icons.bookmark_outline_rounded,
                                      color: echoAccent,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        DateFormat('MMMM d, yyyy').format(mem.date),
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                          color: AppColors.textSecondary(context),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: AppColors.textSecondary(context),
                                      ),
                                      onPressed: () =>
                                          journalProvider.deleteMemory(mem.id),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  mem.title,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary(context),
                                  ),
                                ),
                                if (mem.description.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    mem.description,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: AppColors.textSecondary(context),
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                                if (mem.tags.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: mem.tags.map((tag) {
                                      return BirdStatusPill(
                                        label: tag,
                                        dotColor: echoAccent,
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

