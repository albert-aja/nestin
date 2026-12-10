import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../providers/settings_provider.dart';

/// Safely watches [T] from Provider without throwing if a minimal test tree
/// omits optional domain providers.
T? tryWatchProvider<T>(BuildContext context) {
  try {
    return Provider.of<T>(context);
  } on ProviderNotFoundException {
    return null;
  }
}

/// Safely reads [T] without listening.
T? tryReadProvider<T>(BuildContext context) {
  try {
    return Provider.of<T>(context, listen: false);
  } on ProviderNotFoundException {
    return null;
  }
}

/// Unified Warm Earthy Sanctuary card decoration enforcing the 1-Hero Color Rule:
/// - **Hero card (`heroTintColor != null`):** Soft pale pastel wash in Light Mode
///   or `12%` of the bird's Dark Accent blended over `#222120` in Dark Mode.
/// - **Secondary cards (`heroTintColor == null`):** Neutral `#FFFFFF` (Light) /
///   `#222120` (Dark) with zero outline borders and whisper-soft Light Mode shadow.
BoxDecoration birdHouseCardDecoration(
  BuildContext context, {
  Color? heroTintColor,
  double radius = 20,
}) {
  final isDark = AppColors.isDark(context);
  final surfaceColor = heroTintColor != null
      ? AppColors.heroWashForAccent(context, heroTintColor)
      : AppColors.cardSurface(context);

  return BoxDecoration(
    color: surfaceColor,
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

/// Clean Hero bird sprite stage — no glowing halo ring, matching the calm
/// Warm Earthy Sanctuary system.
class BirdHeroSpriteHalo extends StatelessWidget {
  final String assetPath;
  final Color accentColor;
  final IconData fallbackIcon;
  final double size;

  const BirdHeroSpriteHalo({
    super.key,
    required this.assetPath,
    required this.accentColor,
    required this.fallbackIcon,
    this.size = 76,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        assetPath,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Icon(
          fallbackIcon,
          size: size * 0.54,
          color: accentColor,
        ),
      ),
    );
  }
}

/// Borderless `999dp` status pill with a `6dp` colored status dot and crisp
/// `AppColors.textPrimary(context)` ink.
class BirdStatusPill extends StatelessWidget {
  final String label;
  final Color dotColor;
  final bool tabular;
  final Key? pillKey;
  final Color? textColor;
  final bool onTintedHero;

  const BirdStatusPill({
    super.key,
    required this.label,
    required this.dotColor,
    this.tabular = false,
    this.pillKey,
    this.textColor,
    this.onTintedHero = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final bgColor = onTintedHero
        ? AppColors.tintedHeroSecondaryPillBg(context, dotColor)
        : dotColor.withValues(alpha: isDark ? 0.18 : 0.12);
    final inkColor = onTintedHero
        ? AppColors.tintedHeroSecondaryPillFg(context)
        : (textColor ?? AppColors.textPrimary(context));

    return Container(
      key: pillKey,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: inkColor,
                fontFeatures:
                    tabular ? const [FontFeature.tabularFigures()] : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean shared AppBar for every Bird House screen: Back arrow, House title,
/// and subtle subtitle (no redundant boxed bird avatar).
PreferredSizeWidget buildBirdHouseAppBar(
  BuildContext context, {
  required String title,
  required String subtitle,
  String? spriteAsset,
  Color? accentColor,
  IconData? fallbackIcon,
  List<Widget>? actions,
  PreferredSizeWidget? bottom,
}) {
  return AppBar(
    titleSpacing: 4,
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary(context),
          ),
        ),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w400,
            color: AppColors.textSecondary(context),
          ),
        ),
      ],
    ),
    actions: actions,
    bottom: bottom,
  );
}

/// Section header inside a Bird House screen.
class BirdSectionLabel extends StatelessWidget {
  final String text;
  final Color? accentColor;

