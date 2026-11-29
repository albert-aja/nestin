import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/entity_link.dart';
import '../../providers/automation_provider.dart';
import '../../providers/before_you_go_provider.dart';
import '../../providers/bucket_list_provider.dart';
import '../../providers/calendar_provider.dart';
import '../../providers/cross_module_link_provider.dart';
import '../../providers/hobby_provider.dart';
import '../../providers/journal_provider.dart';
import '../../providers/medication_provider.dart';
import '../../providers/note_provider.dart';
import '../../providers/reading_provider.dart';
import '../../providers/reminder_provider.dart';
import '../../providers/task_provider.dart';

class _LinkCandidate {
  final LinkEntityType type;
  final String id;
  final String title;

  const _LinkCandidate({
    required this.type,
    required this.id,
    required this.title,
  });
}

/// Embeddable cross-module linking bar ("Link Everything") usable inside any
/// Task, Calendar Event, Note, Reminder, Journal Entry, Hobby, or Checklist sheet.
class LinkedEntitiesSection extends StatelessWidget {
  final LinkEntityType entityType;
  final String entityId;
  final String entityTitle;

  const LinkedEntitiesSection({
    super.key,
    required this.entityType,
    required this.entityId,
    required this.entityTitle,
  });

  @override
  Widget build(BuildContext context) {
    CrossModuleLinkProvider? linkProvider;
    try {
      linkProvider = Provider.of<CrossModuleLinkProvider>(context);
    } catch (_) {
      return const SizedBox.shrink();
    }

    final l10n = context.l10n;
    final isDark = AppColors.isDark(context);
    final links = linkProvider.linksFor(entityType, entityId);
    final scoutAccent = AppColors.scoutAdaptive(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.recessedSurface(context),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.hub_outlined, size: 16, color: scoutAccent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.tr('roo_p5_linked_header'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: scoutAccent,
                  minimumSize: const Size(48, 40),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                ),
                icon: const Icon(Icons.add_link_rounded, size: 16),
                label: Text(
                  l10n.tr('roo_p5_link_item'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: () => _openLinkPicker(context, linkProvider!),
              ),
            ],
          ),
          if (links.isEmpty)
            Text(
              l10n.tr('roo_p5_linked_empty'),
              style: TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary(context),
              ),
            )
          else ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: links.map((ref) {
                return Container(
                  padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
                  decoration: BoxDecoration(
                    color: scoutAccent.withValues(alpha: isDark ? 0.18 : 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _iconForType(ref.entityType),
                        size: 13,
                        color: scoutAccent,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${ref.entityType.familyLabel} · ${ref.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: () => linkProvider!.removeLink(ref.linkId),
                        borderRadius: BorderRadius.circular(999),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  void _openLinkPicker(
    BuildContext context,
    CrossModuleLinkProvider linkProvider,
  ) {
    final l10n = context.l10n;
    final candidates = _gatherCandidates(context, l10n);
    var filterType = LinkEntityType.task;
    LinkEntityType? selectedFilter;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheetSurface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final visible = candidates.where((c) {
            if (c.type == entityType && c.id == entityId) return false;
            if (selectedFilter != null && c.type != selectedFilter) {
              return false;
            }
            return true;
          }).toList();

          return SafeArea(
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.72,
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: AppColors.scrimHandle(ctx),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Text(
                    l10n.tr('roo_p5_link_to_title', {'title': entityTitle}),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary(ctx),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: Text(l10n.tr('all')),
                          selected: selectedFilter == null,
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                          onSelected: (_) =>
                              setSheetState(() => selectedFilter = null),
                        ),
                        const SizedBox(width: 6),
                        ...LinkEntityType.values.map((t) {
                          filterType = t;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(filterType.label),
                              selected: selectedFilter == t,
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                              onSelected: (_) =>
                                  setSheetState(() => selectedFilter = t),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: visible.isEmpty
                        ? Center(
                            child: Text(
                              l10n.tr('roo_p5_no_linkable_items'),
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary(ctx),
                              ),
                            ),
                          )
                        : ListView.builder(
                            itemCount: visible.length,
                            itemBuilder: (_, index) {
                              final c = visible[index];
                              return ListTile(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                leading: Icon(
                                  _iconForType(c.type),
                                  color: AppColors.scoutAdaptive(ctx),
                                ),
                                title: Text(
                                  c.title,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                subtitle: Text(
                                  '${c.type.familyLabel} · ${c.type.label}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary(ctx),
                                  ),
                                ),
                                onTap: () async {
                                  await linkProvider.addLink(
                                    sourceType: entityType,
                                    sourceId: entityId,
                                    sourceTitle: entityTitle,
                                    targetType: c.type,
                                    targetId: c.id,
                                    targetTitle: c.title,
                                  );
                                  if (ctx.mounted) Navigator.pop(ctx);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  List<_LinkCandidate> _gatherCandidates(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final out = <_LinkCandidate>[];

    T? safeRead<T>() {
      try {
        return Provider.of<T>(context, listen: false);
      } catch (_) {
        return null;
      }
    }

    final calendar = safeRead<CalendarProvider>();
    if (calendar != null) {
      for (final e in calendar.events) {
        out.add(_LinkCandidate(
          type: LinkEntityType.calendarEvent,
          id: e.id,
          title: e.title,
        ));
      }
    }

    final tasks = safeRead<TaskProvider>();
    if (tasks != null) {
      for (final t in tasks.tasks) {
        out.add(_LinkCandidate(
          type: LinkEntityType.task,
          id: t.id,
          title: t.title,
        ));
      }
    }

    final notes = safeRead<NoteProvider>();
    if (notes != null) {
      for (final n in notes.notes) {
        out.add(_LinkCandidate(
          type: LinkEntityType.note,
          id: n.id,
          title: n.title.isEmpty ? l10n.tr('roo_p5_untitled_note') : n.title,
        ));
      }
    }

    final reminders = safeRead<ReminderProvider>();
    if (reminders != null) {
      for (final r in reminders.reminders) {
        out.add(_LinkCandidate(
          type: LinkEntityType.reminder,
          id: r.id,
          title: r.title,
        ));
      }
    }

    final journal = safeRead<JournalProvider>();
    if (journal != null) {
      for (final j in journal.journalEntries) {
        out.add(_LinkCandidate(
          type: LinkEntityType.journalEntry,
          id: j.id,
          title: j.title.isEmpty ? l10n.tr('roo_p5_journal_entry_fallback') : j.title,
        ));
      }
      for (final m in journal.memories) {
        out.add(_LinkCandidate(
          type: LinkEntityType.memory,
          id: m.id,
          title: m.title,
        ));
      }
    }

    final meds = safeRead<MedicationProvider>();
    if (meds != null) {
      for (final m in meds.medications) {
        out.add(_LinkCandidate(
          type: LinkEntityType.medication,
          id: m.id,
          title: m.name,
        ));
      }
    }

    final hobbies = safeRead<HobbyProvider>();
    if (hobbies != null) {
      for (final h in hobbies.hobbies) {
        out.add(_LinkCandidate(
          type: LinkEntityType.hobby,
          id: h.id,
          title: h.name,
        ));
      }
    }

    final reading = safeRead<ReadingProvider>();
    if (reading != null) {
      for (final b in reading.items) {
        out.add(_LinkCandidate(
          type: LinkEntityType.readingBook,
          id: b.id,
          title: b.title,
        ));
      }
    }

    final bucket = safeRead<BucketListProvider>();
    if (bucket != null) {
      for (final item in bucket.items) {
        out.add(_LinkCandidate(
          type: LinkEntityType.bucketList,
          id: item.id,
          title: item.title,
        ));
      }
    }

    final byg = safeRead<BeforeYouGoProvider>();
    if (byg != null) {
      for (final p in byg.presets) {
        out.add(_LinkCandidate(
          type: LinkEntityType.beforeYouGoPreset,
          id: p.id,
          title: p.name,
        ));
      }
    }

    final auto = safeRead<AutomationProvider>();
    if (auto != null) {
      for (final r in auto.rules) {
        out.add(_LinkCandidate(
          type: LinkEntityType.automationRule,
          id: r.id,
          title: r.name,
        ));
      }
    }

    return out;
  }

  IconData _iconForType(LinkEntityType type) {
    switch (type) {
      case LinkEntityType.calendarEvent:
        return Icons.event_rounded;
      case LinkEntityType.task:
        return Icons.check_circle_outline_rounded;
      case LinkEntityType.note:
        return Icons.sticky_note_2_outlined;
      case LinkEntityType.reminder:
        return Icons.notifications_active_outlined;
      case LinkEntityType.journalEntry:
        return Icons.book_outlined;
      case LinkEntityType.memory:
        return Icons.photo_album_outlined;
      case LinkEntityType.hobby:
        return Icons.palette_outlined;
      case LinkEntityType.readingBook:
        return Icons.menu_book_rounded;
      case LinkEntityType.bucketList:
        return Icons.explore_rounded;
      case LinkEntityType.medication:
        return Icons.medication_outlined;
      case LinkEntityType.beforeYouGoPreset:
        return Icons.backpack_outlined;
      case LinkEntityType.automationRule:
        return Icons.auto_awesome_rounded;
    }
  }
}
