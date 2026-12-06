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
  final double volume;

  const SoundSelectionResult({
    required this.soundId,
    required this.soundName,
    this.soundFilePath,
    this.volume = 0.85,
  });
}

class SoundPickerSheet extends StatefulWidget {
  final String currentSoundId;
  final String? currentSoundFilePath;
  final double initialVolume;

  const SoundPickerSheet({
    super.key,
    required this.currentSoundId,
    this.currentSoundFilePath,
    this.initialVolume = 0.85,
  });

  static Future<SoundSelectionResult?> show(
    BuildContext context, {
    required String currentSoundId,
    String? currentSoundFilePath,
    double initialVolume = 0.85,
  }) {
    return showModalBottomSheet<SoundSelectionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SoundPickerSheet(
        currentSoundId: currentSoundId,
        currentSoundFilePath: currentSoundFilePath,
        initialVolume: initialVolume,
      ),
    );
  }

  @override
  State<SoundPickerSheet> createState() => _SoundPickerSheetState();
}

class _SoundPickerSheetState extends State<SoundPickerSheet> {
  late String _selectedSoundId;
  late String? _selectedFilePath;
  late double _volume;
  final AudioService _previewPlayer = AudioService();
  String? _currentlyPreviewingId;
  bool _isImporting = false;

  @override
  void initState() {
    super.initState();
    _selectedSoundId = widget.currentSoundId;
    _selectedFilePath = widget.currentSoundFilePath;
    _volume = widget.initialVolume.clamp(0.10, 1.0);
  }

  @override
  void dispose() {
    _previewPlayer.dispose();
    super.dispose();
  }

  void _selectAndTogglePreview(String soundId, {String? filePath}) {
    HapticFeedback.selectionClick();
    final wasPlayingSame = _currentlyPreviewingId == soundId;
    setState(() {
      _selectedSoundId = soundId;
      _selectedFilePath = filePath;
      _currentlyPreviewingId = wasPlayingSame ? null : soundId;
    });
    if (wasPlayingSame) {
      _previewPlayer.stop();
    } else {
      _previewPlayer.previewTone(
        soundId,
        _volume,
        customFilePath: filePath,
      );
    }
  }

  Future<void> _handleImport() async {
    setState(() => _isImporting = true);
    final soundProvider = Provider.of<SoundProvider>(context, listen: false);
    final imported = await soundProvider.pickAndImportSound();
    if (!mounted) return;
    setState(() => _isImporting = false);

    if (imported != null) {
      _selectAndTogglePreview(imported.id, filePath: imported.filePath);
    }
  }

