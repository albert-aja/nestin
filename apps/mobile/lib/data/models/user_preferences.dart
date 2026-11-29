import 'package:material_ui/material_ui.dart';
import '../../core/l10n/app_language.dart';
import '../../core/l10n/app_localizations.dart';
import '../../ui/screens/nest/treehouse_painters.dart';
import '../../ui/screens/splash/seasonal_loading_theme.dart';
import 'challenge_profile.dart';

/// Auto-lock timeout options after leaving the Diary / backgrounding the app.
enum DiaryAutoLockDelay {
  immediately,
  oneMinute,
  fiveMinutes,
}

extension DiaryAutoLockDelayExt on DiaryAutoLockDelay {
  Duration get duration => switch (this) {
        DiaryAutoLockDelay.immediately => Duration.zero,
        DiaryAutoLockDelay.oneMinute => const Duration(minutes: 1),
        DiaryAutoLockDelay.fiveMinutes => const Duration(minutes: 5),
      };

  String get label => switch (this) {
        DiaryAutoLockDelay.immediately => 'Immediately',
        DiaryAutoLockDelay.oneMinute => '1 minute',
        DiaryAutoLockDelay.fiveMinutes => '5 minutes',
      };

  String get shortLabel => switch (this) {
        DiaryAutoLockDelay.immediately => 'Instant',
        DiaryAutoLockDelay.oneMinute => '1 min',
        DiaryAutoLockDelay.fiveMinutes => '5 min',
      };

  String get description => switch (this) {
        DiaryAutoLockDelay.immediately =>
          'Re-lock as soon as you leave Diary',
        DiaryAutoLockDelay.oneMinute =>
          'Re-lock 1 minute after leaving Diary',
        DiaryAutoLockDelay.fiveMinutes =>
          'Re-lock 5 minutes after leaving Diary',
      };

  String localizedLabel(AppLocalizations l10n) => switch (this) {
        DiaryAutoLockDelay.immediately => l10n.tr('autolock_immediately'),
        DiaryAutoLockDelay.oneMinute => l10n.tr('autolock_one_minute'),
        DiaryAutoLockDelay.fiveMinutes => l10n.tr('autolock_five_minutes'),
      };

  String localizedShortLabel(AppLocalizations l10n) => switch (this) {
        DiaryAutoLockDelay.immediately => l10n.tr('autolock_short_immediately'),
        DiaryAutoLockDelay.oneMinute => l10n.tr('autolock_short_one_minute'),
        DiaryAutoLockDelay.fiveMinutes => l10n.tr('autolock_short_five_minutes'),
      };

  String localizedDescription(AppLocalizations l10n) => switch (this) {
        DiaryAutoLockDelay.immediately => l10n.tr('autolock_desc_immediately'),
        DiaryAutoLockDelay.oneMinute => l10n.tr('autolock_desc_one_minute'),
        DiaryAutoLockDelay.fiveMinutes => l10n.tr('autolock_desc_five_minutes'),
      };
}

/// Configurable dwell duration & animation speed on cold launch (`SplashScreen`).
enum SplashSpeed {
  quick,
  normal,
  relaxed,
  instant,
}

extension SplashSpeedExt on SplashSpeed {
  Duration get duration => switch (this) {
        SplashSpeed.quick => const Duration(milliseconds: 800),
        SplashSpeed.normal => const Duration(milliseconds: 1400),
        SplashSpeed.relaxed => const Duration(milliseconds: 2200),
        SplashSpeed.instant => Duration.zero,
      };

  Duration get animationDuration => switch (this) {
        SplashSpeed.quick => const Duration(milliseconds: 650),
        SplashSpeed.normal => const Duration(milliseconds: 1100),
        SplashSpeed.relaxed => const Duration(milliseconds: 1500),
        SplashSpeed.instant => Duration.zero,
      };

  bool get isInstant => this == SplashSpeed.instant;

  String localizedLabel(AppLocalizations l10n) => switch (this) {
        SplashSpeed.quick => l10n.tr('splash_speed_quick'),
        SplashSpeed.normal => l10n.tr('splash_speed_normal'),
        SplashSpeed.relaxed => l10n.tr('splash_speed_relaxed'),
        SplashSpeed.instant => l10n.tr('splash_speed_instant'),
      };

