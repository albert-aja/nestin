import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';

/// Reads provider [T] with watch semantics, returning null if unmounted in
/// isolated widget tests.
T? tryWatchSeren<T>(BuildContext context) {
  try {
    return context.watch<T>();
  } on ProviderNotFoundException {
    return null;
  }
}

/// Reads provider [T] once without listening, returning null if unmounted in
/// isolated widget tests.
T? tryReadSeren<T>(BuildContext context) {
  try {
    return context.read<T>();
  } on ProviderNotFoundException {
    return null;
  }
}

/// Returns muted periwinkle accent adapted to current brightness.
Color serenAccentAdaptive(BuildContext context) => AppColors.adaptive(
      context,
      dark: AppColors.serenLight,
      light: AppColors.seren,
    );

/// Returns muted earthy sage accent adapted to current brightness.
Color serenSageAdaptive(BuildContext context) => AppColors.adaptive(
      context,
      dark: AppColors.semanticSageLight,
      light: AppColors.semanticSage,
    );

/// Borderless warm sanctuary card decoration (no gray outline borders).
BoxDecoration serenWarmCardDecoration(
  BuildContext context, {
  double radius = 20,
}) {
  final isDark = AppColors.isDark(context);
  return BoxDecoration(
    color: AppColors.serenWarmCard(context),
    borderRadius: BorderRadius.circular(radius),
    boxShadow: isDark
        ? null
        : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
  );
}

/// Borderless soft-tinted Hero card decoration (at most 1 per screen).
BoxDecoration serenHeroCardDecoration(
  BuildContext context, {
  double radius = 20,
  Color? overrideColor,
}) {
  final isDark = AppColors.isDark(context);
  return BoxDecoration(
    color: overrideColor ?? AppColors.serenHeroSurface(context),
    borderRadius: BorderRadius.circular(radius),
    boxShadow: isDark
        ? null
        : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
  );
}

/// Warm sanctuary modal bottom-sheet decoration (`24dp` top radius).
BoxDecoration serenWarmSheetDecoration(BuildContext context) => BoxDecoration(
      color: AppColors.serenWarmCanvas(context),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
    );

/// Quiet 0.5dp horizontal hairline divider on the open canvas.
Widget serenHairline(BuildContext context, {double indent = 0}) => Divider(
      height: 1,
      thickness: 0.5,
      indent: indent,
      color: AppColors.divider(context),
    );

/// Formats clock [TimeOfDay] or [hour]/[minute] cleanly with leading zeros.
String formatClockHm(int hour, int minute) {
  final h = hour.toString().padLeft(2, '0');
  final m = minute.toString().padLeft(2, '0');
  return '$h:$m';
}

/// Calm Seren switch with crisp white thumb over muted periwinkle active track.
Widget serenBodySwitch({
  required BuildContext context,
  required bool value,
  required ValueChanged<bool> onChanged,
  Key? switchKey,
}) {
  final accent = serenAccentAdaptive(context);
  final inactiveTrack = AppColors.adaptive(
    context,
    dark: Colors.white.withValues(alpha: 0.14),
    light: Colors.black.withValues(alpha: 0.10),
  );
  return Switch(
    key: switchKey,
    value: value,
    onChanged: onChanged,
    thumbColor: WidgetStateProperty.all(Colors.white),
    activeTrackColor: accent,
    inactiveTrackColor: inactiveTrack,
    trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
  );
}

