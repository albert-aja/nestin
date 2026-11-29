import 'package:material_ui/material_ui.dart';

/// Global single source of truth for Nestin's color system.
///
/// Organize & edit all brand, mascot domain, semantic status, surface, and
/// extended palette tokens here so rebranding or palette updates propagate
/// across the entire app from one file.
class AppColors {
  // ---------------------------------------------------------------------------
  // Brand Nestin Muted Sage Green Palette ("Warm Earthy Sanctuary")
  // ---------------------------------------------------------------------------
  static const Color primary = Color(0xFF5F873E); // Muted Sage Green (Light Mode)
  static const Color primaryLight = Color(0xFF88B364); // Muted Sage Green (Dark Mode)
  static const Color primaryDark = Color(0xFF47682C); // Deep Sage Green

  // Top Navbar Wordmark Inks
  static const Color wordmarkCharcoal = Color(0xFF232220); // "nest" in Light Mode
  static const Color wordmarkOffWhite = Color(0xFFF2EFEA); // "nest" in Dark Mode

  // Global Warm Honey Secondary Accent
  static const Color accent = Color(0xFFC99546); // Warm Honey Ochre
  static const Color accentLight = Color(0xFFDFB066);
  static const Color accentGlow = Color(0x28C99546);

  // ---------------------------------------------------------------------------
  // Mascot Flock Domain Palettes — 6 Muted Earthy Bird Accents
  // (Light Accent / Dark Accent / Light Hero Pale Wash)
  // ---------------------------------------------------------------------------
  // Roo (Terracotta — Time, Alarms, Tasks, Habits & Digital Discipline)
  static const Color roo = Color(0xFFC96A5B);
  static const Color rooLight = Color(0xFFDA8577);
  static const Color rooDark = Color(0xFFA44F42);
  static const Color rooWash = Color(0xFFF5E7E3);
  // Legacy Roo aliases preserved for backward compatibility
  static const Color rooCrimson = roo;
  static const Color rooCrimsonLight = rooLight;
  static const Color rooCrimsonDark = rooDark;

  // Scout (Dusty Denim — Today, Weather, BeforeYouGo & Utilities)
  static const Color scout = Color(0xFF5B82A8);
  static const Color scoutLight = Color(0xFF7EA3C7);
  static const Color scoutDark = Color(0xFF426587);
  static const Color scoutWash = Color(0xFFE6EEF5);
  static const Color scoutSoft = scoutWash;

  // Seren (Muted Periwinkle — Personal Wellness, Sleep, Relaxation & Mental Aid)
  static const Color seren = Color(0xFF8276B5);
  static const Color serenLight = Color(0xFFA398D1);
  static const Color serenWash = Color(0xFFECEAF6);
  static const Color serenSoft = serenWash;
  static const Color serenDeep = Color(0xFF6B5FA0);
  static const Color serenDark = Color(0xFF5D528F);

  // Pippin (Earthy Sage — Reading, Hobbies, Bucket List & Inspiration)
  static const Color pippin = Color(0xFF558E72);
  static const Color pippinLight = Color(0xFF76B094);
  static const Color pippinDeep = Color(0xFF42735B);
  static const Color pippinDark = Color(0xFF39634E);
  static const Color pippinWash = Color(0xFFE6F0EB);
  static const Color pippinSoft = pippinWash;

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
  // Dark Theme Surfaces (Warm Neutral Charcoal — zero blue/indigo cast)
  // ---------------------------------------------------------------------------
  static const Color darkBg = Color(0xFF161615);
  static const Color darkRecessed = Color(0xFF1A1918);
  static const Color darkSheet = Color(0xFF1D1C1B);
  static const Color darkCard = Color(0xFF222120);
  static const Color darkDock = Color(0xFF2A2927);
  static const Color darkPanel = Color(0xFF282725);
  static const Color darkCardElevated = Color(0xFF2C2B29);
  static const Color darkSurfaceSubtle = Color(0xFF2C2B29);
  static const Color darkTrack = Color(0xFF33322F);
  static const Color darkBorder = Color(0xFF353330);
  static const Color darkBorderStrong = Color(0xFF3A3835);
  static const Color darkTextPrimary = Color(0xFFF2EFEA);
  static const Color darkTextSecondary = Color(0xFF9B968F);
  static const Color darkTextMuted = Color(0xFF7B766F);
  static const Color darkSwitchThumb = Color(0xFFB5B0A8);
  static const Color darkSwitchTrack = Color(0xFF3A3835);
  static const Color darkSurfaceDeep = Color(0xFF10100F);
  static const Color bedsideBg = Color(0xFF121110); // Active alarm bedside warm dark surface
  static const Color bedsideSheet = Color(0xFF1E1D1B); // Active alarm challenge bedside dialog surface