  String localizedShortLabel(AppLocalizations l10n) => switch (this) {
        SplashSpeed.quick => l10n.tr('splash_speed_short_quick'),
        SplashSpeed.normal => l10n.tr('splash_speed_short_normal'),
        SplashSpeed.relaxed => l10n.tr('splash_speed_short_relaxed'),
        SplashSpeed.instant => l10n.tr('splash_speed_short_instant'),
      };

  String localizedDescription(AppLocalizations l10n) => switch (this) {
        SplashSpeed.quick => l10n.tr('splash_speed_desc_quick'),
        SplashSpeed.normal => l10n.tr('splash_speed_desc_normal'),
        SplashSpeed.relaxed => l10n.tr('splash_speed_desc_relaxed'),
        SplashSpeed.instant => l10n.tr('splash_speed_desc_instant'),
      };

  static SplashSpeed fromName(String? name) {
    return SplashSpeed.values.firstWhere(
      (e) => e.name == name,
      orElse: () => SplashSpeed.normal,
    );
  }
}

/// View presentation mode for the Nest tab (`NestTreehouseScreen`).
enum NestViewMode {
  roomsGrid,
  treehouseScene,
}

extension NestViewModeExt on NestViewMode {
  bool get isScene => this == NestViewMode.treehouseScene;

  String localizedLabel(AppLocalizations l10n) => switch (this) {
        NestViewMode.roomsGrid => l10n.tr('nest_view_rooms_grid'),
        NestViewMode.treehouseScene => l10n.tr('nest_view_treehouse_scene'),
      };

  static NestViewMode fromName(String? name) {
    return NestViewMode.values.firstWhere(
      (e) => e.name == name,
      orElse: () => NestViewMode.roomsGrid,
    );
  }
}

/// Companion rooms supporting customizable long-press micro-actions on
/// [NestTreehouseScreen] (both 2×3 Grid cards and Cutaway Treehouse rooms).
enum TreehouseBirdRoom {
  roo,
  scout,
  seren,
  pippin,
  twill,
  echo,
}

/// Selectable per-bird long-press micro-actions on [NestTreehouseScreen].
enum TreehouseLongPressAction {
  // Roo (Time, Alarms & Focus)
  rooToggleNextAlarm,
  rooStartPomodoro25,
  rooNewAlarm,

  // Scout (Everyday Guide)
  scoutBeforeYouGo,
  scoutMarkAllReady,
  scoutLocationReminders,

  // Seren (Calm & Wellness)
  serenAddGlass,
  serenPlayRain30m,
  serenMentalAid,

  // Pippin (Reading & Hobbies)
  pippinReadingTracker,
  pippinLogPages10,
  pippinHobbyPractice,

  // Twill (Notes, Wishlists & Offline Personal Money)
  twillQuickNote,
  twillLogExpense,
  twillQuickWishlist,

  // Echo (Journal, Gratitude & Inspiration)
  echoShakeGratitudeJar,
  echoQuickDiary,
  echoDailyInspiration,
}

extension TreehouseBirdRoomExt on TreehouseBirdRoom {
  String get id => name;

  String get displayName => switch (this) {
        TreehouseBirdRoom.roo => 'Roo',
        TreehouseBirdRoom.scout => 'Scout',
        TreehouseBirdRoom.seren => 'Seren',
        TreehouseBirdRoom.pippin => 'Pippin',
        TreehouseBirdRoom.twill => 'Twill',
        TreehouseBirdRoom.echo => 'Echo',
      };

  String get subtitleKey => switch (this) {
        TreehouseBirdRoom.roo => 'nest_roo_subtitle',
        TreehouseBirdRoom.scout => 'nest_scout_subtitle',
        TreehouseBirdRoom.seren => 'nest_seren_subtitle',
        TreehouseBirdRoom.pippin => 'nest_pippin_subtitle',
        TreehouseBirdRoom.twill => 'nest_twill_subtitle',
        TreehouseBirdRoom.echo => 'nest_echo_subtitle',
      };

  String get avatarSpriteAsset => switch (this) {
        TreehouseBirdRoom.roo => 'assets/mascots/sprites/roo/welcome.png',
        TreehouseBirdRoom.scout => 'assets/mascots/sprites/scout/briefing.png',
        TreehouseBirdRoom.seren => 'assets/mascots/sprites/seren/hello.png',
        TreehouseBirdRoom.pippin => 'assets/mascots/sprites/pippin/discover.png',
        TreehouseBirdRoom.twill => 'assets/mascots/sprites/twill/noted.png',
        TreehouseBirdRoom.echo => 'assets/mascots/sprites/echo/reflect.png',
      };

