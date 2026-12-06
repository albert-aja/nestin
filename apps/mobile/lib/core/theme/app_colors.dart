import 'package:material_ui/material_ui.dart';

/// Global single source of truth for Nestin's Crisp Neutral Open-Canvas color system.
///
/// Organize & edit all brand, mascot domain, semantic status, open-canvas surface,
/// and extended palette tokens here so palette updates propagate across the entire
/// app from one file.
class AppColors {
  // ---------------------------------------------------------------------------
  // Brand Nestin Muted Sage Green Palette (Wordmark & Root Dock)
  // ---------------------------------------------------------------------------
  static const Color primary = Color(0xFF5F873E); // Muted Sage Green (Light Mode)
  static const Color primaryLight = Color(0xFF88B364); // Muted Sage Green (Dark Mode)
  static const Color primaryDark = Color(0xFF47682C); // Deep Sage Green

  // Top Navbar Wordmark Inks (Crisp Neutral)
  static const Color wordmarkCharcoal = Color(0xFF18181A); // "nest" in Light Mode
  static const Color wordmarkOffWhite = Color(0xFFF2F2F4); // "nest" in Dark Mode

  // Global Secondary Ochre Accent
  static const Color accent = Color(0xFFC99546);
  static const Color accentLight = Color(0xFFDFB066);
  static const Color accentGlow = Color(0x28C99546);

  // ---------------------------------------------------------------------------
  // Mascot Flock Domain Palettes & Semantic Sage
  // ---------------------------------------------------------------------------
  // Roo (Clean Coral — Time, Alarms, Tasks, Habits, Timers & Digital Discipline)
  static const Color roo = Color(0xFFE25D48);
  static const Color rooLight = Color(0xFFE8725E);
  static const Color rooDark = Color(0xFFC44632);
  static const Color rooWash = Color(0xFFFBECE9);
  // Legacy Roo aliases preserved for backward compatibility
  static const Color rooCrimson = roo;
  static const Color rooCrimsonLight = rooLight;
  static const Color rooCrimsonDark = rooDark;

  // Semantic Sage (Completion / Healthy Allowance / Breaks) & Pippin Domain
  static const Color semanticSage = Color(0xFF558E72);
  static const Color semanticSageLight = Color(0xFF76B094);
  static const Color pippin = semanticSage;
  static const Color pippinLight = semanticSageLight;
  static const Color pippinDeep = Color(0xFF42735B);
  static const Color pippinDark = Color(0xFF39634E);
  static const Color pippinWash = Color(0xFFE6F0EB);
  static const Color pippinSoft = pippinWash;

  // Scout (Dusty Denim — Today, Weather, BeforeYouGo & Utilities)
  static const Color scout = Color(0xFF5B82A8);
  static const Color scoutLight = Color(0xFF7EA3C7);
  static const Color scoutDark = Color(0xFF426587);
  static const Color scoutWash = Color(0xFFE6EEF5);
  static const Color scoutSoft = scoutWash;

  // Seren (Muted Periwinkle — Personal Wellness, Sleep, Relaxation & Mental Aid)
  static const Color seren = Color(0xFF7B74A8);
  static const Color serenLight = Color(0xFF9D96C9);
  static const Color serenWash = Color(0xFFECEAF5);
  static const Color serenSoft = serenWash;
  static const Color serenDeep = Color(0xFF645D91);
  static const Color serenDark = Color(0xFF56507F);
  static const Color serenNightTop = Color(0xFF141622);
  static const Color serenNightMid = Color(0xFF1B1C2B);
  static const Color serenNightBottom = Color(0xFF161615);
  static const Color serenNightTextPrimary = Color(0xFFF2EFEA);
  static const Color serenNightTextSecondary = Color(0xFFB8B3C6);
  static const Color serenNightGlass = Color(0xB8232438);
  static const Color serenNightGlassSoft = Color(0x801E1F30);
  // Seren Pass 6B Warm Earthy Sanctuary Open-Canvas tokens
  static const Color serenWarmCanvasLight = Color(0xFFF7F5F0);
  static const Color serenWarmCanvasDark = Color(0xFF161615);
  static const Color serenWarmCardLight = Color(0xFFFFFFFF);
  static const Color serenWarmCardDark = Color(0xFF222120);
  static const Color serenWarmInkLight = Color(0xFF232220);
  static const Color serenWarmSubInkLight = Color(0xFF6E6A63);
  static const Color serenWarmInkDark = Color(0xFFF2EFEA);
  static const Color serenWarmSubInkDark = Color(0xFF9B968F);
  static const Color serenTerracotta = Color(0xFFC96A5B);
  static const Color serenTerracottaLight = Color(0xFFDA8577);

