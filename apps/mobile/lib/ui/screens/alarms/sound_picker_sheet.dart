import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/services/audio_service.dart';
import '../../../providers/sound_provider.dart';
import '../../widgets/sanctuary_roo_controls.dart';

class SoundSelectionResult {
  final String soundId;
  final String soundName;
  final String? soundFilePath;

  const SoundSelectionResult({
    required this.soundId,
    required this.soundName,
    this.soundFilePath,
  });
}

class SoundPickerSheet extends StatefulWidget {
  final String currentSoundId;
  final String? currentSoundFilePath;

  const SoundPickerSheet({
    super.key,
    required this.currentSoundId,
    this.currentSoundFilePath,
  });

  static Future<SoundSelectionResult?> show(
    BuildContext context, {
    required String currentSoundId,
    String? currentSoundFilePath,
  }) {
    return showModalBottomSheet<SoundSelectionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SoundPickerSheet(
        currentSoundId: currentSoundId,
        currentSoundFilePath: currentSoundFilePath,
      ),
    );
  }

  @override
  State<SoundPickerSheet> createState() => _SoundPickerSheetState();
}

class _SoundPickerSheetState extends State<SoundPickerSheet> {
  late String _selectedSoundId;
  late String? _selectedFilePath;
  final AudioService _previewPlayer = AudioService();
  String? _currentlyPreviewingId;
  bool _isImporting = false;

  @override
  void initState() {
    super.initState();
    _selectedSoundId = widget.currentSoundId;
    _selectedFilePath = widget.currentSoundFilePath;
  }

  @override
  void dispose() {
    _previewPlayer.dispose();
    super.dispose();
  }

  void _togglePreview(String soundId, {String? filePath}) {
    HapticFeedback.selectionClick();
    if (_currentlyPreviewingId == soundId) {
      _previewPlayer.stop();
      setState(() {
        _currentlyPreviewingId = null;
      });
    } else {
      setState(() {
        _currentlyPreviewingId = soundId;
      });
      _previewPlayer.previewTone(soundId, 0.9, customFilePath: filePath);
    }
  }

  Future<void> _handleImport() async {
    setState(() => _isImporting = true);
    final soundProvider = Provider.of<SoundProvider>(context, listen: false);
    final imported = await soundProvider.pickAndImportSound();
    if (!mounted) return;
    setState(() => _isImporting = false);

    if (imported != null) {
      setState(() {
        _selectedSoundId = imported.id;
        _selectedFilePath = imported.filePath;
      });
      _togglePreview(imported.id, filePath: imported.filePath);
    }
  }