  TreehouseLongPressAction get defaultAction => switch (this) {
        TreehouseBirdRoom.roo => TreehouseLongPressAction.rooToggleNextAlarm,
        TreehouseBirdRoom.scout => TreehouseLongPressAction.scoutBeforeYouGo,
        TreehouseBirdRoom.seren => TreehouseLongPressAction.serenAddGlass,
        TreehouseBirdRoom.pippin =>
          TreehouseLongPressAction.pippinReadingTracker,
        TreehouseBirdRoom.twill => TreehouseLongPressAction.twillQuickNote,
        TreehouseBirdRoom.echo =>
          TreehouseLongPressAction.echoShakeGratitudeJar,
      };

  List<TreehouseLongPressAction> get availableActions => switch (this) {
        TreehouseBirdRoom.roo => const [
            TreehouseLongPressAction.rooToggleNextAlarm,
            TreehouseLongPressAction.rooStartPomodoro25,
            TreehouseLongPressAction.rooNewAlarm,
          ],
        TreehouseBirdRoom.scout => const [
            TreehouseLongPressAction.scoutBeforeYouGo,
            TreehouseLongPressAction.scoutMarkAllReady,
            TreehouseLongPressAction.scoutLocationReminders,
          ],
        TreehouseBirdRoom.seren => const [
            TreehouseLongPressAction.serenAddGlass,
            TreehouseLongPressAction.serenPlayRain30m,
            TreehouseLongPressAction.serenMentalAid,
          ],
        TreehouseBirdRoom.pippin => const [
            TreehouseLongPressAction.pippinReadingTracker,
            TreehouseLongPressAction.pippinLogPages10,
            TreehouseLongPressAction.pippinHobbyPractice,
          ],
        TreehouseBirdRoom.twill => const [
            TreehouseLongPressAction.twillQuickNote,
            TreehouseLongPressAction.twillLogExpense,
            TreehouseLongPressAction.twillQuickWishlist,
          ],
        TreehouseBirdRoom.echo => const [
            TreehouseLongPressAction.echoShakeGratitudeJar,
            TreehouseLongPressAction.echoQuickDiary,
            TreehouseLongPressAction.echoDailyInspiration,
          ],
      };

  static TreehouseBirdRoom? fromIdOrNull(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final b in TreehouseBirdRoom.values) {
      if (b.id == raw) return b;
    }
    return null;
  }
}

extension TreehouseLongPressActionExt on TreehouseLongPressAction {
  String get labelKey => switch (this) {
        TreehouseLongPressAction.rooToggleNextAlarm =>
          'treehouse_lp_roo_toggle_alarm',
        TreehouseLongPressAction.rooStartPomodoro25 =>
          'treehouse_lp_roo_pomodoro_25',
        TreehouseLongPressAction.rooNewAlarm => 'treehouse_lp_roo_new_alarm',
        TreehouseLongPressAction.scoutBeforeYouGo =>
          'treehouse_lp_scout_before_you_go',
        TreehouseLongPressAction.scoutMarkAllReady =>
          'treehouse_lp_scout_mark_ready',
        TreehouseLongPressAction.scoutLocationReminders =>
          'treehouse_lp_scout_location_reminders',
        TreehouseLongPressAction.serenAddGlass => 'treehouse_lp_seren_add_glass',
        TreehouseLongPressAction.serenPlayRain30m =>
          'treehouse_lp_seren_rain_30',
        TreehouseLongPressAction.serenMentalAid =>
          'treehouse_lp_seren_mental_aid',
        TreehouseLongPressAction.pippinReadingTracker =>
          'treehouse_lp_pippin_reading_tracker',
        TreehouseLongPressAction.pippinLogPages10 =>
          'treehouse_lp_pippin_log_10_pages',
        TreehouseLongPressAction.pippinHobbyPractice =>
          'treehouse_lp_pippin_hobby_practice',
        TreehouseLongPressAction.twillQuickNote =>
          'treehouse_lp_twill_quick_note',
        TreehouseLongPressAction.twillLogExpense =>
          'treehouse_lp_twill_log_expense',
        TreehouseLongPressAction.twillQuickWishlist =>
          'treehouse_lp_twill_quick_wishlist',
        TreehouseLongPressAction.echoShakeGratitudeJar =>
          'treehouse_lp_echo_shake_jar',
        TreehouseLongPressAction.echoQuickDiary =>
          'treehouse_lp_echo_quick_diary',
        TreehouseLongPressAction.echoDailyInspiration =>
          'treehouse_lp_echo_daily_inspiration',
      };