  // Twill (Warm Honey Ochre — Notes, Lists, Wishlist & Personal Money)
  static const Color twill = Color(0xFFC99546);
  static const Color twillLight = Color(0xFFDFB066);
  static const Color twillDeep = Color(0xFFA87830);
  static const Color twillDark = Color(0xFF966927);
  static const Color twillWash = Color(0xFFF7EEDF);
  static const Color twillSoft = twillWash;
  static const Color twillBorder = Color(0xFFEBD8B6);

  // Echo (Warm Cinnamon — Journal, Diary, Memories & Reflection)
  static const Color echo = Color(0xFFB37A4C);
  static const Color echoLight = Color(0xFFCC966B);
  static const Color echoDark = Color(0xFF8C5B35);
  static const Color echoWash = Color(0xFFF4EAE1);

  // ---------------------------------------------------------------------------
  // Dark Theme Surfaces (True Neutral Charcoal — zero brown/sepia, zero blue/indigo cast)
  // ---------------------------------------------------------------------------
  static const Color darkCanvas = Color(0xFF101012); // Open-canvas inner screen background
  static const Color darkBg = Color(0xFF101012);
  static const Color darkRecessed = Color(0xFF161619);
  static const Color darkSheet = Color(0xFF1C1C1F);
  static const Color darkCard = Color(0xFF1C1C1F); // Elevated sheet / root hub card surface
  static const Color darkDock = Color(0xFF1C1C1F);
  static const Color darkPanel = Color(0xFF1C1C1F);
  static const Color darkCardElevated = Color(0xFF222226);
  static const Color darkSurfaceSubtle = Color(0xFF1C1C1F);
  static const Color darkTrack = Color(0xFF26262B);
  static const Color darkHairline = Color(0xFF232328); // 0.5dp hairline divider
  static const Color darkBorder = Color(0xFF232328);
  static const Color darkBorderStrong = Color(0xFF2E2E34);
  static const Color darkTextPrimary = Color(0xFFF2F2F4);
  static const Color darkTextSecondary = Color(0xFF9A9AA2);
  static const Color darkTextMuted = Color(0xFF787880);
  static const Color darkSwitchThumb = Color(0xFFD4D4DA);
  static const Color darkSwitchTrack = Color(0xFF2A2A30);
  static const Color darkSurfaceDeep = Color(0xFF0E0E10);
  static const Color bedsideBg = Color(0xFF101012); // Active alarm / timer bedside dark canvas
  static const Color bedsideSheet = Color(0xFF18181B); // Active alarm challenge dark bedside surface

  // ---------------------------------------------------------------------------
  // Light Theme Surfaces (Crisp Neutral Open-Canvas Sanctuary)
  // ---------------------------------------------------------------------------
  static const Color lightCanvas = Color(0xFFFFFFFF); // Open-canvas inner screen background
  static const Color lightBg = Color(0xFFF7F7F5); // Root hub / sheet subtle-lift background
  static const Color lightRecessed = Color(0xFFF2F2F5); // Whisper-neutral inactive icon toggle fill
  static const Color lightSheet = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightDock = Color(0xFFFFFFFF);
  static const Color lightPanel = Color(0xFFF4F4F6);
  static const Color lightCardElevated = Color(0xFFEFEFF2);
  static const Color lightTrack = Color(0xFFE9E9ED);
  static const Color lightHairline = Color(0xFFE6E6EA); // 0.5dp hairline divider
  static const Color lightBorder = Color(0xFFE6E6EA);
  static const Color lightTextPrimary = Color(0xFF18181A);
  static const Color lightTextSecondary = Color(0xFF6C6C72);
  static const Color lightTextMuted = Color(0xFF8E8E93);
  static const Color lightSwitchThumb = Color(0xFFFFFFFF);
  static const Color lightSwitchTrack = Color(0xFFE4E4E8);