  // ---------------------------------------------------------------------------
  // Light Theme Surfaces (Warm Oat Sanctuary)
  // ---------------------------------------------------------------------------
  static const Color lightBg = Color(0xFFF7F5F0);
  static const Color lightRecessed = Color(0xFFEFECE5);
  static const Color lightSheet = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightDock = Color(0xFFFFFFFF);
  static const Color lightPanel = Color(0xFFF2EFE9);
  static const Color lightCardElevated = Color(0xFFECE8DF);
  static const Color lightTrack = Color(0xFFE4DFD6);
  static const Color lightBorder = Color(0xFFE3DED5);
  static const Color lightTextPrimary = Color(0xFF232220);
  static const Color lightTextSecondary = Color(0xFF6E6A63);
  static const Color lightTextMuted = Color(0xFF8B867E);
  static const Color lightSwitchThumb = Color(0xFFC5C0B8);
  static const Color lightSwitchTrack = Color(0xFFE3DED5);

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
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFF34D399);
  static const Color successDark = Color(0xFF047857);
  static const Color successSoft = Color(0xFFECFDF5);

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFBBF24);
  static const Color warningDark = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFEF3C7);

  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFF87171);
  static const Color errorDark = Color(0xFFDC2626);
  static const Color errorDeep = Color(0xFFB91C1C);

  static const Color info = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFF60A5FA);
  static const Color infoDark = Color(0xFF1D4ED8);
  static const Color infoSoft = Color(0xFFEFF6FF);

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
  static const Color green = Color(0xFF22C55E);

  // Warm Orange / Coral / Peach
  static const Color orange = Color(0xFFF97316);
  static const Color orangeLight = Color(0xFFFB923C);
  static const Color orangeDark = Color(0xFFEA580C);
  static const Color orangeDeep = Color(0xFFC2410C);
  static const Color orangeBrown = Color(0xFF9A3412);
  static const Color orangeSoft = Color(0xFFFFEDD5);
  static const Color peachSoft = Color(0xFFFFEFE6);
  static const Color coral = Color(0xFFFF8A65);

  // Purple / Violet / Electric
  static const Color purple = Color(0xFFA855F7);
  static const Color purpleLight = Color(0xFFC084FC);
  static const Color violetDeep = Color(0xFF5B21B6);
  static const Color violetMidnight = Color(0xFF4C1D95);
  static const Color electricBlue = Color(0xFF3A86FF);
  static const Color electricPurple = Color(0xFF8338EC);

  // ---------------------------------------------------------------------------
  // Alarm Category Colors
  // ---------------------------------------------------------------------------
  static const Color catWakeUp = accent;
  static const Color catWork = electricBlue;
  static const Color catPersonal = electricPurple;
  static const Color catHealth = success;
  static const Color catActivities = Color(0xFF06D6A0);
  static const Color catOther = Color(0xFF6C757D);

  // ---------------------------------------------------------------------------
  // Context-Aware Adaptive Helpers
  // ---------------------------------------------------------------------------
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// Context-aware Nestin Muted Sage brand accent (`#5F873E` Light / `#88B364` Dark).
  static Color primaryAdaptive(BuildContext context) =>
      isDark(context) ? primaryLight : primary;

  static Color rooAdaptive(BuildContext context) =>
      isDark(context) ? rooLight : roo;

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
  /// or `12%` of the bird's Dark Accent blended over `#222120` in Dark Mode.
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

  static Color scaffoldBg(BuildContext context) =>
      isDark(context) ? darkBg : lightBg;

  static Color dockSurface(BuildContext context) =>
      isDark(context) ? darkDock : lightDock;

  static Color recessedSurface(BuildContext context) =>
      isDark(context) ? darkRecessed : lightRecessed;

  static Color sheetSurface(BuildContext context) =>
      isDark(context) ? darkSheet : lightSheet;

  static Color cardSurface(BuildContext context) =>
      isDark(context) ? darkCard : lightCard;

  static Color elevatedSurface(BuildContext context) =>
      isDark(context) ? darkPanel : lightPanel;

  static Color trackSurface(BuildContext context) =>
      isDark(context) ? darkTrack : lightTrack;

  static Color border(BuildContext context) =>
      isDark(context) ? darkBorder : lightBorder;

  static Color subtleFill(BuildContext context) => isDark(context)
      ? Colors.white.withValues(alpha: 0.06)
      : Colors.black.withValues(alpha: 0.04);

  static Color scrimHandle(BuildContext context) =>
      isDark(context) ? Colors.white24 : Colors.black26;

  static Color textPrimary(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? darkTextSecondary : lightTextSecondary;

  static Color textMuted(BuildContext context) =>
      isDark(context) ? darkTextMuted : lightTextMuted;

  /// Picks [dark] in dark mode and [light] in light mode for tinted
  /// labels or decorative highlights that need extra contrast on light cards.
  static Color adaptive(
    BuildContext context, {
    required Color dark,
    required Color light,
  }) =>
      isDark(context) ? dark : light;
}