  IconData get icon => switch (this) {
        TreehouseLongPressAction.rooToggleNextAlarm => Icons.alarm_on_rounded,
        TreehouseLongPressAction.rooStartPomodoro25 => Icons.timer_outlined,
        TreehouseLongPressAction.rooNewAlarm => Icons.add_alarm_rounded,
        TreehouseLongPressAction.scoutBeforeYouGo => Icons.checklist_rtl_rounded,
        TreehouseLongPressAction.scoutMarkAllReady =>
          Icons.task_alt_rounded,
        TreehouseLongPressAction.scoutLocationReminders =>
          Icons.place_outlined,
        TreehouseLongPressAction.serenAddGlass => Icons.water_drop_outlined,
        TreehouseLongPressAction.serenPlayRain30m => Icons.grain_rounded,
        TreehouseLongPressAction.serenMentalAid => Icons.spa_outlined,
        TreehouseLongPressAction.pippinReadingTracker =>
          Icons.menu_book_rounded,
        TreehouseLongPressAction.pippinLogPages10 =>
          Icons.bookmark_added_outlined,
        TreehouseLongPressAction.pippinHobbyPractice =>
          Icons.palette_outlined,
        TreehouseLongPressAction.twillQuickNote => Icons.edit_note_rounded,
        TreehouseLongPressAction.twillLogExpense =>
          Icons.account_balance_wallet_outlined,
        TreehouseLongPressAction.twillQuickWishlist =>
          Icons.card_giftcard_rounded,
        TreehouseLongPressAction.echoShakeGratitudeJar =>
          Icons.auto_awesome_outlined,
        TreehouseLongPressAction.echoQuickDiary => Icons.book_outlined,
        TreehouseLongPressAction.echoDailyInspiration =>
          Icons.lightbulb_outline_rounded,
      };

  String localizedLabel(AppLocalizations l10n) => l10n.tr(labelKey);

  static TreehouseLongPressAction? fromNameOrNull(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final a in TreehouseLongPressAction.values) {
      if (a.name == raw) return a;
    }
    return null;
  }
}

class UserPreferences {
  final ThemeMode themeMode;
  final AppLanguage language;
  final bool use24Hour;
  final bool weekStartMonday;
  final int defaultSnoozeMinutes;
  final double defaultVolume;
  final bool defaultGradualVolume;
  final int defaultGradualSeconds;
  final bool defaultVibration;
  final String defaultSound;
  final WakeUpChallengeProfile globalChallengeProfile;
  final bool isBiometricEnabled;
  final bool isDiaryLockEnabled;
  final bool isAppLockEnabled;
  final String? securityPin;
  final String? securityPinHint;
  final DiaryAutoLockDelay diaryAutoLockDelay;
  final bool showJournalPrompts;
  final bool showThrowbacks;
  final bool hasCompletedOnboarding;
  final bool showWidgetMascots;
  final SplashSpeed splashSpeed;
  final SeasonalSplashTheme? seasonalSplashOverride;
  final String? customSplashPhotoPath;
  final String? activeRemoteSplashPackSlug;
  final List<String> installedRemoteSplashPackSlugs;
  final Map<String, String> installedRemoteSplashPackPaths;
  final NestViewMode nestViewMode;
  final TreehouseDayPhase? treehousePhaseOverride;
  final bool treehouseParallaxEnabled;
  final Map<String, TreehouseLongPressAction> treehouseLongPressActions;
  final bool hasDismissedTreehouseMicroActionCoachmark;