  // ---------------------------------------------------------------------------
  // Neutral Slate & Gray Scale
  // ---------------------------------------------------------------------------
  static const Color slate900 = Color(0xFF0F172A);
  static const Color slate800 = Color(0xFF1E293B);
  static const Color slate700 = Color(0xFF374151);
  static const Color slate600 = Color(0xFF4B5563);
  static const Color slate500 = Color(0xFF64748B);
  static const Color slate400 = Color(0xFF94A3B8);
  static const Color slate300 = Color(0xFFCBD5E1);
  static const Color slate200 = Color(0xFFE2E8F0);
  static const Color slate100 = Color(0xFFF1F5F9);
  static const Color slate50 = Color(0xFFF8FAFC);

  static const Color gray800 = Color(0xFF1F2937);
  static const Color gray300 = Color(0xFFD1D5DB);
  static const Color gray200 = Color(0xFFE5E7EB);

  // ---------------------------------------------------------------------------
  // Functional Status Tokens
  // ---------------------------------------------------------------------------
  static const Color success = Color(0xFF558E72);
  static const Color successLight = Color(0xFF76B094);
  static const Color successDark = Color(0xFF39634E);
  static const Color successSoft = Color(0xFFE6F0EB);

  static const Color warning = Color(0xFFD49448);
  static const Color warningLight = Color(0xFFE0AB68);
  static const Color warningDark = Color(0xFFA86F2A);
  static const Color warningSoft = Color(0xFFFAF1E4);

  static const Color error = Color(0xFFE25D48);
  static const Color errorLight = Color(0xFFE8725E);
  static const Color errorDark = Color(0xFFC44632);
  static const Color errorDeep = Color(0xFFA33422);

  static const Color info = Color(0xFF5B82A8);
  static const Color infoLight = Color(0xFF7EA3C7);
  static const Color infoDark = Color(0xFF426587);
  static const Color infoSoft = Color(0xFFE6EEF5);

  // ---------------------------------------------------------------------------
  // Extended Feature & Semantic Accents
  // ---------------------------------------------------------------------------
  // Hydration / Sky Blue
  static const Color sky = Color(0xFF38BDF8);
  static const Color skyMid = Color(0xFF0EA5E9);
  static const Color skyDark = Color(0xFF0284C7);
  static const Color skyDeep = Color(0xFF0369A1);
  static const Color skySoft = Color(0xFFE0F2FE);
  static const Color skyLight = Color(0xFF93C5FD);

  // Focus / Sleep / Indigo
  static const Color indigo = Color(0xFF6366F1);
  static const Color indigoLight = Color(0xFF818CF8);
  static const Color indigoDark = Color(0xFF4F46E5);
  static const Color indigoDeep = Color(0xFF1E1B4B);
  static const Color indigoSoft = Color(0xFFEEF2FF);

  // Mood / Heart / Rose & Pink
  static const Color pink = Color(0xFFEC4899);
  static const Color pinkLight = Color(0xFFF472B6);
  static const Color rose = Color(0xFFE11D48);
  static const Color roseLight = Color(0xFFFB7185);
  static const Color roseSoft = Color(0xFFFFE4E6);

  // Teal / Cyan / Mint / Fresh Green
  static const Color cyan = Color(0xFF06B6D4);
  static const Color teal = Color(0xFF14B8A6);
  static const Color tealLight = Color(0xFF2DD4BF);
  static const Color tealDark = Color(0xFF0D9488);
  static const Color mint = Color(0xFF6EE7B7);
  static const Color emeraldDeep = Color(0xFF064E3B);
  static const Color green = Color(0xFF558E72);