  Widget _buildSectionLabel(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, top: 8, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary(context),
        ),
      ),
    );
  }

  Widget _buildToneTile(
    BuildContext context, {
    required String id,
    required String name,
    required bool isSelected,
    required bool isPlaying,
    required IconData leadingIcon,
    required Color accentColor,
    required VoidCallback onSelect,
    required VoidCallback onPreview,
    Widget? badge,
    String? subtitle,
    VoidCallback? onDelete,
  }) {
    final isDark = AppColors.isDark(context);
    final rooAccent = AppColors.rooAdaptive(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onSelect();
        },
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
          decoration: BoxDecoration(
            color: isSelected
                ? accentColor.withValues(alpha: isDark ? 0.18 : 0.12)
                : AppColors.recessedSurface(context),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.22 : 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(leadingIcon, size: 18, color: accentColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: AppColors.textPrimary(context),
                            ),
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 6),
                          badge,
                        ],
                      ],
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  isPlaying
                      ? Icons.stop_circle_rounded
                      : Icons.play_circle_fill_rounded,
                  color: isPlaying ? rooAccent : accentColor,
                  size: 26,
                ),
                onPressed: onPreview,
              ),
              if (onDelete != null)
                IconButton(
                  constraints:
                      const BoxConstraints(minWidth: 44, minHeight: 48),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.textSecondary(context),
                  ),
                  onPressed: onDelete,
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final soundProvider = Provider.of<SoundProvider>(context);
    final customSounds = soundProvider.customSounds;
    final rooAccent = AppColors.rooAdaptive(context);
    final serenAccent = AppColors.serenAdaptive(context);
    final twillAccent = AppColors.twillAdaptive(context);
    final sageAccent = AppColors.primaryAdaptive(context);

    final rooTones = AudioService.availableTones
        .where((t) => t['id']!.startsWith('rooster_'))
        .toList();
    final calmTones = AudioService.availableTones
        .where((t) => !t['id']!.startsWith('rooster_'))
        .toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
      decoration: BoxDecoration(
        color: AppColors.sheetSurface(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.scrimHandle(context),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    l10n.tr('roo_p5_ringtone_title'),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ),
                IconButton(
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Import Custom Device Audio Pill Button
            SizedBox(
              height: 46,
              child: FilledButton.icon(
                onPressed: _isImporting ? null : _handleImport,
                icon: _isImporting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        Icons.file_upload_outlined,
                        size: 18,
                        color: sageAccent,
                      ),
                label: Text(
                  _isImporting
                      ? l10n.tr('roo_p5_importing_audio')
                      : l10n.tr('roo_p5_import_custom_audio'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: sageAccent.withValues(
                    alpha: AppColors.isDark(context) ? 0.20 : 0.12,
                  ),
                  foregroundColor: AppColors.textPrimary(context),
                  elevation: 0,
                  shape: const StadiumBorder(),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Grouped Sound List
            Expanded(
              child: ListView(
                children: [
                  // 1. Roo's Signature Dawn Crow Tones
                  _buildSectionLabel(
                    context,
                    l10n.tr('roo_p5_roo_signature_section'),
                  ),
                  ...rooTones.map((tone) {
                    final id = tone['id']!;
                    final name = tone['name']!;
                    return _buildToneTile(
                      context,
                      id: id,
                      name: name,
                      isSelected: _selectedSoundId == id,
                      isPlaying: _currentlyPreviewingId == id,
                      leadingIcon: Icons.wb_sunny_outlined,
                      accentColor: rooAccent,
                      badge: SanctuaryDotPill(
                        dotColor: rooAccent,
                        label: l10n.tr('roo_p5_roo_signature_badge'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                      ),
                      subtitle: l10n.tr('roo_p5_roo_signature_sub'),
                      onSelect: () {
                        setState(() {
                          _selectedSoundId = id;
                          _selectedFilePath = null;
                        });
                      },
                      onPreview: () => _togglePreview(id),
                    );
                  }),

                  // 2. Built-in Calm Tones
                  _buildSectionLabel(
                    context,
                    l10n.tr('roo_p5_calm_tones_section'),
                  ),
                  ...calmTones.map((tone) {
                    final id = tone['id']!;
                    final name = tone['name']!;
                    final isSeren = id == 'gentle_breeze';
                    return _buildToneTile(
                      context,
                      id: id,
                      name: name,
                      isSelected: _selectedSoundId == id,
                      isPlaying: _currentlyPreviewingId == id,
                      leadingIcon: isSeren
                          ? Icons.spa_outlined
                          : Icons.music_note_rounded,
                      accentColor: isSeren ? serenAccent : sageAccent,
                      subtitle:
                          isSeren ? l10n.tr('roo_p5_seren_tone_sub') : null,
                      onSelect: () {
                        setState(() {
                          _selectedSoundId = id;
                          _selectedFilePath = null;
                        });
                      },
                      onPreview: () => _togglePreview(id),
                    );
                  }),

                  // 3. Custom Imported Device Audio
                  if (customSounds.isNotEmpty) ...[
                    _buildSectionLabel(
                      context,
                      l10n.tr('roo_p5_custom_sounds_section'),
                    ),
                    ...customSounds.map((sound) {
                      return _buildToneTile(
                        context,
                        id: sound.id,
                        name: sound.name,
                        isSelected: _selectedSoundId == sound.id,
                        isPlaying: _currentlyPreviewingId == sound.id,
                        leadingIcon: Icons.audio_file_rounded,
                        accentColor: twillAccent,
                        subtitle: sound.formattedSize,
                        onSelect: () {
                          setState(() {
                            _selectedSoundId = sound.id;
                            _selectedFilePath = sound.filePath;
                          });
                        },
                        onPreview: () => _togglePreview(
                          sound.id,
                          filePath: sound.filePath,
                        ),
                        onDelete: () {
                          soundProvider.deleteCustomSound(sound.id);
                          if (_selectedSoundId == sound.id) {
                            setState(() {
                              _selectedSoundId = 'rooster_dawn';
                              _selectedFilePath = null;
                            });
                          }
                        },
                      );
                    }),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Confirm Button
            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: () {
                  _previewPlayer.stop();
                  final name =
                      soundProvider.getSoundDisplayName(_selectedSoundId);
                  Navigator.of(context).pop(
                    SoundSelectionResult(
                      soundId: _selectedSoundId,
                      soundName: name,
                      soundFilePath: _selectedFilePath,
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: rooAccent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  l10n.tr('roo_p5_select_sound'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
