import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../data/models/note_item.dart';
import '../../../data/models/alarm_category.dart';
import '../../../domain/notes/markdown_checklist_helper.dart';
import '../../../providers/note_provider.dart';
import '../../widgets/markdown_content_view.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../../widgets/swipe_action_card.dart';
import '../../widgets/linked_entities_section.dart';
import '../../../data/models/entity_link.dart';
import '../nest/bird_house_shared.dart';

class NotesListScreen extends StatefulWidget {
  final bool standalone;

  const NotesListScreen({super.key, this.standalone = false});

  @override
  State<NotesListScreen> createState() => _NotesListScreenState();
}

class _NotesListScreenState extends State<NotesListScreen> {
  int _tabIndex = 0; // 0 = Active, 1 = Pinned, 2 = Archived

  void _showNoteEditor({NoteItem? existing}) {
    final noteProvider = Provider.of<NoteProvider>(context, listen: false);
    final titleController = TextEditingController(text: existing?.title ?? '');
    final contentController = TextEditingController(text: existing?.content ?? '');
    AlarmCategory category =
        existing?.category ?? AlarmCategory.fromType(AlarmCategoryType.personal);
    bool isPreviewMode = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            void insertMarkdown(String prefix, [String suffix = '']) {
              final text = contentController.text;
              final selection = contentController.selection;
              final start = selection.start >= 0 ? selection.start : text.length;
              final end = selection.end >= 0 ? selection.end : text.length;
              final selectedText = text.substring(start, end);
              final replacement = '$prefix$selectedText$suffix';
              final newText = text.replaceRange(start, end, replacement);
              contentController.value = TextEditingValue(
                text: newText,
                selection: TextSelection.collapsed(
                    offset: start + prefix.length + selectedText.length),
              );
              setSheetState(() {});
            }

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.90,
              ),
              padding: EdgeInsets.only(
                top: 20,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              decoration: BoxDecoration(
                color: AppColors.sheetSurface(context),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.note_alt_rounded,
                                color: AppColors.adaptive(
                                  context,
                                  dark: AppColors.accent,
                                  light: AppColors.twillDark,
                                ),
                                size: 20),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            existing == null
                                ? ctx.l10n.tr('w4_notes_new')
                                : ctx.l10n.tr('w4_notes_edit'),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: Icon(Icons.close_rounded,
                            color: AppColors.textSecondary(context)),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Segmented Switcher: [Edit] vs [Live Preview]
                  Container(
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface(context),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setSheetState(() => isPreviewMode = false),
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: !isPreviewMode
                                    ? AppColors.accent
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.edit_outlined,
                                    size: 15,
                                    color: !isPreviewMode
                                        ? Colors.black
                                        : AppColors.textSecondary(context),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    ctx.l10n.tr('w4_notes_edit_md'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: !isPreviewMode
                                          ? Colors.black
                                          : AppColors.textSecondary(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setSheetState(() => isPreviewMode = true),
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isPreviewMode
                                    ? AppColors.accent
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.visibility_outlined,
                                    size: 15,
                                    color: isPreviewMode
                                        ? Colors.black
                                        : AppColors.textSecondary(context),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    ctx.l10n.tr('w4_notes_live_preview'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: isPreviewMode
                                          ? Colors.black
                                          : AppColors.textSecondary(context),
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
                  const SizedBox(height: 12),

                  // Title Field
                  TextField(
                    controller: titleController,
                    autofocus: existing == null && !isPreviewMode,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary(context),
                    ),
                    decoration: sanctuarySoftInputDecoration(
                      context,
                      focusColor: AppColors.twillAdaptive(context),
                      hintText: ctx.l10n.tr('w4_notes_hint_title'),
                      prefixIcon: Icons.title_rounded,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Content Editor OR Live Preview
                  Expanded(
                    child: isPreviewMode
                        ? Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.cardSurface(context),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: AppColors.border(context)),
                            ),
                            child: SingleChildScrollView(
                              child: contentController.text.trim().isEmpty
                                  ? Center(
                                      child: Padding(
                                        padding:
                                            const EdgeInsets.symmetric(vertical: 30),
                                        child: Text(
                                          'No content to preview yet.\nSwitch to "Edit Markdown" to start typing.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              color: AppColors.textMuted(context),
                                              fontSize: 12),
                                        ),
                                      ),
                                    )
                                  : MarkdownContentView(
                                      content: contentController.text,
                                      isCompact: false,
                                      onChecklistToggle: (lineIndex) {
                                        final updated =
                                            MarkdownChecklistHelper
                                                .toggleChecklistAtLine(
                                          contentController.text,
                                          lineIndex,
                                        );
                                        if (updated != null) {
                                          HapticFeedback.selectionClick();
                                          contentController.text = updated;
                                          setSheetState(() {});
                                        }
                                      },
                                    ),
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Quick Markdown Toolbar
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.cardSurface(context),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      _toolbarButton('H#', () => insertMarkdown('### ')),
                                      _toolbarButton('B', () => insertMarkdown('**', '**'), isBold: true),
                                      _toolbarButton('I', () => insertMarkdown('*', '*'), isItalic: true),
                                      _toolbarButton('•', () => insertMarkdown('- ')),
                                      _toolbarButton('1.', () => insertMarkdown('1. ')),
                                      _toolbarButton('☐', () => insertMarkdown('- [ ] ')),
                                      _toolbarButton('`code`', () => insertMarkdown('`', '`')),
                                      _toolbarButton('"', () => insertMarkdown('> ')),
                                      _toolbarButton('---', () => insertMarkdown('\n---\n')),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),

                              // Text Field
                              Expanded(
                                child: TextField(
                                  controller: contentController,
                                  maxLines: null,
                                  expands: true,
                                  textAlignVertical: TextAlignVertical.top,
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textPrimary(context),
                                      height: 1.45),
                                  decoration: sanctuarySoftInputDecoration(
                                    context,
                                    focusColor:
                                        AppColors.twillAdaptive(context),
                                    hintText:
                                        ctx.l10n.tr('w4_notes_hint_body'),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 12),

                  // Category Selector
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: AlarmCategory.predefined.map((cat) {
                        final isSelected = category.type == cat.type;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            selected: isSelected,
                            label: Text(cat.name),
                            selectedColor: cat.color.withValues(alpha: 0.22),
                            backgroundColor: AppColors.recessedSurface(context),
                            showCheckmark: false,
                            side: BorderSide.none,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? cat.color
                                  : AppColors.textSecondary(context),
                              fontWeight:
                                  isSelected ? FontWeight.w700 : FontWeight.w500,
                              fontSize: 12,
                            ),
                            onSelected: (val) {
                              if (val) setSheetState(() => category = cat);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (existing != null) ...[
                    LinkedEntitiesSection(
                      entityType: LinkEntityType.note,
                      entityId: existing.id,
                      entityTitle:
                          existing.title.isEmpty ? 'Note' : existing.title,
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Save Button
                  ElevatedButton(
                    onPressed: () {
                      final t = titleController.text.trim();
                      final c = contentController.text.trim();
                      if (t.isNotEmpty || c.isNotEmpty) {
                        final now = DateTime.now();

                        if (existing == null) {
                          noteProvider.addNote(
                            NoteItem(
                              id: const Uuid().v4(),
                              title: t,
                              content: c,
                              category: category,
                              createdAt: now,
                              updatedAt: now,
                            ),
                          );
                        } else {
                          noteProvider.updateNote(
                            existing.copyWith(
                              title: t,
                              content: c,
                              category: category,
                              updatedAt: now,
                            ),
                          );
                        }
                        Navigator.of(context).pop();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      ctx.l10n.tr('w4_notes_save'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _toolbarButton(String label, VoidCallback onTap,
      {bool isBold = false, bool isItalic = false}) {
    return Builder(
      builder: (context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: AppColors.elevatedSurface(context),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
              fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
              color: AppColors.textPrimary(context),
              fontFamily: label.contains('code') ? 'monospace' : null,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChecklistProgressPill(ChecklistSummary summary) {
    final allDone = summary.isAllComplete;

    return Builder(
      builder: (context) {
        final emerald = AppColors.adaptive(
          context,
          dark: AppColors.pippin,
          light: AppColors.pippinDark,
        );
        final neutralTint = AppColors.textSecondary(context);
        final neutralFg = AppColors.textPrimary(context);
        final tint = allDone ? emerald : neutralTint;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                allDone ? Icons.check_circle_rounded : Icons.check_box_outlined,
                size: 11,
                color: allDone ? emerald : neutralFg,
              ),
              const SizedBox(width: 3),
              Text(
                '${summary.completed}/${summary.total}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: allDone ? emerald : neutralFg,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _noteLabel(NoteItem note) {
    final trimmed = note.title.trim();
    return trimmed.isNotEmpty ? trimmed : 'Untitled note';
  }

  Future<void> _togglePinWithUndo(
    BuildContext context,
    NoteProvider provider,
    NoteItem note,
  ) async {
    final snapshot = note;
    final originalIndex = provider.indexOfNote(note.id);
    await provider.togglePin(note.id);
    if (!context.mounted) return;
    final label = _noteLabel(note);
    showUndoSnackBar(
      context: context,
      message: note.isPinned ? 'Unpinned "$label"' : 'Pinned "$label"',
      color: AppColors.accent,
      icon: note.isPinned
          ? Icons.push_pin_outlined
          : Icons.push_pin_rounded,
      onUndo: () => provider.restoreNote(snapshot, index: originalIndex),
    );
  }

  Future<void> _toggleArchiveWithUndo(
    BuildContext context,
    NoteProvider provider,
    NoteItem note,
  ) async {
    final snapshot = note;
    final originalIndex = provider.indexOfNote(note.id);
    await provider.toggleArchive(note.id);
    if (!context.mounted) return;
    final label = _noteLabel(note);
    showUndoSnackBar(
      context: context,
      message: note.isArchived ? 'Restored "$label"' : 'Archived "$label"',
      color: note.isArchived ? AppColors.success : AppColors.accent,
      icon: note.isArchived
          ? Icons.unarchive_outlined
          : Icons.archive_outlined,
      onUndo: () => provider.restoreNote(snapshot, index: originalIndex),
    );
  }

  Future<void> _deleteNoteWithUndo(
    BuildContext context,
    NoteProvider provider,
    NoteItem note,
  ) async {
    final snapshot = note;
    final originalIndex = provider.indexOfNote(note.id);
    await provider.deleteNote(note.id);
    if (!context.mounted) return;
    final label = _noteLabel(note);
    showUndoSnackBar(
      context: context,
      message: 'Deleted "$label"',
      color: AppColors.error,
      icon: Icons.delete_outline_rounded,
      onUndo: () => provider.restoreNote(snapshot, index: originalIndex),
    );
  }

  Widget _buildFilterTab(String label, int index) {
    final isSelected = _tabIndex == index;
    return Builder(
      builder: (context) {
        final twillAccent = AppColors.twillAdaptive(context);
        final isDark = AppColors.isDark(context);
        return InkWell(
          onTap: () => setState(() => _tabIndex = index),
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? twillAccent
                  : (isDark ? AppColors.darkCard : AppColors.lightCard),
              borderRadius: BorderRadius.circular(999),
              border: !isSelected && !isDark
                  ? Border.all(
                      color: AppColors.lightCardEdgeHairline,
                      width: 0.5,
                    )
                  : null,
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color:
                    isSelected ? Colors.white : AppColors.textPrimary(context),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final twillAccent = AppColors.twillAdaptive(context);
    final noteProvider = Provider.of<NoteProvider>(context);
    final activeNotes = noteProvider.activeNotes;
    final pinnedNotes = noteProvider.pinnedNotes;
    final archivedNotes = noteProvider.archivedNotes;
    final notes = switch (_tabIndex) {
      1 => pinnedNotes,
      2 => archivedNotes,
      _ => activeNotes,
    };
    final isArchivedView = _tabIndex == 2;

    final mainContent = Column(
      children: [
        if (widget.standalone)
          SanctuaryInnerHeader(
            backButtonKey: const Key('notes_back_btn'),
            title: l10n.tr('tab_notes'),
            actions: [
              sanctuarySculptedAddButton(
                context: context,
                buttonKey: const Key('notes_header_add_btn'),
                accentColor: twillAccent,
                tooltip: l10n.tr('w4_notes_new'),
                onPressed: () => _showNoteEditor(),
              ),
            ],
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: _buildFilterTab(
                  l10n.tr('active_2', {'activeNotes_length': activeNotes.length}),
                  0,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildFilterTab(
                  '${l10n.tr('w4_notes_filter_pinned')} (${pinnedNotes.length})',
                  1,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildFilterTab(
                  l10n.tr('archived', {'archivedNotes_length': archivedNotes.length}),
                  2,
                ),
              ),
              if (!widget.standalone) ...[
                const SizedBox(width: 4),
                sanctuarySculptedAddButton(
                  context: context,
                  buttonKey: const Key('notes_header_add_btn'),
                  accentColor: twillAccent,
                  tooltip: l10n.tr('w4_notes_new'),
                  onPressed: () => _showNoteEditor(),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: notes.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isArchivedView
                            ? Icons.archive_outlined
                            : Icons.notes_rounded,
                        size: 46,
                        color: twillAccent,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isArchivedView
                            ? l10n.tr('no_archived_notes')
                            : l10n.tr('w4_notes_empty_active'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isArchivedView
                            ? l10n.tr('swipe_left_on_any_active_note')
                            : l10n.tr('w4_notes_empty_sub'),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                  itemCount: notes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    final checklistSummary = note.checklistSummary;
                    final hasMarkdown = note.content.contains('#') ||
                        note.content.contains('*') ||
                        note.content.contains('`') ||
                        checklistSummary.hasItems ||
                        note.content.contains('> ');

                    return SwipeActionCard(
                      key: ValueKey('note_swipe_${note.id}'),
                      dismissKey: ValueKey('note_${note.id}_${note.isArchived}'),
                      borderRadius: 20,
                      swipeRightStyle: isArchivedView
                          ? SwipeActionStyle(
                              label: l10n.tr('restore'),
                              icon: Icons.unarchive_outlined,
                              color: AppColors.sageAdaptive(context),
                            )
                          : SwipeActionStyle(
                              label: note.isPinned
                                  ? l10n.tr('unpin')
                                  : l10n.tr('pin'),
                              icon: note.isPinned
                                  ? Icons.push_pin_outlined
                                  : Icons.push_pin_rounded,
                              color: twillAccent,
                            ),
                      swipeLeftStyle: isArchivedView
                          ? SwipeActionStyle(
                              label: l10n.tr('delete'),
                              icon: Icons.delete_outline_rounded,
                              color: AppColors.rooAdaptive(context),
                            )
                          : SwipeActionStyle(
                              label: l10n.tr('archive'),
                              icon: Icons.archive_outlined,
                              color: twillAccent,
                            ),
                      onSwipeRight: () => isArchivedView
                          ? _toggleArchiveWithUndo(context, noteProvider, note)
                          : _togglePinWithUndo(context, noteProvider, note),
                      onSwipeLeft: () => isArchivedView
                          ? _deleteNoteWithUndo(context, noteProvider, note)
                          : _toggleArchiveWithUndo(context, noteProvider, note),
                      child: Container(
                        key: ValueKey('note_card_${note.id}'),
                        decoration: sanctuarySurfaceDecoration(
                          context,
                          radius: 20,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          child: InkWell(
                            onTap: () => _showNoteEditor(existing: note),
                            borderRadius: BorderRadius.circular(20),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            BirdStatusPill(
                                              label: l10n.categoryName(
                                                note.category.type,
                                              ),
                                              dotColor: note.category.color,
                                            ),
                                            if (hasMarkdown)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: twillAccent.withValues(
                                                    alpha: 0.14,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    999,
                                                  ),
                                                ),
                                                child: Text(
                                                  'M↓',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: twillAccent,
                                                  ),
                                                ),
                                              ),
                                            if (checklistSummary.hasItems)
                                              _buildChecklistProgressPill(
                                                checklistSummary,
                                              ),
                                          ],
                                        ),
                                      ),
                                      if (!isArchivedView)
                                        IconButton(
                                          icon: Icon(
                                            note.isPinned
                                                ? Icons.push_pin_rounded
                                                : Icons.push_pin_outlined,
                                            size: 18,
                                            color: note.isPinned
                                                ? twillAccent
                                                : AppColors.textSecondary(
                                                    context,
                                                  ),
                                          ),
                                          onPressed: () =>
                                              noteProvider.togglePin(note.id),
                                          visualDensity: VisualDensity.compact,
                                        )
                                      else
                                        IconButton(
                                          icon: Icon(
                                            Icons.unarchive_outlined,
                                            size: 18,
                                            color: AppColors.sageAdaptive(
                                              context,
                                            ),
                                          ),
                                          onPressed: () =>
                                              _toggleArchiveWithUndo(
                                            context,
                                            noteProvider,
                                            note,
                                          ),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                      IconButton(
                                        icon: Icon(
                                          Icons.delete_outline_rounded,
                                          size: 18,
                                          color: AppColors.textSecondary(
                                            context,
                                          ),
                                        ),
                                        onPressed: () => _deleteNoteWithUndo(
                                          context,
                                          noteProvider,
                                          note,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    ],
                                  ),
                                  if (note.title.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      note.title,
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                  if (note.content.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    MarkdownContentView(
                                      content: note.content,
                                      isCompact: true,
                                      maxLines: 4,
                                      onChecklistToggle: (lineIndex) {
                                        HapticFeedback.selectionClick();
                                        noteProvider.toggleChecklistItem(
                                          note.id,
                                          lineIndex,
                                        );
                                      },
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );

    if (!widget.standalone) {
      return Scaffold(
        backgroundColor: AppColors.scaffoldBg(context),
        body: mainContent,
      );
    }

    return Scaffold(
      key: const Key('notes_list_screen'),
      backgroundColor: AppColors.scaffoldBg(context),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AtmosphericSkyWash.domain(
              tint: AppColors.twill,
              darkTint: AppColors.twillLight,
            ),
          ),
          SafeArea(child: mainContent),
        ],
      ),
    );
  }
}
