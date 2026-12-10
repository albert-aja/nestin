import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/device_capability.dart';
import '../../../data/models/location_reminder.dart';
import '../../../data/models/saved_place.dart';
import '../../../data/services/storage_service.dart';
import '../nest/bird_house_shared.dart';

/// Shared borderless open-canvas surface decoration for Scout inner screens:
/// - Light Mode: `#FFFFFF`, `20dp` radius, `0.5dp` edge hairline (`7%` `#232220`),
///   and whisper shadow (`5%` black, `blurRadius: 14`, `(0, 4)`).
/// - Dark Mode: `#222120`, `20dp` radius, zero outline borders.
BoxDecoration scoutSurfaceDecoration(
  BuildContext context, {
  double radius = 20,
  Color? lightBaseColor,
  Color? darkBaseColor,
}) {
  if (AppColors.isDark(context)) {
    return BoxDecoration(
      color: darkBaseColor ?? AppColors.darkCard,
      borderRadius: BorderRadius.circular(radius),
    );
  }
  return BoxDecoration(
    color: lightBaseColor ?? AppColors.lightCard,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: AppColors.lightCardEdgeHairline,
      width: 0.5,
    ),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.05),
        blurRadius: 14,
        offset: const Offset(0, 4),
      ),
    ],
  );
}

/// Borderless soft-filled [InputDecoration] for Scout modals (`#F2EFE9` Light /
/// `#2A2927` Dark) with a clean muted-denim focus ring (zero green borders).
InputDecoration scoutSoftFilledInputDecoration(
  BuildContext context, {
  String? labelText,
  String? hintText,
  IconData? prefixIcon,
  bool isDense = false,
}) {
  final isDark = AppColors.isDark(context);
  final scoutAccent = AppColors.scoutAdaptive(context);
  final fill = isDark ? const Color(0xFF2A2927) : const Color(0xFFF2EFE9);
  final radius = BorderRadius.circular(14);
  return InputDecoration(
    labelText: labelText,
    hintText: hintText,
    isDense: isDense,
    filled: true,
    fillColor: fill,
    prefixIcon: prefixIcon != null
        ? Icon(prefixIcon, size: 19, color: AppColors.textSecondary(context))
        : null,
    border: OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: scoutAccent, width: 1.6),
    ),
    contentPadding: EdgeInsets.symmetric(
      horizontal: 14,
      vertical: isDense ? 10 : 12,
    ),
  );
}

/// Sculpted muted-denim circular `+` button (`48dp` tap target) for Scout
/// AppBar actions.
Widget scoutSculptedAddButton({
  required BuildContext context,
  Key? buttonKey,
  required String tooltip,
  required VoidCallback onPressed,
}) {
  final scoutAccent = AppColors.scoutAdaptive(context);
  return Tooltip(
    message: tooltip,
    child: InkWell(
      key: buttonKey,
      onTap: onPressed,
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: scoutAccent,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: scoutAccent.withValues(alpha: 0.28),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(
              Icons.add_rounded,
              size: 20,
              color: Colors.white,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Active Switch control with a crisp white thumb on Scout's muted denim track.
Widget scoutSwitch({
  required BuildContext context,
  Key? switchKey,
  required bool value,
  required ValueChanged<bool>? onChanged,
}) {
  final isDark = AppColors.isDark(context);
  final activeTrack = AppColors.scoutAdaptive(context);
  final inactiveTrack =
      isDark ? AppColors.darkSwitchTrack : AppColors.lightSwitchTrack;

  return Switch(
    key: switchKey,
    value: value,
    onChanged: onChanged,
    thumbColor: WidgetStateProperty.all(Colors.white),
    trackColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return activeTrack;
      return inactiveTrack;
    }),
    trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
  );
}

/// Tactile circular check ring (`>= 48dp` tap target) for Scout checklists and
/// location reminders.
Widget scoutCircularCheckRing({
  required BuildContext context,
  Key? checkKey,
  required bool checked,
  required VoidCallback onTap,
  Color? activeColor,
  bool darkOverlay = false,
}) {
  final resolvedActive = activeColor ?? AppColors.sageAdaptive(context);
  final ringColor = darkOverlay
      ? Colors.white.withValues(alpha: 0.45)
      : AppColors.textMuted(context).withValues(alpha: 0.65);

  return InkWell(
    key: checkKey,
    onTap: () {
      HapticFeedback.selectionClick();
      onTap();
    },
    borderRadius: BorderRadius.circular(999),
    child: SizedBox(
      width: 48,
      height: 48,
      child: Center(
        child: AnimatedContainer(
          duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
              ? Duration.zero
              : const Duration(milliseconds: 160),
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: checked ? resolvedActive : Colors.transparent,
            border: Border.all(
              color: checked ? resolvedActive : ringColor,
              width: 1.6,
            ),
          ),
          child: checked
              ? const Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: Colors.white,
                )
              : null,
        ),
      ),
    ),
  );
}