  const UserPreferences({
    this.themeMode = ThemeMode.dark,
    this.language = AppLanguage.en,
    this.use24Hour = false,
    this.weekStartMonday = true,
    this.defaultSnoozeMinutes = 9,
    this.defaultVolume = 0.85,
    this.defaultGradualVolume = true,
    this.defaultGradualSeconds = 60,
    this.defaultVibration = true,
    this.defaultSound = 'rooster_dawn',
    required this.globalChallengeProfile,
    this.isBiometricEnabled = false,
    this.isDiaryLockEnabled = false,
    this.isAppLockEnabled = false,
    this.securityPin,
    this.securityPinHint,
    this.diaryAutoLockDelay = DiaryAutoLockDelay.oneMinute,
    this.showJournalPrompts = true,
    this.showThrowbacks = true,
    this.hasCompletedOnboarding = false,
    this.showWidgetMascots = true,
    this.splashSpeed = SplashSpeed.normal,
    this.seasonalSplashOverride,
    this.customSplashPhotoPath,
    this.activeRemoteSplashPackSlug,
    this.installedRemoteSplashPackSlugs = const [],
    this.installedRemoteSplashPackPaths = const {},
    this.nestViewMode = NestViewMode.roomsGrid,
    this.treehousePhaseOverride,
    this.treehouseParallaxEnabled = true,
    this.treehouseLongPressActions = const {},
    this.hasDismissedTreehouseMicroActionCoachmark = false,
  });

  /// Resolves the configured long-press micro-action for [bird], falling back
  /// safely to [TreehouseBirdRoomExt.defaultAction] when unset or invalid.
  TreehouseLongPressAction longPressActionFor(TreehouseBirdRoom bird) {
    final chosen = treehouseLongPressActions[bird.id];
    if (chosen != null && bird.availableActions.contains(chosen)) {
      return chosen;
    }
    return bird.defaultAction;
  }

  factory UserPreferences.defaults() {
    return UserPreferences(
      globalChallengeProfile: WakeUpChallengeProfile.defaultProfile(),
    );
  }