  Widget _buildSectionLabel(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 14, 0, 6),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
          color: AppColors.textMuted(context),
        ),
      ),
    );
  }

  Widget _buildToneRow(
    BuildContext context, {
    required String id,
    required String name,
    required bool isSelected,
    required bool isPlaying,
    required VoidCallback onTapRow,
    String? subtitle,
    VoidCallback? onDelete,
  }) {
    final coral = AppColors.rooAdaptive(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          key: Key('sound_row_$id'),
          onTap: onTapRow,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected ? coral : Colors.transparent,
                    border: Border.all(
                      color: isSelected
                          ? coral
                          : AppColors.textMuted(context).withValues(alpha: 0.5),
                      width: 1.4,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 12,
                          color: Colors.white,
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                              isSelected ? FontWeight.w500 : FontWeight.w400,
                          color: isSelected
                              ? coral
                              : AppColors.textPrimary(context),
                        ),
                      ),
                      if (subtitle != null && subtitle.isNotEmpty) ...[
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
                const SizedBox(width: 8),
                IconButton(
                  constraints:
                      const BoxConstraints(minWidth: 44, minHeight: 44),
                  icon: Icon(
                    isPlaying
                        ? Icons.stop_circle_outlined
                        : Icons.play_arrow_rounded,
                    color: isPlaying || isSelected
                        ? coral
                        : AppColors.textMuted(context),
                    size: 22,
                  ),
                  onPressed: onTapRow,
                ),
                if (onDelete != null)
                  IconButton(
                    constraints:
                        const BoxConstraints(minWidth: 44, minHeight: 44),
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: AppColors.textMuted(context),
                    ),
                    onPressed: onDelete,
                  ),
              ],
            ),
          ),
        ),
        const OpenCanvasHairline(indent: 30),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final soundProvider = Provider.of<SoundProvider>(context);
    final customSounds = soundProvider.customSounds;
    final coral = AppColors.rooAdaptive(context);

    final rooTones = AudioService.availableTones
        .where((t) => t['id']!.startsWith('rooster_'))
        .toList();
    final calmTones = AudioService.availableTones
        .where((t) => !t['id']!.startsWith('rooster_'))
        .toList();

    return Container(
      key: const Key('sound_picker_sheet'),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.86,
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: AppColors.scrimHandle(context),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Row(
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
                TextButton(
                  key: const Key('sound_picker_done_btn'),
                  onPressed: () {
                    _previewPlayer.stop();
                    final soundName =
                        soundProvider.getSoundDisplayName(_selectedSoundId);
                    Navigator.of(context).pop(
                      SoundSelectionResult(
                        soundId: _selectedSoundId,
                        soundName: soundName,
                        soundFilePath: _selectedFilePath,
                        volume: _volume,
                      ),
                    );
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: coral,
                    minimumSize: const Size(48, 44),
                  ),
                  child: Text(
                    l10n.tr('done'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: coral,
                    ),
                  ),
                ),
              ],
            ),

            // Live Volume Slider (10% - 100%)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.volume_down_rounded,
                    size: 18,
                    color: AppColors.textSecondary(context),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        activeTrackColor: coral,
                        inactiveTrackColor: AppColors.trackSurface(context),
                        thumbColor: coral,
                        overlayColor: coral.withValues(alpha: 0.12),
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 7,
                        ),
                      ),
                      child: Slider(
                        key: const Key('sound_picker_volume_slider'),
                        value: _volume,
                        min: 0.10,
                        max: 1.0,
                        divisions: 18,
                        onChanged: (v) {
                          setState(() => _volume = v);
                        },
                        onChangeEnd: (v) {
                          if (_currentlyPreviewingId != null) {
                            _previewPlayer.previewTone(
                              _currentlyPreviewingId!,
                              v,
                              customFilePath: _selectedFilePath,
                            );
                          }
                        },
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text(
                      '${(_volume * 100).round()}%',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary(context),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const OpenCanvasHairline(),

            // Grouped Sound List
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  _buildSectionLabel(
                    context,
                    l10n.tr('roo_p5_roo_signature_section'),
                  ),
                  ...rooTones.map((tone) {
                    final id = tone['id']!;
                    final name = tone['name']!;
                    return _buildToneRow(
                      context,
                      id: id,
                      name: name,
                      isSelected: _selectedSoundId == id,
                      isPlaying: _currentlyPreviewingId == id,
                      subtitle:
                          '${l10n.tr('roo_p5_roo_signature_badge')} · ${l10n.tr('roo_p5_roo_signature_sub')}',
                      onTapRow: () => _selectAndTogglePreview(id),
                    );
                  }),

                  _buildSectionLabel(
                    context,
                    l10n.tr('roo_p5_calm_tones_section'),
                  ),
                  ...calmTones.map((tone) {
                    final id = tone['id']!;
                    final name = tone['name']!;
                    final isSeren = id == 'gentle_breeze';
                    return _buildToneRow(
                      context,
                      id: id,
                      name: name,
                      isSelected: _selectedSoundId == id,
                      isPlaying: _currentlyPreviewingId == id,
                      subtitle:
                          isSeren ? l10n.tr('roo_p5_seren_tone_sub') : null,
                      onTapRow: () => _selectAndTogglePreview(id),
                    );
                  }),

                  if (customSounds.isNotEmpty) ...[
                    _buildSectionLabel(
                      context,
                      l10n.tr('roo_p5_custom_sounds_section'),
                    ),
                    ...customSounds.map((sound) {
                      return _buildToneRow(
                        context,
                        id: sound.id,
                        name: sound.name,
                        isSelected: _selectedSoundId == sound.id,
                        isPlaying: _currentlyPreviewingId == sound.id,
                        subtitle: sound.formattedSize,
                        onTapRow: () => _selectAndTogglePreview(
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

                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _isImporting ? null : _handleImport,
                        style: TextButton.styleFrom(
                          foregroundColor: coral,
                          minimumSize: const Size(48, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                        icon: _isImporting
                            ? SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: coral,
                                ),
                              )
                            : Icon(
                                Icons.file_upload_outlined,
                                size: 18,
                                color: coral,
                              ),
                        label: Text(
                          _isImporting
                              ? l10n.tr('roo_p5_importing_audio')
                              : l10n.tr('roo_p5_import_custom_audio'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: coral,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