  const BirdSectionLabel({
    super.key,
    required this.text,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          if (accentColor != null) ...[
            Container(
              width: 4,
              height: 14,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
                color: AppColors.textPrimary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Borderless scannable tool tile used inside each Bird House's 2-column grid.
class BirdToolTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;
  final Widget? trailingBadge;
  final Key? tileKey;

  const BirdToolTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.onTap,
    this.trailingBadge,
    this.tileKey,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return InkWell(
      key: tileKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        padding: const EdgeInsets.all(16),
        decoration: birdHouseCardDecoration(context, radius: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: isDark ? 0.16 : 0.11),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: accentColor,
                  ),
                ),
                const Spacer(),
                if (trailingBadge != null)
                  trailingBadge!
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textSecondary(context),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w400,
                height: 1.25,
                color: AppColors.textSecondary(context),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Renders a responsive 2-column grid of equal-height rows without fixed aspect
/// ratios, preventing RenderFlex overflows on narrow screens (`<= 390dp`).
class BirdToolGrid extends StatelessWidget {
  final List<Widget> tiles;
  final double spacing;

  const BirdToolGrid({
    super.key,
    required this.tiles,
    this.spacing = 10,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < tiles.length; i += 2) {
      final left = tiles[i];
      final right = i + 1 < tiles.length ? tiles[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 < tiles.length ? spacing : 0),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: left),
                SizedBox(width: spacing),
                Expanded(child: right ?? const SizedBox.shrink()),
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

/// Wraps an existing embedded sub-screen (such as `CalendarScreen` or
/// `DiaryEntriesScreen`) with a clean Back AppBar and optional Diary auto-lock
/// lifecycle hooks.
class BirdToolPageScaffold extends StatefulWidget {
  final String title;
  final Widget child;
  final bool trackDiaryLifecycle;

  const BirdToolPageScaffold({
    super.key,
    required this.title,
    required this.child,
    this.trackDiaryLifecycle = false,
  });

  @override
  State<BirdToolPageScaffold> createState() => _BirdToolPageScaffoldState();
}

class _BirdToolPageScaffoldState extends State<BirdToolPageScaffold> {
  SettingsProvider? _settingsProvider;

  @override
  void initState() {
    super.initState();
    if (widget.trackDiaryLifecycle) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _settingsProvider = tryReadProvider<SettingsProvider>(context);
        _settingsProvider?.notifyDiaryEntered();
      });
    }
  }

  @override
  void dispose() {
    if (widget.trackDiaryLifecycle) {
      _settingsProvider?.notifyDiaryLeft();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg(context),
      appBar: AppBar(
        backgroundColor: AppColors.scaffoldBg(context),
        surfaceTintColor: Colors.transparent,
        title: Text(widget.title),
      ),
      body: widget.child,
    );
  }
}

/// Wraps two closely related sub-screens (e.g. Tasks & Routines, or Memories &
/// Timeline) in a clean 2-tab page with a back button.
class BirdTwoTabPageScaffold extends StatelessWidget {
  final String title;
  final Color accentColor;
  final String firstLabel;
  final IconData firstIcon;
  final Widget firstChild;
  final String secondLabel;
  final IconData secondIcon;
  final Widget secondChild;
  final int initialIndex;

  const BirdTwoTabPageScaffold({
    super.key,
    required this.title,
    required this.accentColor,
    required this.firstLabel,
    required this.firstIcon,
    required this.firstChild,
    required this.secondLabel,
    required this.secondIcon,
    required this.secondChild,
    this.initialIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialIndex.clamp(0, 1),
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBg(context),
        appBar: AppBar(
          backgroundColor: AppColors.scaffoldBg(context),
          surfaceTintColor: Colors.transparent,
          title: Text(title),
          bottom: TabBar(
            indicatorColor: accentColor,
            labelColor: accentColor,
            unselectedLabelColor: AppColors.textSecondary(context),
            indicatorWeight: 3,
            labelStyle:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            tabs: [
              Tab(icon: Icon(firstIcon, size: 18), text: firstLabel),
              Tab(icon: Icon(secondIcon, size: 18), text: secondLabel),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            firstChild,
            secondChild,
          ],
        ),
      ),
    );
  }
}

/// Unified Alive Open-Canvas Sanctuary card surface decoration across Bird
/// houses and inner screens:
/// - Light: opaque `#FFFFFF`, `0.5dp` edge hairline (`7%` `#232220`), whisper
///   shadow (`5%` black, `blurRadius: 14`, `Offset(0, 4)`).
/// - Dark: `#222120` borderless `20dp` surface.
BoxDecoration sanctuarySurfaceDecoration(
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

/// Borderless soft-filled [InputDecoration] (`#F2EFE9` Light / `#2A2927` Dark)
/// with a clean domain-accent focus ring (zero green/gray outlines).
InputDecoration sanctuarySoftInputDecoration(
  BuildContext context, {
  required Color focusColor,
  String? labelText,
  String? hintText,
  String? prefixText,
  String? helperText,
  IconData? prefixIcon,
  Widget? prefixIconWidget,
  Widget? suffixIcon,
  bool isDense = false,
}) {
  final isDark = AppColors.isDark(context);
  final fill = isDark ? const Color(0xFF2A2927) : const Color(0xFFF2EFE9);
  final radius = BorderRadius.circular(14);
  return InputDecoration(
    labelText: labelText,
    hintText: hintText,
    prefixText: prefixText,
    helperText: helperText,
    isDense: isDense,
    filled: true,
    fillColor: fill,
    labelStyle: TextStyle(color: AppColors.textSecondary(context)),
    floatingLabelStyle: TextStyle(
      color: focusColor,
      fontWeight: FontWeight.w600,
    ),
    prefixIcon: prefixIconWidget ??
        (prefixIcon != null
            ? Icon(prefixIcon, size: 19, color: AppColors.textSecondary(context))
            : null),
    suffixIcon: suffixIcon,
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
      borderSide: BorderSide(color: focusColor, width: 1.6),
    ),
    contentPadding: EdgeInsets.symmetric(
      horizontal: 14,
      vertical: isDense ? 10 : 12,
    ),
  );
}

/// Sculpted domain-accent circular `+` button (`48dp` tap target) replacing
/// legacy floating action buttons on inner screens.
Widget sanctuarySculptedAddButton({
  required BuildContext context,
  Key? buttonKey,
  required Color accentColor,
  required String tooltip,
  required VoidCallback onPressed,
}) {
  return Tooltip(
    message: tooltip,
    child: Material(
      type: MaterialType.transparency,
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
                color: accentColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.28),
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
    ),
  );
}

/// Crisp white-thumb domain-tinted Switch for Twill & Echo open-canvas screens.
Widget sanctuarySwitch({
  required BuildContext context,
  Key? switchKey,
  required Color activeTrackColor,
  required bool value,
  required ValueChanged<bool>? onChanged,
}) {
  final isDark = AppColors.isDark(context);
  return Switch(
    key: switchKey,
    value: value,
    onChanged: onChanged,
    thumbColor: WidgetStateProperty.all(Colors.white),
    trackColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return activeTrackColor;
      return isDark ? AppColors.darkSwitchTrack : AppColors.lightSwitchTrack;
    }),
    trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
  );
}

/// Minimal dock-free inner screen header with Back navigation, `Plus Jakarta
/// Sans` bold title, optional subtitle, and trailing actions (`48dp` targets).
class SanctuaryInnerHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Key? backButtonKey;
  final bool showBackButton;

  const SanctuaryInnerHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.backButtonKey,
    this.showBackButton = true,
  });

  @override
  Widget build(BuildContext context) {
    final canPop = showBackButton && Navigator.of(context).canPop();
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (canPop)
            IconButton(
              key: backButtonKey,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(
                Icons.arrow_back_rounded,
                color: AppColors.textPrimary(context),
              ),
              onPressed: () => Navigator.of(context).maybePop(),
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
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.35,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}