  UserPreferences copyWith({
    ThemeMode? themeMode,
    AppLanguage? language,
    bool? use24Hour,
    bool? weekStartMonday,
    int? defaultSnoozeMinutes,
    double? defaultVolume,
    bool? defaultGradualVolume,
    int? defaultGradualSeconds,
    bool? defaultVibration,
    String? defaultSound,
    WakeUpChallengeProfile? globalChallengeProfile,
    bool? isBiometricEnabled,
    bool? isDiaryLockEnabled,
    bool? isAppLockEnabled,
    String? securityPin,
    bool? clearPin,
    String? securityPinHint,
    bool? clearPinHint,
    DiaryAutoLockDelay? diaryAutoLockDelay,
    bool? showJournalPrompts,
    bool? showThrowbacks,
    bool? hasCompletedOnboarding,
    bool? showWidgetMascots,
    SplashSpeed? splashSpeed,
    SeasonalSplashTheme? seasonalSplashOverride,
    bool clearSeasonalSplashOverride = false,
    String? customSplashPhotoPath,
    bool clearCustomSplashPhotoPath = false,
    String? activeRemoteSplashPackSlug,
    bool clearActiveRemoteSplashPackSlug = false,
    List<String>? installedRemoteSplashPackSlugs,
    Map<String, String>? installedRemoteSplashPackPaths,
    NestViewMode? nestViewMode,
    TreehouseDayPhase? treehousePhaseOverride,
    bool clearTreehousePhaseOverride = false,
    bool? treehouseParallaxEnabled,
    Map<String, TreehouseLongPressAction>? treehouseLongPressActions,
    bool? hasDismissedTreehouseMicroActionCoachmark,
  }) {
    return UserPreferences(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      use24Hour: use24Hour ?? this.use24Hour,
      weekStartMonday: weekStartMonday ?? this.weekStartMonday,
      defaultSnoozeMinutes: defaultSnoozeMinutes ?? this.defaultSnoozeMinutes,
      defaultVolume: defaultVolume ?? this.defaultVolume,
      defaultGradualVolume: defaultGradualVolume ?? this.defaultGradualVolume,
      defaultGradualSeconds:
          defaultGradualSeconds ?? this.defaultGradualSeconds,
      defaultVibration: defaultVibration ?? this.defaultVibration,
      defaultSound: defaultSound ?? this.defaultSound,
      globalChallengeProfile:
          globalChallengeProfile ?? this.globalChallengeProfile,
      isBiometricEnabled: isBiometricEnabled ?? this.isBiometricEnabled,
      isDiaryLockEnabled: isDiaryLockEnabled ?? this.isDiaryLockEnabled,
      isAppLockEnabled: isAppLockEnabled ?? this.isAppLockEnabled,
      securityPin: clearPin == true ? null : (securityPin ?? this.securityPin),
      securityPinHint: clearPinHint == true
          ? null
          : (securityPinHint ?? this.securityPinHint),
      diaryAutoLockDelay: diaryAutoLockDelay ?? this.diaryAutoLockDelay,
      showJournalPrompts: showJournalPrompts ?? this.showJournalPrompts,
      showThrowbacks: showThrowbacks ?? this.showThrowbacks,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      showWidgetMascots: showWidgetMascots ?? this.showWidgetMascots,
      splashSpeed: splashSpeed ?? this.splashSpeed,
      seasonalSplashOverride: clearSeasonalSplashOverride
          ? null
          : (seasonalSplashOverride ?? this.seasonalSplashOverride),
      customSplashPhotoPath: clearCustomSplashPhotoPath
          ? null
          : (customSplashPhotoPath ?? this.customSplashPhotoPath),
      activeRemoteSplashPackSlug: clearActiveRemoteSplashPackSlug
          ? null
          : (activeRemoteSplashPackSlug ?? this.activeRemoteSplashPackSlug),
      installedRemoteSplashPackSlugs: installedRemoteSplashPackSlugs ??
          this.installedRemoteSplashPackSlugs,
      installedRemoteSplashPackPaths: installedRemoteSplashPackPaths ??
          this.installedRemoteSplashPackPaths,
      nestViewMode: nestViewMode ?? this.nestViewMode,
      treehousePhaseOverride: clearTreehousePhaseOverride
          ? null
          : (treehousePhaseOverride ?? this.treehousePhaseOverride),
      treehouseParallaxEnabled:
          treehouseParallaxEnabled ?? this.treehouseParallaxEnabled,
      treehouseLongPressActions:
          treehouseLongPressActions ?? this.treehouseLongPressActions,
      hasDismissedTreehouseMicroActionCoachmark:
          hasDismissedTreehouseMicroActionCoachmark ??
              this.hasDismissedTreehouseMicroActionCoachmark,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'themeMode': themeMode.name,
      'language': language.code,
      'use24Hour': use24Hour,
      'weekStartMonday': weekStartMonday,
      'defaultSnoozeMinutes': defaultSnoozeMinutes,
      'defaultVolume': defaultVolume,
      'defaultGradualVolume': defaultGradualVolume,
      'defaultGradualSeconds': defaultGradualSeconds,
      'defaultVibration': defaultVibration,
      'defaultSound': defaultSound,
      'globalChallengeProfile': globalChallengeProfile.toJson(),
      'isBiometricEnabled': isBiometricEnabled,
      'isDiaryLockEnabled': isDiaryLockEnabled,
      'isAppLockEnabled': isAppLockEnabled,
      'securityPin': securityPin,
      'securityPinHint': securityPinHint,
      'diaryAutoLockDelay': diaryAutoLockDelay.name,
      'showJournalPrompts': showJournalPrompts,
      'showThrowbacks': showThrowbacks,
      'hasCompletedOnboarding': hasCompletedOnboarding,
      'showWidgetMascots': showWidgetMascots,
      'splashSpeed': splashSpeed.name,
      'seasonalSplashOverride': seasonalSplashOverride?.name,
      'customSplashPhotoPath': customSplashPhotoPath,
      'activeRemoteSplashPackSlug': activeRemoteSplashPackSlug,
      'installedRemoteSplashPackSlugs': installedRemoteSplashPackSlugs,
      'installedRemoteSplashPackPaths': installedRemoteSplashPackPaths,
      'nestViewMode': nestViewMode.name,
      'treehousePhaseOverride': treehousePhaseOverride?.name,
      'treehouseParallaxEnabled': treehouseParallaxEnabled,
      'treehouseLongPressActions': treehouseLongPressActions.map(
        (key, value) => MapEntry(key, value.name),
      ),
      'hasDismissedTreehouseMicroActionCoachmark':
          hasDismissedTreehouseMicroActionCoachmark,
    };
  }

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    final themeName = json['themeMode'] as String? ?? 'dark';
    final theme = ThemeMode.values.firstWhere(
      (e) => e.name == themeName,
      orElse: () => ThemeMode.dark,
    );
    final delayName = json['diaryAutoLockDelay'] as String? ?? 'oneMinute';
    final autoLockDelay = DiaryAutoLockDelay.values.firstWhere(
      (e) => e.name == delayName,
      orElse: () => DiaryAutoLockDelay.oneMinute,
    );
    final globalProfileJson = json['globalChallengeProfile'];
    final globalProfile = globalProfileJson != null
        ? WakeUpChallengeProfile.fromJson(
            globalProfileJson as Map<String, dynamic>,
          )
        : WakeUpChallengeProfile.defaultProfile();