/// Dock-free Warm Sanctuary header row with 48x48dp back target and optional
/// right-side action widget.
class SerenScreenAppBar extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final VoidCallback? onBack;

  const SerenScreenAppBar({
    super.key,
    required this.title,
    this.trailing,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 16, 4),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: MaterialLocalizations.of(context).backButtonTooltip,
            child: InkWell(
              key: const Key('seren_screen_back_btn'),
              onTap: onBack ?? () => Navigator.of(context).maybePop(),
              borderRadius: BorderRadius.circular(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: primaryInk,
                  size: 22,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: primaryInk,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// 2-segment calm pill switcher that stays single-line and 360dp-safe in EN/ID.
class SerenTwoSegmentSwitcher extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final List<Key?>? segmentKeys;

  const SerenTwoSegmentSwitcher({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.segmentKeys,
  }) : assert(labels.length == 2);

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final trackBg = isDark
        ? AppColors.serenWarmCardDark
        : AppColors.serenWarmInkLight.withValues(alpha: 0.06);
    final activePillBg = isDark
        ? Color.alphaBlend(
            AppColors.serenLight.withValues(alpha: 0.22),
            AppColors.serenWarmCardDark,
          )
        : AppColors.serenWarmCardLight;
    final activeInk = isDark
        ? AppColors.serenWarmInkDark
        : AppColors.seren;
    final inactiveInk = AppColors.serenWarmTextSecondary(context);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: List.generate(2, (index) {
          final isSelected = selectedIndex == index;
          return Expanded(
            child: InkWell(
              key: segmentKeys != null && index < segmentKeys!.length
                  ? segmentKeys![index]
                  : null,
              onTap: () => onChanged(index),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                constraints: const BoxConstraints(minHeight: 40),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? activePillBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isSelected && !isDark
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      labels[index],
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? activeInk : inactiveInk,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Uppercase quiet open-canvas section header.
class SerenSectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const SerenSectionLabel({
    super.key,
    required this.text,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            text.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: AppColors.serenWarmTextSecondary(context),
            ),
          ),
        ),
          if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

/// Warm Sanctuary text field decoration (`#F3F0EA` Light / `#2C2B29` Dark,
/// `14dp` radius, zero unfocused borders, muted periwinkle focus ring).
InputDecoration serenWarmInputDecoration(
  BuildContext context, {
  String? hintText,
  Widget? prefixIcon,
  Widget? suffixIcon,
  EdgeInsetsGeometry? contentPadding,
}) {
  final isDark = AppColors.isDark(context);
  final accent = serenAccentAdaptive(context);
  return InputDecoration(
    hintText: hintText,
    hintStyle: TextStyle(color: AppColors.textMuted(context)),
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: isDark ? const Color(0xFF2C2B29) : const Color(0xFFF3F0EA),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: accent, width: 1.2),
    ),
    contentPadding: contentPadding ??
        const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
  );
}

/// Primary muted periwinkle `999dp` pill button style for Seren dialogs.
ButtonStyle serenPrimaryPillButtonStyle(BuildContext context) {
  return FilledButton.styleFrom(
    backgroundColor: serenAccentAdaptive(context),
    foregroundColor: Colors.white,
    shape: const StadiumBorder(),
    minimumSize: const Size(88, 44),
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
  );
}

/// Secondary calm neutral text button style for Seren dialogs & prompts.
ButtonStyle serenSecondaryTextButtonStyle(BuildContext context) {
  return TextButton.styleFrom(
    foregroundColor: AppColors.textSecondary(context),
    shape: const StadiumBorder(),
    minimumSize: const Size(64, 44),
  );
}

/// Warm Sanctuary rolling scroll-wheel time picker bottom sheet replacing stock
/// radial Material `showTimePicker`.
Future<TimeOfDay?> showSerenTimePickerSheet(
  BuildContext context, {
  required TimeOfDay initialTime,
  String? title,
}) {
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    backgroundColor: AppColors.serenWarmCard(context),
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _SerenRollingTimePickerSheet(
      initialTime: initialTime,
      title: title,
    ),
  );
}

class _SerenRollingTimePickerSheet extends StatefulWidget {
  final TimeOfDay initialTime;
  final String? title;

  const _SerenRollingTimePickerSheet({
    required this.initialTime,
    this.title,
  });

  @override
  State<_SerenRollingTimePickerSheet> createState() =>
      _SerenRollingTimePickerSheetState();
}

class _SerenRollingTimePickerSheetState
    extends State<_SerenRollingTimePickerSheet> {
  static const int _kLoopBase = 2400;

  late int _hour;
  late int _minute;
  late FixedExtentScrollController _hourCtrl;
  late FixedExtentScrollController _minuteCtrl;

  @override
  void initState() {
    super.initState();
    _hour = widget.initialTime.hour;
    _minute = widget.initialTime.minute;
    _hourCtrl = FixedExtentScrollController(initialItem: _kLoopBase + _hour);
    _minuteCtrl = FixedExtentScrollController(
      initialItem: _kLoopBase + _minute,
    );
  }

  @override
  void dispose() {
    _hourCtrl.dispose();
    _minuteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = AppColors.isDark(context);
    final accent = serenAccentAdaptive(context);
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    final secondaryInk = AppColors.serenWarmTextSecondary(context);
    const double itemExtent = 44;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.scrimHandle(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title ?? l10n.tr('seren_time_picker_title'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: primaryInk,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.20 : 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    formatClockHm(_hour, _minute),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: accent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 210,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: itemExtent + 4,
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.18 : 0.11),
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 78,
                        child: ListWheelScrollView.useDelegate(
                          key: const Key('seren_time_picker_hour_wheel'),
                          controller: _hourCtrl,
                          itemExtent: itemExtent,
                          perspective: 0.003,
                          diameterRatio: 1.5,
                          physics: const FixedExtentScrollPhysics(),
                          onSelectedItemChanged: (idx) {
                            HapticFeedback.selectionClick();
                            setState(() => _hour = idx % 24);
                          },
                          childDelegate: ListWheelChildBuilderDelegate(
                            builder: (context, idx) {
                              final h = ((idx % 24) + 24) % 24;
                              final isSel = h == _hour;
                              return Center(
                                child: Text(
                                  h.toString().padLeft(2, '0'),
                                  style: TextStyle(
                                    fontSize: isSel ? 26 : 19,
                                    fontWeight: isSel
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    color: isSel
                                        ? primaryInk
                                        : secondaryInk.withValues(alpha: 0.55),
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          ':',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 78,
                        child: ListWheelScrollView.useDelegate(
                          key: const Key('seren_time_picker_minute_wheel'),
                          controller: _minuteCtrl,
                          itemExtent: itemExtent,
                          perspective: 0.003,
                          diameterRatio: 1.5,
                          physics: const FixedExtentScrollPhysics(),
                          onSelectedItemChanged: (idx) {
                            HapticFeedback.selectionClick();
                            setState(() => _minute = idx % 60);
                          },
                          childDelegate: ListWheelChildBuilderDelegate(
                            builder: (context, idx) {
                              final m = ((idx % 60) + 60) % 60;
                              final isSel = m == _minute;
                              return Center(
                                child: Text(
                                  m.toString().padLeft(2, '0'),
                                  style: TextStyle(
                                    fontSize: isSel ? 26 : 19,
                                    fontWeight: isSel
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    color: isSel
                                        ? primaryInk
                                        : secondaryInk.withValues(alpha: 0.55),
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  key: const Key('seren_time_picker_cancel_btn'),
                  style: serenSecondaryTextButtonStyle(context),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.tr('common_cancel')),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key('seren_time_picker_save_btn'),
                  style: serenPrimaryPillButtonStyle(context),
                  onPressed: () => Navigator.of(context).pop(
                    TimeOfDay(hour: _hour, minute: _minute),
                  ),
                  child: Text(l10n.tr('common_save')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