  // Warm Orange / Coral / Peach
  static const Color orange = Color(0xFFE25D48);
  static const Color orangeLight = Color(0xFFE8725E);
  static const Color orangeDark = Color(0xFFC44632);
  static const Color orangeDeep = Color(0xFFA33422);
  static const Color orangeBrown = Color(0xFF8C3223);
  static const Color orangeSoft = Color(0xFFFBECE9);
  static const Color peachSoft = Color(0xFFFBECE9);
  static const Color coral = Color(0xFFE25D48);

  // Purple / Violet / Electric
  static const Color purple = Color(0xFFA855F7);
  static const Color purpleLight = Color(0xFFC084FC);
  static const Color violetDeep = Color(0xFF5B21B6);
  static const Color violetMidnight = Color(0xFF4C1D95);
  static const Color electricBlue = Color(0xFF5B82A8);
  static const Color electricPurple = Color(0xFF8276B5);

  // ---------------------------------------------------------------------------
  // Alarm & Task Category Colors (Muted Editorial Palette)
  // ---------------------------------------------------------------------------
  static const Color catWakeUp = roo;
  static const Color catWork = scout;
  static const Color catPersonal = seren;
  static const Color catHealth = semanticSage;
  static const Color catActivities = twill;
  static const Color catOther = Color(0xFF787880);

  // ---------------------------------------------------------------------------
  // Context-Aware Adaptive Helpers
  // ---------------------------------------------------------------------------
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// Context-aware Nestin Muted Sage brand accent (`#5F873E` Light / `#88B364` Dark).
  static Color primaryAdaptive(BuildContext context) =>
      isDark(context) ? primaryLight : primary;

  /// Context-aware Roo Clean Coral (`#E25D48` Light / `#E8725E` Dark).
  static Color rooAdaptive(BuildContext context) =>
      isDark(context) ? rooLight : roo;

  /// Context-aware Semantic Sage (`#558E72` Light / `#76B094` Dark).
  static Color sageAdaptive(BuildContext context) =>
      isDark(context) ? semanticSageLight : semanticSage;

  static Color scoutAdaptive(BuildContext context) =>
      isDark(context) ? scoutLight : scout;

  static Color serenAdaptive(BuildContext context) =>
      isDark(context) ? serenLight : seren;

  static Color pippinAdaptive(BuildContext context) =>
      isDark(context) ? pippinLight : pippin;

  static Color twillAdaptive(BuildContext context) =>
      isDark(context) ? twillLight : twill;

  static Color echoAdaptive(BuildContext context) =>
      isDark(context) ? echoLight : echo;

  static Color skyAdaptive(BuildContext context) =>
      isDark(context) ? sky : skyDark;

  /// Resolves the 1-Hero Color Rule card wash: pale pastel wash in Light Mode,
  /// or `12%` of the bird's Dark Accent blended over `#1C1C1F` in Dark Mode.
  static Color heroWash(
    BuildContext context, {
    required Color lightWash,
    required Color darkAccent,
  }) =>
      isDark(context) ? Color.lerp(darkCard, darkAccent, 0.12)! : lightWash;

  /// Resolves the hero wash for a bird domain accent color automatically.
  static Color heroWashForAccent(BuildContext context, Color accent) {
    if (accent == roo || accent == rooLight || accent == rooDark) {
      return heroWash(context, lightWash: rooWash, darkAccent: rooLight);
    }
    if (accent == scout || accent == scoutLight || accent == scoutDark) {
      return heroWash(context, lightWash: scoutWash, darkAccent: scoutLight);
    }
    if (accent == seren || accent == serenLight || accent == serenDark) {
      return heroWash(context, lightWash: serenWash, darkAccent: serenLight);
    }
    if (accent == pippin || accent == pippinLight || accent == pippinDark) {
      return heroWash(context, lightWash: pippinWash, darkAccent: pippinLight);
    }
    if (accent == twill || accent == twillLight || accent == twillDark) {
      return heroWash(context, lightWash: twillWash, darkAccent: twillLight);
    }
    if (accent == echo || accent == echoLight || accent == echoDark) {
      return heroWash(context, lightWash: echoWash, darkAccent: echoLight);
    }
    return isDark(context)
        ? Color.lerp(darkCard, accent, 0.12)!
        : Color.lerp(lightCard, accent, 0.10)!;
  }