    final parsedLongPressMap = <String, TreehouseLongPressAction>{};
    if (json['treehouseLongPressActions'] is Map) {
      for (final entry in (json['treehouseLongPressActions'] as Map).entries) {
        final bird = TreehouseBirdRoomExt.fromIdOrNull(entry.key.toString());
        final action = TreehouseLongPressActionExt.fromNameOrNull(
          entry.value?.toString(),
        );
        if (bird != null &&
            action != null &&
            bird.availableActions.contains(action)) {
          parsedLongPressMap[bird.id] = action;
        }
      }
    }

    return UserPreferences(
      themeMode: theme,
      language: AppLanguageExt.fromCode(json['language'] as String?),
      use24Hour: json['use24Hour'] as bool? ?? false,
      weekStartMonday: json['weekStartMonday'] as bool? ?? true,
      defaultSnoozeMinutes: json['defaultSnoozeMinutes'] as int? ?? 9,
      defaultVolume: (json['defaultVolume'] as num?)?.toDouble() ?? 0.85,
      defaultGradualVolume: json['defaultGradualVolume'] as bool? ?? true,
      defaultGradualSeconds: json['defaultGradualSeconds'] as int? ?? 60,
      defaultVibration: json['defaultVibration'] as bool? ?? true,
      defaultSound: json['defaultSound'] as String? ?? 'rooster_dawn',
      globalChallengeProfile: globalProfile,
      isBiometricEnabled: json['isBiometricEnabled'] as bool? ?? false,
      isDiaryLockEnabled: json['isDiaryLockEnabled'] as bool? ?? false,
      isAppLockEnabled: json['isAppLockEnabled'] as bool? ?? false,
      securityPin: json['securityPin'] as String?,
      securityPinHint: json['securityPinHint'] as String?,
      diaryAutoLockDelay: autoLockDelay,
      showJournalPrompts: json['showJournalPrompts'] as bool? ?? true,
      showThrowbacks: json['showThrowbacks'] as bool? ?? true,
      hasCompletedOnboarding: json['hasCompletedOnboarding'] as bool? ?? false,
      showWidgetMascots: json['showWidgetMascots'] as bool? ?? true,
      splashSpeed: SplashSpeedExt.fromName(json['splashSpeed'] as String?),
      seasonalSplashOverride: SeasonalSplashThemeExt.fromNameOrNull(
        json['seasonalSplashOverride'] as String?,
      ),
      customSplashPhotoPath: json['customSplashPhotoPath'] as String?,
      activeRemoteSplashPackSlug: json['activeRemoteSplashPackSlug'] as String?,
      installedRemoteSplashPackSlugs:
          (json['installedRemoteSplashPackSlugs'] is List)
              ? (json['installedRemoteSplashPackSlugs'] as List)
                  .map((e) => e.toString())
                  .toList(growable: false)
              : const [],
      installedRemoteSplashPackPaths:
          (json['installedRemoteSplashPackPaths'] is Map)
              ? (json['installedRemoteSplashPackPaths'] as Map).map(
                  (k, v) => MapEntry(k.toString(), v.toString()),
                )
              : const {},
      nestViewMode: NestViewModeExt.fromName(json['nestViewMode'] as String?),
      treehousePhaseOverride: TreehouseDayPhaseX.fromNameOrNull(
        json['treehousePhaseOverride'] as String?,
      ),
      treehouseParallaxEnabled:
          json['treehouseParallaxEnabled'] as bool? ?? true,
      treehouseLongPressActions: Map.unmodifiable(parsedLongPressMap),
      hasDismissedTreehouseMicroActionCoachmark:
          json['hasDismissedTreehouseMicroActionCoachmark'] as bool? ?? false,
    );
  }
}