/// Dock-free top header for pushed Scout inner screens (`BackButton`, `24sp w700`
/// `Plus Jakarta Sans` title, optional subtitle, and `48dp+` trailing actions).
class ScoutOpenCanvasHeader extends StatelessWidget {
  final Key? backButtonKey;
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final VoidCallback? onBack;

  const ScoutOpenCanvasHeader({
    super.key,
    this.backButtonKey,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary = AppColors.textPrimary(context);
    final textSecondary = AppColors.textSecondary(context);
    final canPop = Navigator.maybeOf(context)?.canPop() ?? false;

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (canPop || onBack != null)
            IconButton(
              key: backButtonKey,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(Icons.arrow_back_rounded, color: textPrimary),
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            )
          else
            const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 22,
                    height: 1.18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: textPrimary,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      color: textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(width: 4),
            ...actions,
          ],
        ],
      ),
    );
  }
}

/// Thin minimalist vector line icon for [PlaceCategory] (zero stock emojis).
IconData scoutPlaceCategoryIcon(PlaceCategory category) {
  switch (category) {
    case PlaceCategory.home:
      return Icons.home_outlined;
    case PlaceCategory.work:
      return Icons.work_outline;
    case PlaceCategory.store:
      return Icons.shopping_bag_outlined;
    case PlaceCategory.gym:
      return Icons.fitness_center_outlined;
    case PlaceCategory.transit:
      return Icons.directions_transit_outlined;
    case PlaceCategory.school:
      return Icons.school_outlined;
    case PlaceCategory.custom:
      return Icons.place_outlined;
  }
}

/// Thin minimalist vector line icon for [GeofenceTriggerType].
IconData scoutTriggerTypeIcon(GeofenceTriggerType type) {
  switch (type) {
    case GeofenceTriggerType.arrive:
      return Icons.login_rounded;
    case GeofenceTriggerType.leave:
      return Icons.logout_rounded;
    case GeofenceTriggerType.both:
      return Icons.sync_alt_rounded;
  }
}

/// Thin minimalist vector line icon for [GeofenceTransitionEvent].
IconData scoutTransitionEventIcon(GeofenceTransitionEvent event) {
  switch (event) {
    case GeofenceTransitionEvent.enter:
      return Icons.login_rounded;
    case GeofenceTransitionEvent.exit:
      return Icons.logout_rounded;
    case GeofenceTransitionEvent.dwell:
      return Icons.place_outlined;
  }
}

/// Thin minimalist vector line icon for [NestinPermissionKind].
IconData scoutPermissionIcon(NestinPermissionKind kind) {
  switch (kind) {
    case NestinPermissionKind.notifications:
      return Icons.notifications_none_rounded;
    case NestinPermissionKind.exactAlarm:
      return Icons.alarm_outlined;
    case NestinPermissionKind.fullScreenIntent:
      return Icons.fullscreen_rounded;
    case NestinPermissionKind.usageStats:
      return Icons.bar_chart_rounded;
    case NestinPermissionKind.notificationPolicy:
      return Icons.do_not_disturb_on_outlined;
    case NestinPermissionKind.writeSettings:
      return Icons.brightness_6_outlined;
    case NestinPermissionKind.systemAlertWindow:
      return Icons.layers_outlined;
    case NestinPermissionKind.accessibilityService:
      return Icons.accessibility_new_rounded;
    case NestinPermissionKind.locationWhenInUse:
    case NestinPermissionKind.locationAlways:
      return Icons.location_on_outlined;
    case NestinPermissionKind.batteryOptimizationExempt:
      return Icons.battery_saver_outlined;
    case NestinPermissionKind.familyControls:
      return Icons.shield_outlined;
  }
}