  /// Pure continuous open-canvas surface (`#FFFFFF` Light / `#101012` Dark) for
  /// inner utility screens.
  static Color openCanvas(BuildContext context) =>
      isDark(context) ? darkCanvas : lightCanvas;

  static Color scaffoldBg(BuildContext context) =>
      isDark(context) ? darkBg : lightBg;

  static Color dockSurface(BuildContext context) =>
      isDark(context) ? darkDock : lightDock;

  static Color recessedSurface(BuildContext context) =>
      isDark(context) ? darkRecessed : lightRecessed;

  /// Whisper-neutral inactive icon toggle fill (`#F2F2F5` Light / `#1C1C1F` Dark).
  static Color inactiveIconFill(BuildContext context) =>
      isDark(context) ? darkCard : lightRecessed;

  static Color sheetSurface(BuildContext context) =>
      isDark(context) ? darkSheet : lightSheet;

  static Color cardSurface(BuildContext context) =>
      isDark(context) ? darkCard : lightCard;

  static Color elevatedSurface(BuildContext context) =>
      isDark(context) ? darkPanel : lightPanel;

  static Color trackSurface(BuildContext context) =>
      isDark(context) ? darkTrack : lightTrack;

  /// Ultra-thin `0.5dp` hairline divider color (`#E6E6EA` Light / `#232328` Dark).
  static Color hairline(BuildContext context) =>
      isDark(context) ? darkHairline : lightHairline;

  /// Semantic alias for `0.5dp` hairline dividers on open-canvas inner screens.
  static Color divider(BuildContext context) => hairline(context);

  static Color border(BuildContext context) =>
      isDark(context) ? darkBorder : lightBorder;

  static Color subtleFill(BuildContext context) => isDark(context)
      ? Colors.white.withValues(alpha: 0.06)
      : Colors.black.withValues(alpha: 0.035);

  static Color scrimHandle(BuildContext context) =>
      isDark(context) ? Colors.white24 : Colors.black26;

  static Color textPrimary(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? darkTextSecondary : lightTextSecondary;

  static Color textMuted(BuildContext context) =>
      isDark(context) ? darkTextMuted : lightTextMuted;

  /// Picks [dark] in dark mode and [light] in light mode for tinted
  /// labels or decorative highlights that need extra contrast on light surfaces.
  static Color adaptive(
    BuildContext context, {
    required Color dark,
    required Color light,
  }) =>
      isDark(context) ? dark : light;

  /// Warm Earthy Sanctuary scaffold background for Seren Body Care screens.
  static Color serenWarmCanvas(BuildContext context) => adaptive(
        context,
        dark: serenWarmCanvasDark,
        light: serenWarmCanvasLight,
      );

  /// Warm Earthy Sanctuary elevated borderless card surface.
  static Color serenWarmCard(BuildContext context) => adaptive(
        context,
        dark: serenWarmCardDark,
        light: serenWarmCardLight,
      );

  /// Warm Earthy Sanctuary primary text ink.
  static Color serenWarmTextPrimary(BuildContext context) => adaptive(
        context,
        dark: serenWarmInkDark,
        light: serenWarmInkLight,
      );

  /// Warm Earthy Sanctuary secondary text ink.
  static Color serenWarmTextSecondary(BuildContext context) => adaptive(
        context,
        dark: serenWarmSubInkDark,
        light: serenWarmSubInkLight,
      );

  /// Muted terracotta warning/curfew accent (adaptive light/dark).
  static Color serenTerracottaAdaptive(BuildContext context) => adaptive(
        context,
        dark: serenTerracottaLight,
        light: serenTerracotta,
      );

  /// Single Hero wash surface for Seren Body Care screens.
  static Color serenHeroSurface(BuildContext context) => isDark(context)
      ? Color.alphaBlend(serenLight.withValues(alpha: 0.12), serenWarmCardDark)
      : serenWash;
}
