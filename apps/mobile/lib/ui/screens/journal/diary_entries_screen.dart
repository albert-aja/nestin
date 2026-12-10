import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../data/models/journal_entry.dart';
import '../../../data/models/journal_prompt.dart';
import '../../../domain/security/diary_lock_helper.dart';
import '../../../providers/journal_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../widgets/sanctuary_primitives.dart';
import '../../widgets/swipe_action_card.dart';
import '../../widgets/throwback_section.dart';
import '../../widgets/gratitude_jar_sheet.dart';
import '../../widgets/journal_prompt_carousel.dart';
import '../../widgets/security_pin_gate_sheet.dart';
import '../nest/bird_house_shared.dart';

class DiaryEntriesScreen extends StatefulWidget {
  final bool standalone;
  final String? initialOpenEntryId;

  const DiaryEntriesScreen({
    super.key,
    this.standalone = false,
    this.initialOpenEntryId,
  });

  @override
  State<DiaryEntriesScreen> createState() => _DiaryEntriesScreenState();
}

class _DiaryEntriesScreenState extends State<DiaryEntriesScreen> {
  SettingsProvider? _settingsProvider;

  @override
  void initState() {
    super.initState();
    if (widget.standalone || widget.initialOpenEntryId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final settings = tryReadProvider<SettingsProvider>(context);
        _settingsProvider = settings;
        if (widget.standalone) {
          settings?.notifyDiaryEntered();
        }
        final entryId = widget.initialOpenEntryId;
        if (entryId == null) return;
        final journal = tryReadProvider<JournalProvider>(context);
        final entry = journal?.findEntryById(entryId);
        if (entry == null) return;
        if (settings != null && settings.isEntryLocked(entry)) {
          final ok = await SecurityPinGateSheet.verifyEntryOrPrompt(
            context,
            entry,
          );
          if (!ok || !mounted) return;
        }
        _showAddEntryDialog(context, existing: entry);
      });
    }
  }

  @override
  void dispose() {
    if (widget.standalone) {
      _settingsProvider?.notifyDiaryLeft();
    }
    super.dispose();
  }

  Color _moodColor(BuildContext context, JournalMood mood) {
    return switch (mood) {
      JournalMood.low || JournalMood.tough => AppColors.rooAdaptive(context),
      JournalMood.neutral => AppColors.echoAdaptive(context),
      JournalMood.good || JournalMood.great => AppColors.sageAdaptive(context),
    };
  }

  IconData _moodIcon(JournalMood mood) {
    return switch (mood) {
      JournalMood.low => Icons.sentiment_dissatisfied_outlined,
      JournalMood.tough => Icons.cloud_outlined,
      JournalMood.neutral => Icons.sentiment_neutral_outlined,
      JournalMood.good => Icons.wb_sunny_outlined,
      JournalMood.great => Icons.auto_awesome_outlined,
    };
  }

  void _showAddEntryDialog(
    BuildContext context, {
    JournalEntry? existing,
    JournalPrompt? initialPrompt,
  }) {
    final parentContext = context;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _DiaryEntryEditorSheet(
        existing: existing,
        initialPrompt: initialPrompt,
        buildEntryLockConfigSection: _buildEntryLockConfigSection,
        onLowOrToughMoodSaved: (mood, provider) {
          if (!parentContext.mounted) return;
          GratitudeJarScreen.push(
            parentContext,
            triggeredByMood: mood,
            autoShake: true,
            onCreateReflection: () => _showAddEntryDialog(parentContext),
            onOpenEntry: (pebble) {
              final linked = provider.findEntryById(pebble.entryId);
              if (linked != null && parentContext.mounted) {
                _showAddEntryDialog(parentContext, existing: linked);
              }
            },
          );
        },
      ),
    );
  }

  Widget _buildEntryLockConfigSection({
    required BuildContext context,
    required bool useCustomLock,
    required DiaryLockType? customLockType,
    required bool hasConfiguredCustomSecret,
    required TextEditingController customClueController,
    required ValueChanged<bool> onScopeChanged,
    required VoidCallback onConfigureCustomLock,
  }) {
    final l10n = context.l10n;
    final accentInk = AppColors.echoAdaptive(context);
    final successInk = AppColors.sageAdaptive(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: sanctuarySurfaceDecoration(
        context,
        radius: 16,
        lightBaseColor: const Color(0xFFFDFBF8),
        darkBaseColor: const Color(0xFF282624),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.tr('w4_diary_lock_method'),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.textSecondary(context),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: Text(l10n.tr('w4_diary_global_lock')),
                selected: !useCustomLock,
                selectedColor: accentInk,
                backgroundColor: AppColors.recessedSurface(context),
                side: BorderSide.none,
                showCheckmark: false,
                labelStyle: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: !useCustomLock
                      ? Colors.white
                      : AppColors.textPrimary(context),
                ),
                onSelected: (v) {
                  if (v) onScopeChanged(false);
                },
              ),
              ChoiceChip(
                label: Text(l10n.tr('w4_diary_custom_lock')),
                selected: useCustomLock,
                selectedColor: accentInk,
                backgroundColor: AppColors.recessedSurface(context),
                side: BorderSide.none,
                showCheckmark: false,
                labelStyle: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: useCustomLock
                      ? Colors.white
                      : AppColors.textPrimary(context),
                ),
                onSelected: (v) {
                  if (v) onScopeChanged(true);
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!useCustomLock)
            Text(
              l10n.tr('w4_diary_global_lock_desc'),
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary(context),
              ),
            )
          else ...[
            Row(
              children: [
                Icon(
                  customLockType == DiaryLockType.password
                      ? Icons.password_rounded
                      : Icons.pin_rounded,
                  size: 16,
                  color: hasConfiguredCustomSecret ? successInk : accentInk,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hasConfiguredCustomSecret
                        ? (customLockType == DiaryLockType.password
                            ? l10n.tr('w4_diary_custom_pw_active')
                            : l10n.tr('w4_diary_custom_pin_active'))
                        : l10n.tr('w4_diary_set_unique_secret'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: hasConfiguredCustomSecret
                          ? successInk
                          : AppColors.textPrimary(context),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onConfigureCustomLock,
                  child: Text(
                    hasConfiguredCustomSecret
                        ? l10n.tr('w4_diary_change_secret')
                        : l10n.tr('w4_diary_set_secret'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: accentInk,
                    ),
                  ),
                ),
              ],
            ),
            if (hasConfiguredCustomSecret) ...[
              const SizedBox(height: 6),
              TextField(
                controller: customClueController,
                style: const TextStyle(fontSize: 12),
                decoration: sanctuarySoftInputDecoration(
                  context,
                  focusColor: accentInk,
                  labelText: l10n.tr('w4_diary_clue_label'),
                  hintText: l10n.tr('w4_diary_clue_hint'),
                  prefixIcon: Icons.lightbulb_outline_rounded,
                  isDense: true,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final journalProvider = Provider.of<JournalProvider>(context);
    final settings = Provider.of<SettingsProvider>(context);
    final l10n = context.l10n;
    final entries = journalProvider.journalEntries;
    final echoAccent = AppColors.echoAdaptive(context);
    final headerSuccessInk = AppColors.sageAdaptive(context);
    final listChildren = <Widget>[
      // 1. On This Day Nostalgic Throwback
      const ThrowbackSection(),

      // 2. Echo Gratitude Jar & Tough-Day Pebble Picker
      GratitudeJarCard(
        onCreateReflection: () => _showAddEntryDialog(context),
        onOpenEntry: (pebble) {
          final linked = journalProvider.findEntryById(pebble.entryId);
          if (linked != null) {
            _showAddEntryDialog(context, existing: linked);
          }
        },
      ),

      // 3. Daily Journal Prompt Carousel
      JournalPromptCarousel(
        onAnswerPrompt: (prompt) {
          _showAddEntryDialog(context, initialPrompt: prompt);
        },
      ),

      // 4. Section Header with Lock Status
      Row(
        children: [
          Text(
            l10n.tr('reflections', {'entries_length': entries.length}),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: AppColors.textSecondary(context),
              letterSpacing: 0.8,
            ),
          ),
          const Spacer(),
          if (settings.hasActiveDiaryUnlocks || settings.isDiaryLockEnabled)
            InkWell(
              onTap: () async {
                if (settings.hasActiveDiaryUnlocks) {
                  settings.lockDiary();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        l10n.tr('private_reflections_locked'),
                      ),
                      duration: const Duration(seconds: 1),
                    ),
                  );
                } else {
                  await SecurityPinGateSheet.verifyOrPrompt(
                    context,
                    title: l10n.tr('unlock_private_reflections'),
                  );
                }
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      settings.hasActiveDiaryUnlocks
                          ? Icons.lock_open_rounded
                          : Icons.lock_rounded,
                      size: 14,
                      color: settings.hasActiveDiaryUnlocks
                          ? headerSuccessInk
                          : echoAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      settings.hasActiveDiaryUnlocks
                          ? l10n.tr('unlocked_tap_to_lock')
                          : l10n.tr('locked_tap_to_unlock'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: settings.hasActiveDiaryUnlocks
                            ? headerSuccessInk
                            : echoAccent,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            InkWell(
              onTap: () => SecurityPinGateSheet.setupGlobalPin(context),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 13,
                      color: AppColors.textSecondary(context),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l10n.tr('set_lock'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 12),

      // 5. Diary Entries List
      if (entries.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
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
                    Icons.auto_stories_outlined,
                    size: 24,
                    color: echoAccent,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.tr('w4_diary_empty'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.tr('w4_diary_empty_sub'),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary(context),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        )
      else
        ...entries.map((entry) {
          final isLocked = settings.isEntryLocked(entry);
          final moodColor = _moodColor(context, entry.mood);

          if (isLocked) {
            final isCustom = entry.hasCustomLock;
            final lockLabel = isCustom
                ? (entry.usesCustomPassword
                    ? l10n.tr('w4_diary_custom_pw_lock')
                    : l10n.tr('w4_diary_custom_pin_lock'))
                : l10n.tr('w4_diary_private_title');
            final unlockPrompt = isCustom
                ? (entry.usesCustomPassword
                    ? l10n.tr('w4_diary_unlock_pw')
                    : l10n.tr('w4_diary_unlock_pin'))
                : l10n.tr('w4_diary_unlock_bio');

            return SwipeActionCard.deleteOnly(
              key: ValueKey('diary_swipe_${entry.id}'),
              dismissKey: ValueKey('diary_locked_${entry.id}'),
              borderRadius: 16,
              swipeLeftStyle: SwipeActionStyle(
                label: l10n.tr('delete'),
                icon: Icons.delete_outline_rounded,
                color: AppColors.rooAdaptive(context),
              ),
              onSwipeLeft: () {
                final snapshot = entry;
                journalProvider.deleteJournalEntry(entry.id);
                showUndoSnackBar(
                  context: context,
                  message: l10n.tr('deleted_item_toast', {
                    'title': lockLabel,
                  }),
                  color: echoAccent,
                  onUndo: () => journalProvider.addJournalEntry(snapshot),
                );
              },
              child: Column(
                children: [
                  Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: () async {
                        await SecurityPinGateSheet.verifyEntryOrPrompt(
                          context,
                          entry,
                        );
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: echoAccent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                entry.usesCustomPassword
                                    ? Icons.password_rounded
                                    : Icons.lock_rounded,
                                color: echoAccent,
                                size: 19,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    lockLabel,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary(context),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    DateFormat('EEE, MMM d, yyyy')
                                        .format(entry.date),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: AppColors.textSecondary(context),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    unlockPrompt,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: echoAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textSecondary(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Divider(
                    height: 0.5,
                    thickness: 0.5,
                    color: AppColors.hairline(context),
                  ),
                ],
              ),
            );
          }

          return SwipeActionCard.deleteOnly(
            key: ValueKey('diary_swipe_${entry.id}'),
            dismissKey: ValueKey('diary_open_${entry.id}'),
            borderRadius: 16,
            swipeLeftStyle: SwipeActionStyle(
              label: l10n.tr('delete'),
              icon: Icons.delete_outline_rounded,
              color: AppColors.rooAdaptive(context),
            ),
            onSwipeLeft: () {
              final snapshot = entry;
              journalProvider.deleteJournalEntry(entry.id);
              showUndoSnackBar(
                context: context,
                message: l10n.tr('deleted_item_toast', {
                  'title': entry.title.isNotEmpty
                      ? entry.title
                      : DateFormat('MMM d').format(entry.date),
                }),
                color: echoAccent,
                onUndo: () => journalProvider.addJournalEntry(snapshot),
              );
            },
            child: Column(
              children: [
                Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: () => _showAddEntryDialog(context, existing: entry),
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 14,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                _moodIcon(entry.mood),
                                size: 16,
                                color: moodColor,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  DateFormat('EEE, MMM d, yyyy')
                                      .format(entry.date),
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
                              const SizedBox(width: 8),
                              BirdStatusPill(
                                label: entry.mood.label,
                                dotColor: moodColor,
                              ),
                              if (entry.isPrivate) ...[
                                const SizedBox(width: 6),
                                BirdStatusPill(
                                  label: entry.hasCustomLock
                                      ? (entry.usesCustomPassword
                                          ? 'Custom Password'
                                          : 'Custom PIN')
                                      : l10n.tr('w4_diary_private_title'),
                                  dotColor: echoAccent,
                                ),
                              ],
                              if (entry.hasCustomLock) ...[
                                const SizedBox(width: 4),
                                IconButton(
                                  icon: Icon(
                                    Icons.lock_outline_rounded,
                                    size: 18,
                                    color: echoAccent,
                                  ),
                                  tooltip: 'Lock Entry Now',
                                  onPressed: () => settings.lockEntry(entry.id),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                            ],
                          ),
                          if (entry.title.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              entry.title,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary(context),
                              ),
                            ),
                          ],
                          if (entry.content.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              entry.content,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textPrimary(context),
                                height: 1.45,
                              ),
                            ),
                          ],
                          if (entry.gratitudeNote != null) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(
                                  Icons.favorite_outline_rounded,
                                  size: 13,
                                  color: headerSuccessInk,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    entry.gratitudeNote!,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                      color: headerSuccessInk,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                Divider(
                  height: 0.5,
                  thickness: 0.5,
                  color: AppColors.hairline(context),
                ),
              ],
            ),
          );
        }),
      const SizedBox(height: 36),
    ];

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg(context),
      body: Stack(
        children: [
          if (widget.standalone)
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
            top: widget.standalone,
            bottom: false,
            child: Column(
              children: [
                SanctuaryInnerHeader(
                  title: l10n.tr('tab_diary'),
                  showBackButton: widget.standalone,
                  actions: [
                    sanctuarySculptedAddButton(
                      context: context,
                      buttonKey: const Key('diary_header_add_btn'),
                      accentColor: echoAccent,
                      tooltip: l10n.tr('w4_diary_new_entry'),
                      onPressed: () => _showAddEntryDialog(context),
                    ),
                  ],
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    children: listChildren,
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

class _DiaryEntryEditorSheet extends StatefulWidget {
  final JournalEntry? existing;
  final JournalPrompt? initialPrompt;
  final Widget Function({
    required BuildContext context,
    required bool useCustomLock,
    required DiaryLockType? customLockType,
    required bool hasConfiguredCustomSecret,
    required TextEditingController customClueController,
    required ValueChanged<bool> onScopeChanged,
    required VoidCallback onConfigureCustomLock,
  }) buildEntryLockConfigSection;
  final void Function(JournalMood mood, JournalProvider provider)
      onLowOrToughMoodSaved;

  const _DiaryEntryEditorSheet({
    this.existing,
    this.initialPrompt,
    required this.buildEntryLockConfigSection,
    required this.onLowOrToughMoodSaved,
  });

  @override
  State<_DiaryEntryEditorSheet> createState() => _DiaryEntryEditorSheetState();
}

class _DiaryEntryEditorSheetState extends State<_DiaryEntryEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late final TextEditingController _gratitudeController;
  late final TextEditingController _customClueController;
  late final List<TextEditingController> _templateAnswerControllers;

  late JournalMood _mood;
  late bool _isPrivate;
  late bool _useCustomLock;
  DiaryLockType? _customLockType;
  String? _customLockHash;
  String? _customLockSalt;
  GuidedReflectionTemplate? _selectedTemplate;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleController = TextEditingController(
      text: e?.title ?? (widget.initialPrompt?.prompt ?? ''),
    );
    _contentController = TextEditingController(text: e?.content ?? '');
    _gratitudeController =
        TextEditingController(text: e?.gratitudeNote ?? '');
    _customClueController =
        TextEditingController(text: e?.customLockHint ?? '');
    _templateAnswerControllers =
        List.generate(3, (_) => TextEditingController());
    _mood = e?.mood ?? JournalMood.good;
    _isPrivate = e?.isPrivate ?? false;
    _useCustomLock = e?.hasCustomLock ?? false;
    _customLockType = e?.customLockType;
    _customLockHash = e?.customLockHash;
    _customLockSalt = e?.customLockSalt;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _gratitudeController.dispose();
    _customClueController.dispose();
    for (final ctrl in _templateAnswerControllers) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _selectTemplate(GuidedReflectionTemplate? next) {
    final l10n = context.l10n;
    final prev = _selectedTemplate;
    setState(() {
      if (next == null && prev != null) {
        final answers =
            _templateAnswerControllers.map((c) => c.text).toList();
        if (prev.hasAnyAnswer(answers)) {
          _contentController.text = prev.formatGuidedContent(
            tr: l10n.tr,
            answers: answers,
            extraNotes: _contentController.text,
          );
          for (final ctrl in _templateAnswerControllers) {
            ctrl.clear();
          }
        }
      }
      if (next != null) {
        final currentTitle = _titleController.text.trim();
        final matchesPreviousTemplate = GuidedReflectionTemplate.eveningTemplates
            .any((t) => l10n.tr(t.titleKey) == currentTitle);
        if (currentTitle.isEmpty || matchesPreviousTemplate) {
          _titleController.text = l10n.tr(next.titleKey);
        }
      }
      _selectedTemplate = next;
    });
  }

  Future<void> _configureCustomLock() async {
    final result = await SecurityPinGateSheet.setupCustomEntryLock(
      context,
      initialType: _customLockType ?? DiaryLockType.pin,
      initialHint: _customClueController.text,
    );
    if (result != null && mounted) {
      setState(() {
        _customLockType = result.type;
        _customLockHash = result.hash;
        _customLockSalt = result.salt;
        _customClueController.text = result.hint ?? '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final e = widget.existing;
    final activeTpl = _selectedTemplate;

    return Container(
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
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
                Expanded(
                  child: Text(
                    e == null
                        ? (widget.initialPrompt != null
                            ? l10n.tr('w4_diary_answer_prompt_title')
                            : l10n.tr('w4_diary_new_dialog'))
                        : l10n.tr('w4_diary_edit_dialog'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              l10n.tr('w4_diary_feeling_q'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 8),

            // Mood selector (minimalist icons + muted amber-walnut highlight)
            Row(
              children: JournalMood.values.map((m) {
                final isSelected = _mood == m;
                final echoAccent = AppColors.echoAdaptive(context);
                final icon = switch (m) {
                  JournalMood.low => Icons.sentiment_dissatisfied_outlined,
                  JournalMood.tough => Icons.cloud_outlined,
                  JournalMood.neutral => Icons.sentiment_neutral_outlined,
                  JournalMood.good => Icons.wb_sunny_outlined,
                  JournalMood.great => Icons.auto_awesome_outlined,
                };
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: InkWell(
                      onTap: () => setState(() => _mood = m),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? echoAccent.withValues(alpha: 0.16)
                              : AppColors.recessedSurface(context),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              icon,
                              size: 20,
                              color: isSelected
                                  ? echoAccent
                                  : AppColors.textSecondary(context),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              m.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? echoAccent
                                    : AppColors.textSecondary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Guided Evening Reflection Templates selector
            Text(
              l10n.tr('diary_tpl_section_label'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  key: const Key('diary_tpl_chip_free'),
                  selected: activeTpl == null,
                  selectedColor: AppColors.echoAdaptive(context),
                  backgroundColor: AppColors.recessedSurface(context),
                  side: BorderSide.none,
                  showCheckmark: false,
                  label: Text(
                    l10n.tr('diary_tpl_free_write'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: activeTpl == null
                          ? Colors.white
                          : AppColors.textPrimary(context),
                    ),
                  ),
                  onSelected: (_) => _selectTemplate(null),
                ),
                ...GuidedReflectionTemplate.eveningTemplates.map((tpl) {
                  final selected = activeTpl?.id == tpl.id;
                  final echoAccent = AppColors.echoAdaptive(context);
                  return ChoiceChip(
                    key: Key('diary_tpl_chip_${tpl.id}'),
                    avatar: Icon(
                      tpl.icon,
                      size: 15,
                      color: selected ? Colors.white : echoAccent,
                    ),
                    selected: selected,
                    selectedColor: echoAccent,
                    backgroundColor: AppColors.recessedSurface(context),
                    side: BorderSide.none,
                    showCheckmark: false,
                    label: Text(
                      l10n.tr(tpl.titleKey),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? Colors.white
                            : AppColors.textPrimary(context),
                      ),
                    ),
                    onSelected: (_) => _selectTemplate(tpl),
                  );
                }),
              ],
            ),
            const SizedBox(height: 12),

            TextField(
              key: const Key('diary_title_input'),
              controller: _titleController,
              autofocus: e == null && widget.initialPrompt == null,
              decoration: sanctuarySoftInputDecoration(
                context,
                focusColor: AppColors.echoAdaptive(context),
                labelText: l10n.tr('w4_diary_title_label'),
                prefixIcon: Icons.edit_note_rounded,
              ),
            ),
            if (activeTpl != null) ...[
              const SizedBox(height: 12),
              Container(
                key: Key('diary_tpl_panel_${activeTpl.id}'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: activeTpl.color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.tr(activeTpl.subtitleKey),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary(context),
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (var i = 0; i < activeTpl.questionKeys.length; i++) ...[
                      Text(
                        l10n.tr(activeTpl.questionKeys[i]),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        key: Key('diary_tpl_q_$i'),
                        controller: _templateAnswerControllers[i],
                        maxLines: 2,
                        decoration: sanctuarySoftInputDecoration(
                          context,
                          focusColor: AppColors.echoAdaptive(context),
                          isDense: true,
                        ),
                      ),
                      if (i < activeTpl.questionKeys.length - 1)
                        const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              key: const Key('diary_content_input'),
              controller: _contentController,
              autofocus: widget.initialPrompt != null,
              maxLines: activeTpl == null ? 5 : 2,
              decoration: sanctuarySoftInputDecoration(
                context,
                focusColor: AppColors.echoAdaptive(context),
                labelText: activeTpl == null
                    ? l10n.tr('w4_diary_content_label')
                    : l10n.tr('diary_tpl_extra_notes_label'),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _gratitudeController,
              decoration: sanctuarySoftInputDecoration(
                context,
                focusColor: AppColors.echoAdaptive(context),
                labelText: l10n.tr('w4_diary_gratitude_label'),
                prefixIcon: Icons.favorite_outline_rounded,
              ),
            ),
            const SizedBox(height: 12),

            // Private reflection lock toggle
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: _isPrivate
                    ? AppColors.echoAdaptive(context).withValues(alpha: 0.10)
                    : AppColors.recessedSurface(context),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    _isPrivate ? Icons.lock_rounded : Icons.lock_open_rounded,
                    size: 18,
                    color: _isPrivate
                        ? AppColors.echoAdaptive(context)
                        : AppColors.textSecondary(context),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tr('w4_diary_private_title'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          l10n.tr('w4_diary_private_sub'),
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  sanctuarySwitch(
                    context: context,
                    activeTrackColor: AppColors.echoAdaptive(context),
                    value: _isPrivate,
                    onChanged: (val) => setState(() => _isPrivate = val),
                  ),
                ],
              ),
            ),
            if (_isPrivate) ...[
              const SizedBox(height: 10),
              widget.buildEntryLockConfigSection(
                context: context,
                useCustomLock: _useCustomLock,
                customLockType: _customLockType,
                hasConfiguredCustomSecret:
                    _customLockHash != null && _customLockSalt != null,
                customClueController: _customClueController,
                onScopeChanged: (custom) =>
                    setState(() => _useCustomLock = custom),
                onConfigureCustomLock: _configureCustomLock,
              ),
            ],
            const SizedBox(height: 20),

            ElevatedButton(
              key: const Key('diary_save_entry_btn'),
              onPressed: () {
                final t = _titleController.text.trim();
                final finalContent = activeTpl != null
                    ? activeTpl.formatGuidedContent(
                        tr: l10n.tr,
                        answers: _templateAnswerControllers
                            .map((c) => c.text)
                            .toList(),
                        extraNotes: _contentController.text,
                      )
                    : _contentController.text.trim();
                final g = _gratitudeController.text.trim();
                if (t.isEmpty && finalContent.isEmpty) return;

                if (_isPrivate &&
                    _useCustomLock &&
                    (_customLockHash == null || _customLockSalt == null)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Set a custom PIN/password or switch to Global Lock.',
                      ),
                      backgroundColor: AppColors.error,
                    ),
                  );
                  return;
                }

                final now = DateTime.now();
                final provider = Provider.of<JournalProvider>(
                  context,
                  listen: false,
                );
                final keepCustom = _isPrivate && _useCustomLock;
                final normalizedHint = DiaryLockHelper.normalizeHint(
                  _customClueController.text,
                );
                final mergedTags = <String>[
                  ...(e?.tags ?? const []),
                  if (activeTpl != null) ...[
                    if (!(e?.tags.contains('EveningReflection') ?? false))
                      'EveningReflection',
                    if (!(e?.tags.contains(activeTpl.tag) ?? false))
                      activeTpl.tag,
                  ],
                ];

                if (e == null) {
                  provider.addJournalEntry(
                    JournalEntry(
                      id: const Uuid().v4(),
                      title: t,
                      content: finalContent,
                      tags: mergedTags,
                      gratitudeNote: g.isNotEmpty ? g : null,
                      date: now,
                      mood: _mood,
                      isPrivate: _isPrivate,
                      customLockType: keepCustom ? _customLockType : null,
                      customLockHash: keepCustom ? _customLockHash : null,
                      customLockSalt: keepCustom ? _customLockSalt : null,
                      customLockHint: keepCustom ? normalizedHint : null,
                      createdAt: now,
                      updatedAt: now,
                    ),
                  );
                } else {
                  provider.updateJournalEntry(
                    e.copyWith(
                      title: t,
                      content: finalContent,
                      tags: mergedTags,
                      gratitudeNote: g.isNotEmpty ? g : null,
                      mood: _mood,
                      isPrivate: _isPrivate,
                      customLockType: keepCustom ? _customLockType : null,
                      customLockHash: keepCustom ? _customLockHash : null,
                      customLockSalt: keepCustom ? _customLockSalt : null,
                      customLockHint: keepCustom ? normalizedHint : null,
                      clearCustomLock: !keepCustom,
                      clearCustomLockHint:
                          keepCustom && normalizedHint == null,
                      updatedAt: now,
                    ),
                  );
                }
                Navigator.of(context).pop();
                if (JournalProvider.isLowOrToughMood(_mood)) {
                  widget.onLowOrToughMoodSaved(_mood, provider);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.echoAdaptive(context),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                l10n.tr('w4_diary_save_btn'),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