/// Opens a calm open-canvas bottom sheet displaying the offline JSON backup
/// summary and copyable local export.
Future<void> showOfflineBackupExportSheet(
  BuildContext context,
  StorageService storage,
) {
  final l10n = context.l10n;
  final jsonStr = storage.exportFullBackupJson();
  final counts = storage.collectLocalRecordCounts();
  final scoutAccent = AppColors.scoutAdaptive(context);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.sheetSurface(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) {
      final totalRecords = counts.values.fold<int>(0, (sum, v) => sum + v);
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.viewInsetsOf(sheetCtx).bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.scrimHandle(sheetCtx),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(
                      Icons.file_download_outlined,
                      size: 22,
                      color: scoutAccent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.tr('local_backup_export'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary(sheetCtx),
                        ),
                      ),
                    ),
                    BirdStatusPill(
                      label: l10n.tr(
                        'scout_backup_record_count',
                        {'count': totalRecords},
                      ),
                      dotColor: AppColors.sageAdaptive(sheetCtx),
                      tabular: true,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.tr('full_application_state_exported_as_local'),
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary(sheetCtx),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.recessedSurface(sheetCtx),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: SelectableText(
                    jsonStr.length > 260
                        ? '${jsonStr.substring(0, 260)}...'
                        : jsonStr,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontFamily: 'monospace',
                      color: AppColors.textSecondary(sheetCtx),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: Text(l10n.tr('done')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        key: const Key('scout_backup_copy_btn'),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: jsonStr));
                          if (!sheetCtx.mounted) return;
                          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                            SnackBar(
                              content: Text(l10n.tr('scout_backup_copied')),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                          Navigator.of(sheetCtx).pop();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: scoutAccent,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        icon: const Icon(Icons.copy_rounded, size: 17),
                        label: Text(
                          l10n.tr('scout_backup_copy_json'),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _ParsedBackupPreview {
  final int version;
  final String? exportedAt;
  final int alarms;
  final int tasks;
  final int notes;
  final int journal;
  final int moneyTransactions;
  final int places;

  const _ParsedBackupPreview({
    required this.version,
    required this.exportedAt,
    required this.alarms,
    required this.tasks,
    required this.notes,
    required this.journal,
    required this.moneyTransactions,
    required this.places,
  });

  static _ParsedBackupPreview? tryParse(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final versionNum = decoded['version'];
      if (versionNum is! num) return null;
      int listLen(String key) {
        final v = decoded[key];
        return v is List ? v.length : 0;
      }

      final hasKnownModule = decoded.containsKey('alarms') ||
          decoded.containsKey('tasks') ||
          decoded.containsKey('notes') ||
          decoded.containsKey('preferences') ||
          decoded.containsKey('departurePresets') ||
          decoded.containsKey('savedPlaces');
      if (!hasKnownModule) return null;

      return _ParsedBackupPreview(
        version: versionNum.toInt(),
        exportedAt: decoded['exportedAt'] as String?,
        alarms: listLen('alarms'),
        tasks: listLen('tasks'),
        notes: listLen('notes'),
        journal: listLen('journal'),
        moneyTransactions: listLen('moneyTransactions'),
        places: listLen('savedPlaces'),
      );
    } catch (_) {
      return null;
    }
  }
}

/// Opens a calm open-canvas Pre-Restore Preview sheet allowing users to inspect
/// parsed backup counts before restoring local storage.
Future<void> showOfflineBackupRestorePreviewSheet(
  BuildContext context,
  StorageService storage,
) {
  final controller = TextEditingController();
  _ParsedBackupPreview? preview;
  String? errorMessage;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.sheetSurface(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => StatefulBuilder(
      builder: (sheetCtx, setSheetState) {
        final l10n = sheetCtx.l10n;
        final scoutAccent = AppColors.scoutAdaptive(sheetCtx);
        final sage = AppColors.sageAdaptive(sheetCtx);
        final terracotta = AppColors.rooAdaptive(sheetCtx);

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.viewInsetsOf(sheetCtx).bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.scrimHandle(sheetCtx),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(
                        Icons.restore_page_outlined,
                        size: 22,
                        color: scoutAccent,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.tr('scout_backup_restore_btn'),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary(sheetCtx),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('scout_backup_restore_input'),
                    controller: controller,
                    maxLines: 4,
                    minLines: 3,
                    decoration: InputDecoration(
                      hintText: l10n.tr('scout_backup_paste_hint'),
                    ),
                    onChanged: (_) {
                      if (preview != null || errorMessage != null) {
                        setSheetState(() {
                          preview = null;
                          errorMessage = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  if (errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: terracotta.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: terracotta,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              errorMessage!,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary(sheetCtx),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (preview != null) ...[
                    Container(
                      key: const Key('scout_backup_preview_card'),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.recessedSurface(sheetCtx),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                BirdStatusPill(
                                  label: l10n.tr('scout_backup_preview_summary'),
                                  dotColor: sage,
                                ),
                                Text(
                                  l10n.tr(
                                    'scout_backup_version_label',
                                    {'version': preview!.version},
                                  ),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary(sheetCtx),
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (preview!.exportedAt != null &&
                              preview!.exportedAt!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              l10n.tr(
                                'scout_backup_exported_at',
                                {'date': preview!.exportedAt!},
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary(sheetCtx),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _BackupCountPill(
                                label: l10n.tr(
                                  'scout_backup_alarms_count',
                                  {'count': preview!.alarms},
                                ),
                              ),
                              _BackupCountPill(
                                label: l10n.tr(
                                  'scout_backup_tasks_count',
                                  {'count': preview!.tasks},
                                ),
                              ),
                              _BackupCountPill(
                                label: l10n.tr(
                                  'scout_backup_notes_count',
                                  {'count': preview!.notes},
                                ),
                              ),
                              _BackupCountPill(
                                label: l10n.tr(
                                  'scout_backup_journal_count',
                                  {'count': preview!.journal},
                                ),
                              ),
                              _BackupCountPill(
                                label: l10n.tr(
                                  'scout_backup_money_count',
                                  {'count': preview!.moneyTransactions},
                                ),
                              ),
                              _BackupCountPill(
                                label: l10n.tr(
                                  'scout_backup_places_count',
                                  {'count': preview!.places},
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          key: const Key('scout_backup_preview_btn'),
                          onPressed: () {
                            final parsed = _ParsedBackupPreview.tryParse(
                              controller.text.trim(),
                            );
                            setSheetState(() {
                              if (parsed == null) {
                                preview = null;
                                errorMessage =
                                    l10n.tr('scout_backup_invalid_json');
                              } else {
                                preview = parsed;
                                errorMessage = null;
                              }
                            });
                          },
                          style: TextButton.styleFrom(
                            backgroundColor:
                                scoutAccent.withValues(alpha: 0.14),
                            foregroundColor: scoutAccent,
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          child: Text(
                            l10n.tr('scout_backup_preview_btn'),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          key: const Key('scout_backup_confirm_restore_btn'),
                          onPressed: preview == null
                              ? null
                              : () async {
                                  final ok =
                                      await storage.restoreFullBackupJson(
                                    controller.text.trim(),
                                  );
                                  if (!sheetCtx.mounted) return;
                                  if (ok) {
                                    ScaffoldMessenger.maybeOf(context)
                                        ?.showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          l10n.tr('scout_backup_restored_ok'),
                                        ),
                                      ),
                                    );
                                    Navigator.of(sheetCtx).pop();
                                  } else {
                                    setSheetState(() {
                                      errorMessage =
                                          l10n.tr('scout_backup_invalid_json');
                                    });
                                  }
                                },
                          style: FilledButton.styleFrom(
                            backgroundColor: scoutAccent,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          child: Text(
                            l10n.tr('scout_backup_confirm_restore'),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _BackupCountPill extends StatelessWidget {
  final String label;

  const _BackupCountPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.cardSurface(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary(context),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
