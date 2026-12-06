import 'package:material_ui/material_ui.dart';

/// Seasonal themes used for the Phase-2 wallpaper loading screen after the
/// initial Nestin logo banner.
enum SeasonalSplashTheme {
  everydaySunnyPicnic,
  everydayTreehouse,
  everydayFireplace,
  everydayStarlight,
  newYear,
  lunarLantern,
  friendshipLetters,
  eidLantern,
  springBloom,
  earthDay,
  summerSun,
  midsummerKite,
  midAutumn,
  autumnHarvest,
  halloween,
  cozyLantern,
  gratitudeHarvest,
  christmas,
}

extension SeasonalSplashThemeExt on SeasonalSplashTheme {
  String get labelKey => switch (this) {
        SeasonalSplashTheme.everydaySunnyPicnic =>
          'splash_season_opt_everyday_picnic',
        SeasonalSplashTheme.everydayTreehouse =>
          'splash_season_opt_everyday_treehouse',
        SeasonalSplashTheme.everydayFireplace =>
          'splash_season_opt_everyday_fireplace',
        SeasonalSplashTheme.everydayStarlight =>
          'splash_season_opt_everyday_starlight',
        SeasonalSplashTheme.newYear => 'splash_season_opt_new_year',
        SeasonalSplashTheme.lunarLantern => 'splash_season_opt_lunar',
        SeasonalSplashTheme.friendshipLetters => 'splash_season_opt_friendship',
        SeasonalSplashTheme.eidLantern => 'splash_season_opt_eid',
        SeasonalSplashTheme.springBloom => 'splash_season_opt_spring',
        SeasonalSplashTheme.earthDay => 'splash_season_opt_earth_day',
        SeasonalSplashTheme.summerSun => 'splash_season_opt_summer',
        SeasonalSplashTheme.midsummerKite => 'splash_season_opt_midsummer',
        SeasonalSplashTheme.midAutumn => 'splash_season_opt_mid_autumn',
        SeasonalSplashTheme.autumnHarvest => 'splash_season_opt_autumn',
        SeasonalSplashTheme.halloween => 'splash_season_opt_halloween',
        SeasonalSplashTheme.cozyLantern => 'splash_season_opt_cozy',
        SeasonalSplashTheme.gratitudeHarvest => 'splash_season_opt_gratitude',
        SeasonalSplashTheme.christmas => 'splash_season_opt_christmas',
      };

  bool get isEveryday => switch (this) {
        SeasonalSplashTheme.everydaySunnyPicnic ||
        SeasonalSplashTheme.everydayTreehouse ||
        SeasonalSplashTheme.everydayFireplace ||
        SeasonalSplashTheme.everydayStarlight =>
          true,
        _ => false,
      };

  static SeasonalSplashTheme? fromNameOrNull(String? name) {
    if (name == null || name.isEmpty || name == 'auto') return null;
    for (final value in SeasonalSplashTheme.values) {
      if (value.name == name) return value;
    }
    return null;
  }
}

/// Category distinguishing Everyday (non-seasonal), Seasonal/Holiday, and
/// Safe-Zone Daily Affirmation Lock-Screen downloadable wallpaper packs.
enum WallpaperPackCategory {
  everyday,
  seasonal,
  lockScreen,
}

/// Visual and localized specification for a seasonal loading wallpaper.
class SeasonalLoadingSpec {
  final SeasonalSplashTheme theme;
  final String badgeKey;
  final String titleKey;
  final String subtitleKey;
  final String mascotAsset;
  final String? wallpaperAsset;
  final String? customWallpaperFilePath;
  final String? remotePackSlug;
  final List<Color> darkGradient;
  final List<Color> lightGradient;
  final Color accentColor;
  final Color secondaryAccentColor;

  const SeasonalLoadingSpec({
    required this.theme,
    required this.badgeKey,
    required this.titleKey,
    required this.subtitleKey,
    required this.mascotAsset,
    this.wallpaperAsset,
    this.customWallpaperFilePath,
    this.remotePackSlug,
    required this.darkGradient,
    required this.lightGradient,
    required this.accentColor,
    required this.secondaryAccentColor,
  });

  bool get hasCustomPhoto =>
      !hasRemotePack &&
      customWallpaperFilePath != null &&
      customWallpaperFilePath!.trim().isNotEmpty;

  bool get hasRemotePack =>
      remotePackSlug != null && remotePackSlug!.trim().isNotEmpty;

  SeasonalLoadingSpec copyWith({
    SeasonalSplashTheme? theme,
    String? badgeKey,
    String? titleKey,
    String? subtitleKey,
    String? mascotAsset,
    String? wallpaperAsset,
    String? customWallpaperFilePath,
    String? remotePackSlug,
    List<Color>? darkGradient,
    List<Color>? lightGradient,
    Color? accentColor,
    Color? secondaryAccentColor,
  }) {
    return SeasonalLoadingSpec(
      theme: theme ?? this.theme,
      badgeKey: badgeKey ?? this.badgeKey,
      titleKey: titleKey ?? this.titleKey,
      subtitleKey: subtitleKey ?? this.subtitleKey,
      mascotAsset: mascotAsset ?? this.mascotAsset,
      wallpaperAsset: wallpaperAsset ?? this.wallpaperAsset,
      customWallpaperFilePath:
          customWallpaperFilePath ?? this.customWallpaperFilePath,
      remotePackSlug: remotePackSlug ?? this.remotePackSlug,
      darkGradient: darkGradient ?? this.darkGradient,
      lightGradient: lightGradient ?? this.lightGradient,
      accentColor: accentColor ?? this.accentColor,
      secondaryAccentColor: secondaryAccentColor ?? this.secondaryAccentColor,
    );
  }
}

/// Metadata for a curated downloadable wallpaper pack (both Everyday
/// non-seasonal and Seasonal/Holiday) in the `/api/v1/media` backend catalog
/// that users can download, preview, and activate for Phase 2 of [SplashScreen]
/// or as a Daily Affirmation Lock-Screen backdrop.
class RemoteHolidayWallpaperPack {
  final String id;
  final String slug;
  final WallpaperPackCategory category;
  final String optionLabelKey;
  final String badgeKey;
  final String titleKey;
  final String subtitleKey;
  final String bundledPreviewAsset;
  final String mascotAsset;
  final String storageBucket;
  final String storagePath;
  final String? publicUrl;
  final int byteSize;
  final String mascotDomain;
  final SeasonalSplashTheme pairedParticlesTheme;
  final List<Color> darkGradient;
  final List<Color> lightGradient;
  final Color accentColor;
  final Color secondaryAccentColor;

  const RemoteHolidayWallpaperPack({
    required this.id,
    required this.slug,
    this.category = WallpaperPackCategory.seasonal,
    required this.optionLabelKey,
    required this.badgeKey,
    required this.titleKey,
    required this.subtitleKey,
    required this.bundledPreviewAsset,
    required this.mascotAsset,
    this.storageBucket = 'public-media',
    required this.storagePath,
    this.publicUrl,
    required this.byteSize,
    required this.mascotDomain,
    required this.pairedParticlesTheme,
    required this.darkGradient,
    required this.lightGradient,
    required this.accentColor,
    required this.secondaryAccentColor,
  });

  bool get isEveryday => category == WallpaperPackCategory.everyday;
  bool get isSeasonal => category == WallpaperPackCategory.seasonal;
  bool get isLockScreen => category == WallpaperPackCategory.lockScreen;

  String get formattedSizeKb => '${(byteSize / 1024).round()} KB';

  RemoteHolidayWallpaperPack mergeRemoteMetadata(Map<String, dynamic> json) {
    return RemoteHolidayWallpaperPack(
      id: (json['id'] as String?) ?? id,
      slug: (json['slug'] as String?) ?? slug,
      category: category,
      optionLabelKey: optionLabelKey,
      badgeKey: badgeKey,
      titleKey: titleKey,
      subtitleKey: subtitleKey,
      bundledPreviewAsset: bundledPreviewAsset,
      mascotAsset: mascotAsset,
      storageBucket: (json['storageBucket'] as String?) ?? storageBucket,
      storagePath: (json['storagePath'] as String?) ?? storagePath,
      publicUrl: (json['publicUrl'] as String?) ?? publicUrl,
      byteSize: (json['byteSize'] is num)
          ? (json['byteSize'] as num).toInt()
          : byteSize,
      mascotDomain: (json['mascotDomain'] as String?) ?? mascotDomain,
      pairedParticlesTheme: pairedParticlesTheme,
      darkGradient: darkGradient,
      lightGradient: lightGradient,
      accentColor: accentColor,
      secondaryAccentColor: secondaryAccentColor,
    );
  }

  SeasonalLoadingSpec toLoadingSpec({String? localCachedFilePath}) {
    return SeasonalLoadingSpec(
      theme: pairedParticlesTheme,
      badgeKey: badgeKey,
      titleKey: titleKey,
      subtitleKey: subtitleKey,
      mascotAsset: mascotAsset,
      wallpaperAsset: bundledPreviewAsset,
      customWallpaperFilePath: localCachedFilePath,
      remotePackSlug: slug,
      darkGradient: darkGradient,
      lightGradient: lightGradient,
      accentColor: accentColor,
      secondaryAccentColor: secondaryAccentColor,
    );
  }
}

/// Curated catalog of remote seasonal/holiday wallpaper packs from the `media`
/// backend module (`/api/v1/media?assetType=wallpaper`).
class RemoteHolidayWallpaperCatalog {
  const RemoteHolidayWallpaperCatalog._();

  static const List<RemoteHolidayWallpaperPack> packs = [
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000003',
      slug: 'cherry-blossom-picnic',
      optionLabelKey: 'splash_pack_cherry_blossom_opt',
      badgeKey: 'splash_pack_cherry_blossom_badge',
      titleKey: 'splash_pack_cherry_blossom_title',
      subtitleKey: 'splash_pack_cherry_blossom_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/seasonal/cherry_blossom_picnic.jpg',
      mascotAsset:
          'assets/mascots/sprites/ensembles/trio_inspiration_quote_atelier.png',
      storagePath: 'wallpapers/seasonal/cherry_blossom_picnic.jpg',
      byteSize: 262144,
      mascotDomain: 'pippin',
      pairedParticlesTheme: SeasonalSplashTheme.springBloom,
      darkGradient: [
        Color(0xFF1F1624),
        Color(0xFF332030),
        Color(0xFF1A2822),
      ],
      lightGradient: [
        Color(0xFFFDF2F8),
        Color(0xFFFCE7F3),
        Color(0xFFECFDF5),
      ],
      accentColor: Color(0xFFEC4899),
      secondaryAccentColor: Color(0xFFF9A8D4),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000004',
      slug: 'winter-snow-cabin',
      optionLabelKey: 'splash_pack_winter_cabin_opt',
      badgeKey: 'splash_pack_winter_cabin_badge',
      titleKey: 'splash_pack_winter_cabin_title',
      subtitleKey: 'splash_pack_winter_cabin_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/seasonal/winter_snow_cabin.jpg',
      mascotAsset:
          'assets/mascots/sprites/ensembles/trio_evening_wind_down_crew.png',
      storagePath: 'wallpapers/seasonal/winter_snow_cabin.jpg',
      byteSize: 278528,
      mascotDomain: 'echo',
      pairedParticlesTheme: SeasonalSplashTheme.christmas,
      darkGradient: [
        Color(0xFF0E1B2A),
        Color(0xFF1A2D42),
        Color(0xFF281C18),
      ],
      lightGradient: [
        Color(0xFFEFF6FF),
        Color(0xFFE0F2FE),
        Color(0xFFFEF3C7),
      ],
      accentColor: Color(0xFF38BDF8),
      secondaryAccentColor: Color(0xFFFBBF24),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000005',
      slug: 'sunset-seaside-lighthouse',
      optionLabelKey: 'splash_pack_seaside_lighthouse_opt',
      badgeKey: 'splash_pack_seaside_lighthouse_badge',
      titleKey: 'splash_pack_seaside_lighthouse_title',
      subtitleKey: 'splash_pack_seaside_lighthouse_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/seasonal/sunset_seaside_lighthouse.jpg',
      mascotAsset:
          'assets/mascots/sprites/ensembles/trio_travel_adventure_packers.png',
      storagePath: 'wallpapers/seasonal/sunset_seaside_lighthouse.jpg',
      byteSize: 253952,
      mascotDomain: 'scout',
      pairedParticlesTheme: SeasonalSplashTheme.summerSun,
      darkGradient: [
        Color(0xFF1D162B),
        Color(0xFF382032),
        Color(0xFF152938),
      ],
      lightGradient: [
        Color(0xFFFFF7ED),
        Color(0xFFFFEDD5),
        Color(0xFFE0F2FE),
      ],
      accentColor: Color(0xFFF97316),
      secondaryAccentColor: Color(0xFFFDE047),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000006',
      slug: 'tropical-bamboo-mist',
      optionLabelKey: 'splash_pack_bamboo_mist_opt',
      badgeKey: 'splash_pack_bamboo_mist_badge',
      titleKey: 'splash_pack_bamboo_mist_title',
      subtitleKey: 'splash_pack_bamboo_mist_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/seasonal/tropical_bamboo_mist.jpg',
      mascotAsset: 'assets/mascots/sprites/seren/bamboo_rain_lantern.png',
      storagePath: 'wallpapers/seasonal/tropical_bamboo_mist.jpg',
      byteSize: 249856,
      mascotDomain: 'seren',
      pairedParticlesTheme: SeasonalSplashTheme.earthDay,
      darkGradient: [
        Color(0xFF0C221C),
        Color(0xFF15352C),
        Color(0xFF1A2823),
      ],
      lightGradient: [
        Color(0xFFECFDF5),
        Color(0xFFD1FAE5),
        Color(0xFFE0F2FE),
      ],
      accentColor: Color(0xFF10B981),
      secondaryAccentColor: Color(0xFF6EE7B7),
    ),
    // -------------------------------------------------------------------------
    // Everyday (Non-Seasonal) Downloadable Wallpaper Packs
    // -------------------------------------------------------------------------
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000007',
      slug: 'botanical-greenhouse',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_botanical_greenhouse_opt',
      badgeKey: 'splash_pack_botanical_greenhouse_badge',
      titleKey: 'splash_pack_botanical_greenhouse_title',
      subtitleKey: 'splash_pack_botanical_greenhouse_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_botanical_greenhouse.jpg',
      mascotAsset: 'assets/mascots/sprites/pippin/discover.png',
      storagePath: 'wallpapers/everyday/everyday_botanical_greenhouse.jpg',
      byteSize: 258048,
      mascotDomain: 'pippin',
      pairedParticlesTheme: SeasonalSplashTheme.everydaySunnyPicnic,
      darkGradient: [
        Color(0xFF0E2119),
        Color(0xFF173428),
        Color(0xFF1F2B20),
      ],
      lightGradient: [
        Color(0xFFECFDF5),
        Color(0xFFD1FAE5),
        Color(0xFFFEF9C3),
      ],
      accentColor: Color(0xFF10B981),
      secondaryAccentColor: Color(0xFF6EE7B7),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000008',
      slug: 'cozy-library-rain',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_cozy_library_opt',
      badgeKey: 'splash_pack_cozy_library_badge',
      titleKey: 'splash_pack_cozy_library_title',
      subtitleKey: 'splash_pack_cozy_library_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_cozy_library_rain.jpg',
      mascotAsset: 'assets/mascots/sprites/echo/reflect.png',
      storagePath: 'wallpapers/everyday/everyday_cozy_library_rain.jpg',
      byteSize: 266240,
      mascotDomain: 'echo',
      pairedParticlesTheme: SeasonalSplashTheme.everydayFireplace,
      darkGradient: [
        Color(0xFF18141F),
        Color(0xFF282032),
        Color(0xFF211A18),
      ],
      lightGradient: [
        Color(0xFFFEF3C7),
        Color(0xFFF3E8FF),
        Color(0xFFE2E8F0),
      ],
      accentColor: Color(0xFFD97706),
      secondaryAccentColor: Color(0xFFA78BFA),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000009',
      slug: 'morning-bakery-veranda',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_morning_bakery_opt',
      badgeKey: 'splash_pack_morning_bakery_badge',
      titleKey: 'splash_pack_morning_bakery_title',
      subtitleKey: 'splash_pack_morning_bakery_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_morning_bakery_veranda.jpg',
      mascotAsset: 'assets/mascots/sprites/twill/organized.png',
      storagePath: 'wallpapers/everyday/everyday_morning_bakery_veranda.jpg',
      byteSize: 247808,
      mascotDomain: 'twill',
      pairedParticlesTheme: SeasonalSplashTheme.everydayTreehouse,
      darkGradient: [
        Color(0xFF221811),
        Color(0xFF352419),
        Color(0xFF241D18),
      ],
      lightGradient: [
        Color(0xFFFFFBEB),
        Color(0xFFFEF3C7),
        Color(0xFFFFEDD5),
      ],
      accentColor: Color(0xFFF59E0B),
      secondaryAccentColor: Color(0xFFFDE68A),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000010',
      slug: 'hilltop-stargazing',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_hilltop_stargazing_opt',
      badgeKey: 'splash_pack_hilltop_stargazing_badge',
      titleKey: 'splash_pack_hilltop_stargazing_title',
      subtitleKey: 'splash_pack_hilltop_stargazing_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_hilltop_stargazing.jpg',
      mascotAsset: 'assets/mascots/sprites/echo/stargazing.png',
      storagePath: 'wallpapers/everyday/everyday_hilltop_stargazing.jpg',
      byteSize: 241664,
      mascotDomain: 'echo',
      pairedParticlesTheme: SeasonalSplashTheme.everydayStarlight,
      darkGradient: [
        Color(0xFF0A1124),
        Color(0xFF15203E),
        Color(0xFF1A1730),
      ],
      lightGradient: [
        Color(0xFFEEF2FF),
        Color(0xFFE0E7FF),
        Color(0xFFF3E8FF),
      ],
      accentColor: Color(0xFF8B5CF6),
      secondaryAccentColor: Color(0xFF93C5FD),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000011',
      slug: 'mountain-camp-morning',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_mountain_camp_opt',
      badgeKey: 'splash_pack_mountain_camp_badge',
      titleKey: 'splash_pack_mountain_camp_title',
      subtitleKey: 'splash_pack_mountain_camp_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_mountain_camp.jpg',
      mascotAsset: 'assets/mascots/sprites/scout/ready.png',
      storagePath: 'wallpapers/everyday/everyday_mountain_camp.jpg',
      byteSize: 256000,
      mascotDomain: 'scout',
      pairedParticlesTheme: SeasonalSplashTheme.everydaySunnyPicnic,
      darkGradient: [
        Color(0xFF0E1D2B),
        Color(0xFF183145),
        Color(0xFF142823),
      ],
      lightGradient: [
        Color(0xFFE0F2FE),
        Color(0xFFECFDF5),
        Color(0xFFFEF3C7),
      ],
      accentColor: Color(0xFF3B82F6),
      secondaryAccentColor: Color(0xFF34D399),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000012',
      slug: 'flock-sky-huddle',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_flock_sky_opt',
      badgeKey: 'splash_pack_flock_sky_badge',
      titleKey: 'splash_pack_flock_sky_title',
      subtitleKey: 'splash_pack_flock_sky_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_flock_huddle_sky.jpg',
      mascotAsset: 'assets/mascots/sprites/roo/welcome.png',
      storagePath: 'wallpapers/everyday/everyday_flock_huddle_sky.jpg',
      byteSize: 237568,
      mascotDomain: 'roo',
      pairedParticlesTheme: SeasonalSplashTheme.everydayTreehouse,
      darkGradient: [
        Color(0xFF102033),
        Color(0xFF1A3452),
        Color(0xFF282022),
      ],
      lightGradient: [
        Color(0xFFE0F2FE),
        Color(0xFFF0F9FF),
        Color(0xFFFFF7ED),
      ],
      accentColor: Color(0xFFE04A3A),
      secondaryAccentColor: Color(0xFF38BDF8),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000013',
      slug: 'roo-morning-wakeup',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_roo_wakeup_opt',
      badgeKey: 'splash_pack_roo_wakeup_badge',
      titleKey: 'splash_pack_roo_wakeup_title',
      subtitleKey: 'splash_pack_roo_wakeup_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_roo_morning_wakeup.jpg',
      mascotAsset: 'assets/mascots/sprites/roo/alarm.png',
      storagePath: 'wallpapers/everyday/everyday_roo_morning_wakeup.jpg',
      byteSize: 251904,
      mascotDomain: 'roo',
      pairedParticlesTheme: SeasonalSplashTheme.everydaySunnyPicnic,
      darkGradient: [
        Color(0xFF241412),
        Color(0xFF3A1E1B),
        Color(0xFF281D16),
      ],
      lightGradient: [
        Color(0xFFFFF1EE),
        Color(0xFFFFEDD5),
        Color(0xFFFEF3C7),
      ],
      accentColor: Color(0xFFE04A3A),
      secondaryAccentColor: Color(0xFFFBBF24),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000014',
      slug: 'scout-departure-brief',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_scout_brief_opt',
      badgeKey: 'splash_pack_scout_brief_badge',
      titleKey: 'splash_pack_scout_brief_title',
      subtitleKey: 'splash_pack_scout_brief_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_scout_departure_brief.jpg',
      mascotAsset: 'assets/mascots/sprites/scout/briefing.png',
      storagePath: 'wallpapers/everyday/everyday_scout_departure_brief.jpg',
      byteSize: 249856,
      mascotDomain: 'scout',
      pairedParticlesTheme: SeasonalSplashTheme.everydayTreehouse,
      darkGradient: [
        Color(0xFF0E1B2A),
        Color(0xFF172C44),
        Color(0xFF1A2636),
      ],
      lightGradient: [
        Color(0xFFEFF6FF),
        Color(0xFFE0F2FE),
        Color(0xFFF0FDF4),
      ],
      accentColor: Color(0xFF3B82F6),
      secondaryAccentColor: Color(0xFF60A5FA),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000015',
      slug: 'seren-calm-circle',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_seren_calm_opt',
      badgeKey: 'splash_pack_seren_calm_badge',
      titleKey: 'splash_pack_seren_calm_title',
      subtitleKey: 'splash_pack_seren_calm_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_seren_calm_circle.jpg',
      mascotAsset: 'assets/mascots/sprites/seren/hello.png',
      storagePath: 'wallpapers/everyday/everyday_seren_calm_circle.jpg',
      byteSize: 245760,
      mascotDomain: 'seren',
      pairedParticlesTheme: SeasonalSplashTheme.everydayStarlight,
      darkGradient: [
        Color(0xFF171328),
        Color(0xFF251E3F),
        Color(0xFF1A1E30),
      ],
      lightGradient: [
        Color(0xFFF5F3FF),
        Color(0xFFEDE9FE),
        Color(0xFFECFDF5),
      ],
      accentColor: Color(0xFF8B5CF6),
      secondaryAccentColor: Color(0xFFC4B5FD),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000016',
      slug: 'pippin-hobby-studio',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_pippin_studio_opt',
      badgeKey: 'splash_pack_pippin_studio_badge',
      titleKey: 'splash_pack_pippin_studio_title',
      subtitleKey: 'splash_pack_pippin_studio_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_pippin_hobby_studio.jpg',
      mascotAsset: 'assets/mascots/sprites/pippin/reading.png',
      storagePath: 'wallpapers/everyday/everyday_pippin_hobby_studio.jpg',
      byteSize: 260096,
      mascotDomain: 'pippin',
      pairedParticlesTheme: SeasonalSplashTheme.everydaySunnyPicnic,
      darkGradient: [
        Color(0xFF0E221A),
        Color(0xFF17362A),
        Color(0xFF212B1E),
      ],
      lightGradient: [
        Color(0xFFECFDF5),
        Color(0xFFD1FAE5),
        Color(0xFFFEF3C7),
      ],
      accentColor: Color(0xFF10B981),
      secondaryAccentColor: Color(0xFF34D399),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000017',
      slug: 'twill-packing-ledger',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_twill_desk_opt',
      badgeKey: 'splash_pack_twill_desk_badge',
      titleKey: 'splash_pack_twill_desk_title',
      subtitleKey: 'splash_pack_twill_desk_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_twill_packing_ledger.jpg',
      mascotAsset: 'assets/mascots/sprites/twill/organized.png',
      storagePath: 'wallpapers/everyday/everyday_twill_packing_ledger.jpg',
      byteSize: 253952,
      mascotDomain: 'twill',
      pairedParticlesTheme: SeasonalSplashTheme.everydayTreehouse,
      darkGradient: [
        Color(0xFF21180E),
        Color(0xFF332615),
        Color(0xFF221E18),
      ],
      lightGradient: [
        Color(0xFFFFFBEB),
        Color(0xFFFEF3C7),
        Color(0xFFFFEDD5),
      ],
      accentColor: Color(0xFFF59E0B),
      secondaryAccentColor: Color(0xFFFCD34D),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000018',
      slug: 'echo-gratitude-jar',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_echo_jar_opt',
      badgeKey: 'splash_pack_echo_jar_badge',
      titleKey: 'splash_pack_echo_jar_title',
      subtitleKey: 'splash_pack_echo_jar_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_echo_gratitude_jar.jpg',
      mascotAsset: 'assets/mascots/sprites/echo/grateful.png',
      storagePath: 'wallpapers/everyday/everyday_echo_gratitude_jar.jpg',
      byteSize: 247808,
      mascotDomain: 'echo',
      pairedParticlesTheme: SeasonalSplashTheme.everydayFireplace,
      darkGradient: [
        Color(0xFF1F160E),
        Color(0xFF312214),
        Color(0xFF1A1B26),
      ],
      lightGradient: [
        Color(0xFFFFF7ED),
        Color(0xFFFEF3C7),
        Color(0xFFF3E8FF),
      ],
      accentColor: Color(0xFFD97706),
      secondaryAccentColor: Color(0xFFFBBF24),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000019',
      slug: 'flock-overhead-circle',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_flock_circle_opt',
      badgeKey: 'splash_pack_flock_circle_badge',
      titleKey: 'splash_pack_flock_circle_title',
      subtitleKey: 'splash_pack_flock_circle_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_flock_overhead_circle.jpg',
      mascotAsset: 'assets/mascots/sprites/pippin/discover.png',
      storagePath: 'wallpapers/everyday/everyday_flock_overhead_circle.jpg',
      byteSize: 243712,
      mascotDomain: 'flock',
      pairedParticlesTheme: SeasonalSplashTheme.everydaySunnyPicnic,
      darkGradient: [
        Color(0xFF11202B),
        Color(0xFF1C3344),
        Color(0xFF192822),
      ],
      lightGradient: [
        Color(0xFFE0F2FE),
        Color(0xFFECFDF5),
        Color(0xFFFEF9C3),
      ],
      accentColor: Color(0xFF38BDF8),
      secondaryAccentColor: Color(0xFF34D399),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000020',
      slug: 'flock-overhead-circle-close',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_flock_circle_close_opt',
      badgeKey: 'splash_pack_flock_circle_close_badge',
      titleKey: 'splash_pack_flock_circle_close_title',
      subtitleKey: 'splash_pack_flock_circle_close_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_flock_overhead_circle_close.jpg',
      mascotAsset: 'assets/mascots/sprites/seren/hello.png',
      storagePath:
          'wallpapers/everyday/everyday_flock_overhead_circle_close.jpg',
      byteSize: 241664,
      mascotDomain: 'flock',
      pairedParticlesTheme: SeasonalSplashTheme.everydaySunnyPicnic,
      darkGradient: [
        Color(0xFF14212E),
        Color(0xFF203549),
        Color(0xFF212A22),
      ],
      lightGradient: [
        Color(0xFFF0F9FF),
        Color(0xFFECFDF5),
        Color(0xFFFFFBEB),
      ],
      accentColor: Color(0xFF649330),
      secondaryAccentColor: Color(0xFF38BDF8),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000021',
      slug: 'flock-side-stack',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_flock_side_stack_opt',
      badgeKey: 'splash_pack_flock_side_stack_badge',
      titleKey: 'splash_pack_flock_side_stack_title',
      subtitleKey: 'splash_pack_flock_side_stack_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_flock_side_stack.jpg',
      mascotAsset: 'assets/mascots/sprites/roo/welcome.png',
      storagePath: 'wallpapers/everyday/everyday_flock_side_stack.jpg',
      byteSize: 239616,
      mascotDomain: 'flock',
      pairedParticlesTheme: SeasonalSplashTheme.everydayTreehouse,
      darkGradient: [
        Color(0xFF1C1822),
        Color(0xFF2A2334),
        Color(0xFF1E2620),
      ],
      lightGradient: [
        Color(0xFFFDF2F8),
        Color(0xFFFEF3C7),
        Color(0xFFECFDF5),
      ],
      accentColor: Color(0xFFF59E0B),
      secondaryAccentColor: Color(0xFF8B5CF6),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000022',
      slug: 'flock-stacked-totem',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_flock_totem_opt',
      badgeKey: 'splash_pack_flock_totem_badge',
      titleKey: 'splash_pack_flock_totem_title',
      subtitleKey: 'splash_pack_flock_totem_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_flock_stacked_totem.jpg',
      mascotAsset: 'assets/mascots/sprites/twill/organized.png',
      storagePath: 'wallpapers/everyday/everyday_flock_stacked_totem.jpg',
      byteSize: 237568,
      mascotDomain: 'flock',
      pairedParticlesTheme: SeasonalSplashTheme.everydayTreehouse,
      darkGradient: [
        Color(0xFF1A1D16),
        Color(0xFF282E22),
        Color(0xFF241E18),
      ],
      lightGradient: [
        Color(0xFFF7FEE7),
        Color(0xFFFEF3C7),
        Color(0xFFE0F2FE),
      ],
      accentColor: Color(0xFF649330),
      secondaryAccentColor: Color(0xFFFBBF24),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000023',
      slug: 'flock-tiered-pyramid',
      category: WallpaperPackCategory.everyday,
      optionLabelKey: 'splash_pack_flock_pyramid_opt',
      badgeKey: 'splash_pack_flock_pyramid_badge',
      titleKey: 'splash_pack_flock_pyramid_title',
      subtitleKey: 'splash_pack_flock_pyramid_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/everyday_flock_tiered_pyramid.jpg',
      mascotAsset: 'assets/mascots/sprites/echo/reflect.png',
      storagePath: 'wallpapers/everyday/everyday_flock_tiered_pyramid.jpg',
      byteSize: 241664,
      mascotDomain: 'flock',
      pairedParticlesTheme: SeasonalSplashTheme.everydaySunnyPicnic,
      darkGradient: [
        Color(0xFF161D28),
        Color(0xFF222E40),
        Color(0xFF241D1A),
      ],
      lightGradient: [
        Color(0xFFEEF2FF),
        Color(0xFFFFF7ED),
        Color(0xFFECFDF5),
      ],
      accentColor: Color(0xFFE04A3A),
      secondaryAccentColor: Color(0xFF10B981),
    ),
    // -------------------------------------------------------------------------
    // Safe-Zone Daily Affirmation Lock-Screen Wallpaper Packs (Top 70% Calm Sky)
    // -------------------------------------------------------------------------
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000024',
      slug: 'lockscreen-roo-golden-dawn',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_roo_dawn_opt',
      badgeKey: 'splash_pack_ls_roo_dawn_badge',
      titleKey: 'splash_pack_ls_roo_dawn_title',
      subtitleKey: 'splash_pack_ls_roo_dawn_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_roo_golden_dawn.jpg',
      mascotAsset: 'assets/mascots/sprites/roo/greet.png',
      storagePath: 'wallpapers/everyday/lockscreen_roo_golden_dawn.jpg',
      byteSize: 229376,
      mascotDomain: 'roo',
      pairedParticlesTheme: SeasonalSplashTheme.everydaySunnyPicnic,
      darkGradient: [
        Color(0xFF23293A),
        Color(0xFF5C434E),
        Color(0xFF2F3A28),
      ],
      lightGradient: [
        Color(0xFFFDF2EE),
        Color(0xFFFCE4D6),
        Color(0xFFECF4E8),
      ],
      accentColor: Color(0xFFC96A5B),
      secondaryAccentColor: Color(0xFFFBBF24),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000025',
      slug: 'lockscreen-seren-lavender-lake',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_seren_lake_opt',
      badgeKey: 'splash_pack_ls_seren_lake_badge',
      titleKey: 'splash_pack_ls_seren_lake_title',
      subtitleKey: 'splash_pack_ls_seren_lake_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_seren_lavender_lake.jpg',
      mascotAsset: 'assets/mascots/sprites/seren/activity.png',
      storagePath: 'wallpapers/everyday/lockscreen_seren_lavender_lake.jpg',
      byteSize: 225280,
      mascotDomain: 'seren',
      pairedParticlesTheme: SeasonalSplashTheme.everydayFireplace,
      darkGradient: [
        Color(0xFF2A2433),
        Color(0xFF3E354B),
        Color(0xFF28313D),
      ],
      lightGradient: [
        Color(0xFFF3EFFA),
        Color(0xFFEAE4F5),
        Color(0xFFE6EEF4),
      ],
      accentColor: Color(0xFF8276B5),
      secondaryAccentColor: Color(0xFFC4B5FD),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000026',
      slug: 'lockscreen-echo-starlight-roof',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_echo_roof_opt',
      badgeKey: 'splash_pack_ls_echo_roof_badge',
      titleKey: 'splash_pack_ls_echo_roof_title',
      subtitleKey: 'splash_pack_ls_echo_roof_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_echo_starlight_roof.jpg',
      mascotAsset: 'assets/mascots/sprites/echo/stargazing.png',
      storagePath: 'wallpapers/everyday/lockscreen_echo_starlight_roof.jpg',
      byteSize: 233472,
      mascotDomain: 'echo',
      pairedParticlesTheme: SeasonalSplashTheme.everydayStarlight,
      darkGradient: [
        Color(0xFF101829),
        Color(0xFF1B273D),
        Color(0xFF241B15),
      ],
      lightGradient: [
        Color(0xFFEBF0F8),
        Color(0xFFE2E8F2),
        Color(0xFFF6EFE6),
      ],
      accentColor: Color(0xFFB37A4C),
      secondaryAccentColor: Color(0xFFFDE68A),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000027',
      slug: 'lockscreen-scout-coastal-dusk',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_scout_cliff_opt',
      badgeKey: 'splash_pack_ls_scout_cliff_badge',
      titleKey: 'splash_pack_ls_scout_cliff_title',
      subtitleKey: 'splash_pack_ls_scout_cliff_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_scout_coastal_dusk.jpg',
      mascotAsset: 'assets/mascots/sprites/scout/ready.png',
      storagePath: 'wallpapers/everyday/lockscreen_scout_coastal_dusk.jpg',
      byteSize: 227328,
      mascotDomain: 'scout',
      pairedParticlesTheme: SeasonalSplashTheme.summerSun,
      darkGradient: [
        Color(0xFF1C2D3D),
        Color(0xFF2D4659),
        Color(0xFF273428),
      ],
      lightGradient: [
        Color(0xFFE8F1F7),
        Color(0xFFFEF0DF),
        Color(0xFFEBF3EA),
      ],
      accentColor: Color(0xFF5B82A8),
      secondaryAccentColor: Color(0xFFFDBA74),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000028',
      slug: 'lockscreen-pippin-misty-trail',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_pippin_trail_opt',
      badgeKey: 'splash_pack_ls_pippin_trail_badge',
      titleKey: 'splash_pack_ls_pippin_trail_title',
      subtitleKey: 'splash_pack_ls_pippin_trail_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_pippin_misty_trail.jpg',
      mascotAsset: 'assets/mascots/sprites/pippin/curious.png',
      storagePath: 'wallpapers/everyday/lockscreen_pippin_misty_trail.jpg',
      byteSize: 231424,
      mascotDomain: 'pippin',
      pairedParticlesTheme: SeasonalSplashTheme.everydayTreehouse,
      darkGradient: [
        Color(0xFF1E302E),
        Color(0xFF34493F),
        Color(0xFF283020),
      ],
      lightGradient: [
        Color(0xFFE9F2EE),
        Color(0xFFFAF1DF),
        Color(0xFFE8F0E6),
      ],
      accentColor: Color(0xFF558E72),
      secondaryAccentColor: Color(0xFFFCD34D),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000029',
      slug: 'lockscreen-twill-rainy-window',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_twill_window_opt',
      badgeKey: 'splash_pack_ls_twill_window_badge',
      titleKey: 'splash_pack_ls_twill_window_title',
      subtitleKey: 'splash_pack_ls_twill_window_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_twill_rainy_window.jpg',
      mascotAsset: 'assets/mascots/sprites/twill/organized.png',
      storagePath: 'wallpapers/everyday/lockscreen_twill_rainy_window.jpg',
      byteSize: 235520,
      mascotDomain: 'twill',
      pairedParticlesTheme: SeasonalSplashTheme.earthDay,
      darkGradient: [
        Color(0xFF1B2432),
        Color(0xFF293648),
        Color(0xFF2E2218),
      ],
      lightGradient: [
        Color(0xFFEDF1F7),
        Color(0xFFF8F0E3),
        Color(0xFFF5E9D6),
      ],
      accentColor: Color(0xFFC99546),
      secondaryAccentColor: Color(0xFF93C5FD),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000030',
      slug: 'lockscreen-aurora-overlook',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_aurora_overlook_opt',
      badgeKey: 'splash_pack_ls_aurora_overlook_badge',
      titleKey: 'splash_pack_ls_aurora_overlook_title',
      subtitleKey: 'splash_pack_ls_aurora_overlook_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_aurora_overlook.jpg',
      mascotAsset: 'assets/mascots/sprites/echo/stargazing.png',
      storagePath: 'wallpapers/everyday/lockscreen_aurora_overlook.jpg',
      byteSize: 239616,
      mascotDomain: 'echo',
      pairedParticlesTheme: SeasonalSplashTheme.everydayStarlight,
      darkGradient: [
        Color(0xFF0E2229),
        Color(0xFF16323B),
        Color(0xFF1F1C18),
      ],
      lightGradient: [
        Color(0xFFE6F4F1),
        Color(0xFFEDE9F6),
        Color(0xFFF4EDE4),
      ],
      accentColor: Color(0xFF558E72),
      secondaryAccentColor: Color(0xFFA398D1),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000031',
      slug: 'lockscreen-seren-sakura-stream',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_sakura_stream_opt',
      badgeKey: 'splash_pack_ls_sakura_stream_badge',
      titleKey: 'splash_pack_ls_sakura_stream_title',
      subtitleKey: 'splash_pack_ls_sakura_stream_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_seren_sakura_stream.jpg',
      mascotAsset: 'assets/mascots/sprites/seren/activity.png',
      storagePath: 'wallpapers/everyday/lockscreen_seren_sakura_stream.jpg',
      byteSize: 237568,
      mascotDomain: 'seren',
      pairedParticlesTheme: SeasonalSplashTheme.springBloom,
      darkGradient: [
        Color(0xFF282032),
        Color(0xFF473344),
        Color(0xFF282D26),
      ],
      lightGradient: [
        Color(0xFFFAF0F5),
        Color(0xFFF5E6EE),
        Color(0xFFEDF2EA),
      ],
      accentColor: Color(0xFF8276B5),
      secondaryAccentColor: Color(0xFFF9A8D4),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000032',
      slug: 'lockscreen-treehouse-canopy-dusk',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_canopy_dusk_opt',
      badgeKey: 'splash_pack_ls_canopy_dusk_badge',
      titleKey: 'splash_pack_ls_canopy_dusk_title',
      subtitleKey: 'splash_pack_ls_canopy_dusk_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_treehouse_canopy_dusk.jpg',
      mascotAsset: 'assets/mascots/sprites/roo/greet.png',
      storagePath: 'wallpapers/everyday/lockscreen_treehouse_canopy_dusk.jpg',
      byteSize: 231424,
      mascotDomain: 'flock',
      pairedParticlesTheme: SeasonalSplashTheme.everydayTreehouse,
      darkGradient: [
        Color(0xFF1A1930),
        Color(0xFF433245),
        Color(0xFF1D2E28),
      ],
      lightGradient: [
        Color(0xFFF2EEF8),
        Color(0xFFFCEBD9),
        Color(0xFFE7F0EC),
      ],
      accentColor: Color(0xFF5F873E),
      secondaryAccentColor: Color(0xFFFBBF24),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000033',
      slug: 'lockscreen-cloud-sea-summit',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_cloud_summit_opt',
      badgeKey: 'splash_pack_ls_cloud_summit_badge',
      titleKey: 'splash_pack_ls_cloud_summit_title',
      subtitleKey: 'splash_pack_ls_cloud_summit_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_cloud_sea_summit.jpg',
      mascotAsset: 'assets/mascots/sprites/scout/ready.png',
      storagePath: 'wallpapers/everyday/lockscreen_cloud_sea_summit.jpg',
      byteSize: 229376,
      mascotDomain: 'scout',
      pairedParticlesTheme: SeasonalSplashTheme.everydayStarlight,
      darkGradient: [
        Color(0xFF10203B),
        Color(0xFF233B60),
        Color(0xFF2B2219),
      ],
      lightGradient: [
        Color(0xFFE8F0FA),
        Color(0xFFDCE8F7),
        Color(0xFFF7EFE4),
      ],
      accentColor: Color(0xFF5B82A8),
      secondaryAccentColor: Color(0xFFC96A5B),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000034',
      slug: 'lockscreen-bamboo-tea-veranda',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_bamboo_veranda_opt',
      badgeKey: 'splash_pack_ls_bamboo_veranda_badge',
      titleKey: 'splash_pack_ls_bamboo_veranda_title',
      subtitleKey: 'splash_pack_ls_bamboo_veranda_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_bamboo_tea_veranda.jpg',
      mascotAsset: 'assets/mascots/sprites/seren/bamboo_rain_lantern.png',
      storagePath: 'wallpapers/everyday/lockscreen_bamboo_tea_veranda.jpg',
      byteSize: 233472,
      mascotDomain: 'seren',
      pairedParticlesTheme: SeasonalSplashTheme.earthDay,
      darkGradient: [
        Color(0xFF1A2D2E),
        Color(0xFF253D3E),
        Color(0xFF2B2117),
      ],
      lightGradient: [
        Color(0xFFE8F1F0),
        Color(0xFFDFECEB),
        Color(0xFFF6EDE2),
      ],
      accentColor: Color(0xFF558E72),
      secondaryAccentColor: Color(0xFFB37A4C),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000035',
      slug: 'lockscreen-autumn-pier-lake',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_autumn_pier_opt',
      badgeKey: 'splash_pack_ls_autumn_pier_badge',
      titleKey: 'splash_pack_ls_autumn_pier_title',
      subtitleKey: 'splash_pack_ls_autumn_pier_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_autumn_pier_lake.jpg',
      mascotAsset: 'assets/mascots/sprites/duos/duo_pippin_twill_travel_map.png',
      storagePath: 'wallpapers/everyday/lockscreen_autumn_pier_lake.jpg',
      byteSize: 229376,
      mascotDomain: 'twill',
      pairedParticlesTheme: SeasonalSplashTheme.autumnHarvest,
      darkGradient: [
        Color(0xFF2B2230),
        Color(0xFF593D3B),
        Color(0xFF2E241E),
      ],
      lightGradient: [
        Color(0xFFF6EEF2),
        Color(0xFFF8E6DA),
        Color(0xFFF2ECE6),
      ],
      accentColor: Color(0xFFC99546),
      secondaryAccentColor: Color(0xFF558E72),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000036',
      slug: 'lockscreen-winter-hearth-window',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_winter_hearth_opt',
      badgeKey: 'splash_pack_ls_winter_hearth_badge',
      titleKey: 'splash_pack_ls_winter_hearth_title',
      subtitleKey: 'splash_pack_ls_winter_hearth_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_winter_hearth_window.jpg',
      mascotAsset: 'assets/mascots/sprites/duos/duo_roo_seren_morning_peace.png',
      storagePath: 'wallpapers/everyday/lockscreen_winter_hearth_window.jpg',
      byteSize: 231424,
      mascotDomain: 'roo',
      pairedParticlesTheme: SeasonalSplashTheme.christmas,
      darkGradient: [
        Color(0xFF131B2E),
        Color(0xFF242B3E),
        Color(0xFF332118),
      ],
      lightGradient: [
        Color(0xFFEAF0F9),
        Color(0xFFEFEFF7),
        Color(0xFFF9ECE2),
      ],
      accentColor: Color(0xFFC96A5B),
      secondaryAccentColor: Color(0xFF8276B5),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000037',
      slug: 'lockscreen-morning-meadow-dew',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_morning_meadow_opt',
      badgeKey: 'splash_pack_ls_morning_meadow_badge',
      titleKey: 'splash_pack_ls_morning_meadow_title',
      subtitleKey: 'splash_pack_ls_morning_meadow_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_morning_meadow_dew.jpg',
      mascotAsset: 'assets/mascots/sprites/duos/duo_pippin_seren_book_tea.png',
      storagePath: 'wallpapers/everyday/lockscreen_morning_meadow_dew.jpg',
      byteSize: 225280,
      mascotDomain: 'pippin',
      pairedParticlesTheme: SeasonalSplashTheme.everydaySunnyPicnic,
      darkGradient: [
        Color(0xFF253237),
        Color(0xFF3B4741),
        Color(0xFF2A3625),
      ],
      lightGradient: [
        Color(0xFFEBF2F4),
        Color(0xFFF7F2DF),
        Color(0xFFE9F2E6),
      ],
      accentColor: Color(0xFF558E72),
      secondaryAccentColor: Color(0xFF8276B5),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000038',
      slug: 'lockscreen-rainy-library-echo',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_rainy_library_opt',
      badgeKey: 'splash_pack_ls_rainy_library_badge',
      titleKey: 'splash_pack_ls_rainy_library_title',
      subtitleKey: 'splash_pack_ls_rainy_library_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_rainy_library_echo.jpg',
      mascotAsset: 'assets/mascots/sprites/echo/reflect.png',
      storagePath: 'wallpapers/everyday/lockscreen_rainy_library_echo.jpg',
      byteSize: 227328,
      mascotDomain: 'echo',
      pairedParticlesTheme: SeasonalSplashTheme.everydayFireplace,
      darkGradient: [
        Color(0xFF1B2738),
        Color(0xFF2A3A4E),
        Color(0xFF2B2017),
      ],
      lightGradient: [
        Color(0xFFECEFF6),
        Color(0xFFE5EAF2),
        Color(0xFFF6EDE2),
      ],
      accentColor: Color(0xFFB37A4C),
      secondaryAccentColor: Color(0xFF5B82A8),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000039',
      slug: 'lockscreen-desert-star-camp',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_desert_camp_opt',
      badgeKey: 'splash_pack_ls_desert_camp_badge',
      titleKey: 'splash_pack_ls_desert_camp_title',
      subtitleKey: 'splash_pack_ls_desert_camp_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_desert_star_camp.jpg',
      mascotAsset: 'assets/mascots/sprites/duos/duo_scout_twill_compass_crate.png',
      storagePath: 'wallpapers/everyday/lockscreen_desert_star_camp.jpg',
      byteSize: 233472,
      mascotDomain: 'scout',
      pairedParticlesTheme: SeasonalSplashTheme.everydayStarlight,
      darkGradient: [
        Color(0xFF0E1730),
        Color(0xFF19274C),
        Color(0xFF3A241B),
      ],
      lightGradient: [
        Color(0xFFE9EEF8),
        Color(0xFFE1E8F5),
        Color(0xFFF7E9DF),
      ],
      accentColor: Color(0xFF5B82A8),
      secondaryAccentColor: Color(0xFFC99546),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000040',
      slug: 'lockscreen-garden-bench-twilight',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_garden_bench_opt',
      badgeKey: 'splash_pack_ls_garden_bench_badge',
      titleKey: 'splash_pack_ls_garden_bench_title',
      subtitleKey: 'splash_pack_ls_garden_bench_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_garden_bench_twilight.jpg',
      mascotAsset: 'assets/mascots/sprites/duos/duo_seren_twill_evening_plan.png',
      storagePath: 'wallpapers/everyday/lockscreen_garden_bench_twilight.jpg',
      byteSize: 229376,
      mascotDomain: 'seren',
      pairedParticlesTheme: SeasonalSplashTheme.springBloom,
      darkGradient: [
        Color(0xFF282D47),
        Color(0xFF4C3948),
        Color(0xFF263026),
      ],
      lightGradient: [
        Color(0xFFEDF0FA),
        Color(0xFFF9EBF0),
        Color(0xFFECF3EB),
      ],
      accentColor: Color(0xFF8276B5),
      secondaryAccentColor: Color(0xFFC99546),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000041',
      slug: 'lockscreen-moonlit-harbor-dock',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_harbor_dock_opt',
      badgeKey: 'splash_pack_ls_harbor_dock_badge',
      titleKey: 'splash_pack_ls_harbor_dock_title',
      subtitleKey: 'splash_pack_ls_harbor_dock_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_moonlit_harbor_dock.jpg',
      mascotAsset: 'assets/mascots/sprites/duos/duo_scout_echo_night_patrol.png',
      storagePath: 'wallpapers/everyday/lockscreen_moonlit_harbor_dock.jpg',
      byteSize: 229376,
      mascotDomain: 'echo',
      pairedParticlesTheme: SeasonalSplashTheme.everydayStarlight,
      darkGradient: [
        Color(0xFF0E182B),
        Color(0xFF192B47),
        Color(0xFF282018),
      ],
      lightGradient: [
        Color(0xFFE9EFF8),
        Color(0xFFE0E8F4),
        Color(0xFFF6EFE6),
      ],
      accentColor: Color(0xFF5B82A8),
      secondaryAccentColor: Color(0xFFB37A4C),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000042',
      slug: 'lockscreen-sunset-meadow-fence',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_meadow_fence_opt',
      badgeKey: 'splash_pack_ls_meadow_fence_badge',
      titleKey: 'splash_pack_ls_meadow_fence_title',
      subtitleKey: 'splash_pack_ls_meadow_fence_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_sunset_meadow_fence.jpg',
      mascotAsset: 'assets/mascots/sprites/duos/duo_roo_twill_habit_ledger.png',
      storagePath: 'wallpapers/everyday/lockscreen_sunset_meadow_fence.jpg',
      byteSize: 225280,
      mascotDomain: 'twill',
      pairedParticlesTheme: SeasonalSplashTheme.autumnHarvest,
      darkGradient: [
        Color(0xFF2A2232),
        Color(0xFF4D3B39),
        Color(0xFF332A1C),
      ],
      lightGradient: [
        Color(0xFFF5EEF4),
        Color(0xFFFAEBD8),
        Color(0xFFF7F0DC),
      ],
      accentColor: Color(0xFFC99546),
      secondaryAccentColor: Color(0xFFC96A5B),
    ),
    RemoteHolidayWallpaperPack(
      id: '30000000-0000-0000-0000-000000000043',
      slug: 'lockscreen-starry-conservatory',
      category: WallpaperPackCategory.lockScreen,
      optionLabelKey: 'splash_pack_ls_starry_conservatory_opt',
      badgeKey: 'splash_pack_ls_starry_conservatory_badge',
      titleKey: 'splash_pack_ls_starry_conservatory_title',
      subtitleKey: 'splash_pack_ls_starry_conservatory_subtitle',
      bundledPreviewAsset:
          'assets/mascots/wallpapers/everyday/lockscreen_starry_conservatory.jpg',
      mascotAsset: 'assets/mascots/sprites/duos/duo_pippin_seren_book_tea.png',
      storagePath: 'wallpapers/everyday/lockscreen_starry_conservatory.jpg',
      byteSize: 233472,
      mascotDomain: 'pippin',
      pairedParticlesTheme: SeasonalSplashTheme.everydayStarlight,
      darkGradient: [
        Color(0xFF0E1D36),
        Color(0xFF193052),
        Color(0xFF202A22),
      ],
      lightGradient: [
        Color(0xFFE9F0FA),
        Color(0xFFE1EAF6),
        Color(0xFFEAF2EA),
      ],
      accentColor: Color(0xFF558E72),
      secondaryAccentColor: Color(0xFF8276B5),
    ),
  ];

  static List<RemoteHolidayWallpaperPack> get lockScreenPacks => packs
      .where((p) => p.category == WallpaperPackCategory.lockScreen)
      .toList(growable: false);

  static List<RemoteHolidayWallpaperPack> get everydayPacks => packs
      .where((p) => p.category == WallpaperPackCategory.everyday)
      .toList(growable: false);

  static List<RemoteHolidayWallpaperPack> get seasonalPacks => packs
      .where((p) => p.category == WallpaperPackCategory.seasonal)
      .toList(growable: false);

  static RemoteHolidayWallpaperPack? bySlug(String? slug) {
    if (slug == null || slug.trim().isEmpty) return null;
    for (final pack in packs) {
      if (pack.slug == slug) return pack;
    }
    return null;
  }
}

/// Resolves the active seasonal loading wallpaper from the current date or an
/// optional user override.
class SeasonalSplashResolver {
  const SeasonalSplashResolver._();

  static SeasonalSplashTheme resolveTheme({
    DateTime? now,
    SeasonalSplashTheme? override,
  }) {
    if (override != null) return override;
    final date = now ?? DateTime.now();
    final month = date.month;
    final day = date.day;

    // Smart Hybrid schedule: dedicated seasonal & holiday date windows first,
    // then time-of-day Everyday (non-seasonal) portraits on regular days.
    if (_isEidWindow(date)) {
      return SeasonalSplashTheme.eidLantern;
    }
    if (month == 12) {
      return SeasonalSplashTheme.christmas;
    }
    if (month == 1 && day <= 10) {
      return SeasonalSplashTheme.newYear;
    }
    if (month == 2 && day <= 11) {
      return SeasonalSplashTheme.lunarLantern;
    }
    if (month == 2 && day >= 12 && day <= 16) {
      return SeasonalSplashTheme.friendshipLetters;
    }
    if ((month == 3 && day >= 20) || (month == 4 && day <= 10)) {
      return SeasonalSplashTheme.springBloom;
    }
    if (month == 4 && day >= 20 && day <= 24) {
      return SeasonalSplashTheme.earthDay;
    }
    if (month == 6 && day >= 15) {
      return SeasonalSplashTheme.summerSun;
    }
    if ((month == 7 && day >= 15) || (month == 8 && day <= 18)) {
      return SeasonalSplashTheme.midsummerKite;
    }
    if (month == 9 && day >= 15 && day <= 28) {
      return SeasonalSplashTheme.midAutumn;
    }
    if (month == 10 && day <= 14) {
      return SeasonalSplashTheme.autumnHarvest;
    }
    if (month == 10 && day >= 24) {
      return SeasonalSplashTheme.halloween;
    }
    if (month == 11 && day <= 10) {
      return SeasonalSplashTheme.cozyLantern;
    }
    if (month == 11 && day >= 22 && day <= 28) {
      return SeasonalSplashTheme.gratitudeHarvest;
    }

    return resolveEverydayThemeForHour(date.hour);
  }

  static SeasonalSplashTheme resolveEverydayThemeForHour(int hour) {
    if (hour >= 5 && hour < 12) {
      return SeasonalSplashTheme.everydaySunnyPicnic;
    }
    if (hour >= 12 && hour < 17) {
      return SeasonalSplashTheme.everydayTreehouse;
    }
    if (hour >= 17 && hour < 21) {
      return SeasonalSplashTheme.everydayFireplace;
    }
    return SeasonalSplashTheme.everydayStarlight;
  }

  static bool _isEidWindow(DateTime date) {
    final m = date.month;
    final d = date.day;
    return switch (date.year) {
      2025 => (m == 3 && d >= 30) || (m == 4 && d <= 2),
      2026 => m == 3 && d >= 19 && d <= 22,
      2027 => m == 3 && d >= 9 && d <= 12,
      2028 => m == 2 && d >= 26 && d <= 29,
      2029 => m == 2 && d >= 14 && d <= 17,
      2030 => m == 2 && d >= 4 && d <= 7,
      _ => false,
    };
  }

  static SeasonalLoadingSpec resolve({
    DateTime? now,
    SeasonalSplashTheme? override,
    String? customPhotoPath,
    String? remotePackSlug,
    Map<String, String>? installedRemotePackPaths,
  }) {
    final trimmedPhoto = customPhotoPath?.trim();
    if (trimmedPhoto != null && trimmedPhoto.isNotEmpty) {
      final baseTheme = resolveTheme(now: now, override: override);
      final baseSpec = specFor(baseTheme);
      return baseSpec.copyWith(
        badgeKey: 'splash_custom_photo_badge',
        titleKey: 'splash_custom_photo_title',
        subtitleKey: 'splash_custom_photo_subtitle',
        customWallpaperFilePath: trimmedPhoto,
      );
    }

    final pack = RemoteHolidayWallpaperCatalog.bySlug(remotePackSlug);
    if (pack != null) {
      final cachedPath = installedRemotePackPaths?[pack.slug];
      return pack.toLoadingSpec(localCachedFilePath: cachedPath);
    }

    final theme = resolveTheme(now: now, override: override);
    return specFor(theme);
  }

  static SeasonalLoadingSpec specFor(SeasonalSplashTheme theme) {
    return switch (theme) {
      SeasonalSplashTheme.christmas => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.christmas,
          badgeKey: 'splash_season_christmas_badge',
          titleKey: 'splash_season_christmas_title',
          subtitleKey: 'splash_season_christmas_subtitle',
          mascotAsset:
              'assets/mascots/sprites/ensembles/trio_wishlist_occasion_planners.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/seasonal/christmas_wallpaper.jpg',
          darkGradient: [
            Color(0xFF0C1B1E),
            Color(0xFF142F2B),
            Color(0xFF24161A),
          ],
          lightGradient: [
            Color(0xFFEAF5F1),
            Color(0xFFF6EFE8),
            Color(0xFFFCEAE8),
          ],
          accentColor: Color(0xFFD94B43),
          secondaryAccentColor: Color(0xFFF3B749),
        ),
      SeasonalSplashTheme.newYear => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.newYear,
          badgeKey: 'splash_season_new_year_badge',
          titleKey: 'splash_season_new_year_title',
          subtitleKey: 'splash_season_new_year_subtitle',
          mascotAsset:
              'assets/mascots/sprites/ensembles/trio_morning_awakening_squad.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/seasonal/happy_new_year.jpg',
          darkGradient: [
            Color(0xFF0E1328),
            Color(0xFF1B2347),
            Color(0xFF2A1D3D),
          ],
          lightGradient: [
            Color(0xFFEEF2FF),
            Color(0xFFFDF5E6),
            Color(0xFFF6EEFA),
          ],
          accentColor: Color(0xFFF59E0B),
          secondaryAccentColor: Color(0xFF60A5FA),
        ),
      SeasonalSplashTheme.lunarLantern => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.lunarLantern,
          badgeKey: 'splash_season_lunar_badge',
          titleKey: 'splash_season_lunar_title',
          subtitleKey: 'splash_season_lunar_subtitle',
          mascotAsset: 'assets/mascots/sprites/echo/candlelight.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/seasonal/lunar_new_year_potrait.jpg',
          darkGradient: [
            Color(0xFF230E14),
            Color(0xFF3A151D),
            Color(0xFF1E1418),
          ],
          lightGradient: [
            Color(0xFFFFF1EE),
            Color(0xFFFFF6E5),
            Color(0xFFFBE9E7),
          ],
          accentColor: Color(0xFFE04A3A),
          secondaryAccentColor: Color(0xFFFFB74D),
        ),
      SeasonalSplashTheme.friendshipLetters => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.friendshipLetters,
          badgeKey: 'splash_season_friendship_badge',
          titleKey: 'splash_season_friendship_title',
          subtitleKey: 'splash_season_friendship_subtitle',
          mascotAsset:
              'assets/mascots/sprites/ensembles/trio_inspiration_quote_atelier.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/seasonal/friendship_cozy_letters.jpg',
          darkGradient: [
            Color(0xFF2B141C),
            Color(0xFF3D1C28),
            Color(0xFF24161A),
          ],
          lightGradient: [
            Color(0xFFFFF1F2),
            Color(0xFFFFE4E6),
            Color(0xFFFEF3C7),
          ],
          accentColor: Color(0xFFF43F5E),
          secondaryAccentColor: Color(0xFFFBBF24),
        ),
      SeasonalSplashTheme.eidLantern => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.eidLantern,
          badgeKey: 'splash_season_eid_badge',
          titleKey: 'splash_season_eid_title',
          subtitleKey: 'splash_season_eid_subtitle',
          mascotAsset: 'assets/mascots/sprites/echo/candlelight.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/seasonal/eid_lantern_courtyard.jpg',
          darkGradient: [
            Color(0xFF0A2220),
            Color(0xFF133631),
            Color(0xFF1F2418),
          ],
          lightGradient: [
            Color(0xFFECFDF5),
            Color(0xFFFEF3C7),
            Color(0xFFE6F4F1),
          ],
          accentColor: Color(0xFF10B981),
          secondaryAccentColor: Color(0xFFFBBF24),
        ),
      SeasonalSplashTheme.springBloom => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.springBloom,
          badgeKey: 'splash_season_spring_badge',
          titleKey: 'splash_season_spring_title',
          subtitleKey: 'splash_season_spring_subtitle',
          mascotAsset:
              'assets/mascots/sprites/ensembles/trio_inspiration_quote_atelier.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/seasonal/spring_gardening_festival.jpg',
          darkGradient: [
            Color(0xFF14211D),
            Color(0xFF1D2E28),
            Color(0xFF2B1E28),
          ],
          lightGradient: [
            Color(0xFFECFDF5),
            Color(0xFFFDF2F8),
            Color(0xFFF0FDF4),
          ],
          accentColor: Color(0xFF10B981),
          secondaryAccentColor: Color(0xFFF472B6),
        ),
      SeasonalSplashTheme.earthDay => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.earthDay,
          badgeKey: 'splash_season_earth_day_badge',
          titleKey: 'splash_season_earth_day_title',
          subtitleKey: 'splash_season_earth_day_subtitle',
          mascotAsset:
              'assets/mascots/sprites/ensembles/trio_inspiration_quote_atelier.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/seasonal/earth_day_rainy_planting.jpg',
          darkGradient: [
            Color(0xFF0E241E),
            Color(0xFF18382F),
            Color(0xFF1B2430),
          ],
          lightGradient: [
            Color(0xFFECFDF5),
            Color(0xFFE0F2FE),
            Color(0xFFF0FDF4),
          ],
          accentColor: Color(0xFF22C55E),
          secondaryAccentColor: Color(0xFF38BDF8),
        ),
      SeasonalSplashTheme.summerSun => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.summerSun,
          badgeKey: 'splash_season_summer_badge',
          titleKey: 'splash_season_summer_title',
          subtitleKey: 'splash_season_summer_subtitle',
          mascotAsset:
              'assets/mascots/sprites/ensembles/trio_travel_adventure_packers.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/seasonal/summer_splash_river.jpg',
          darkGradient: [
            Color(0xFF0D1E2E),
            Color(0xFF15324A),
            Color(0xFF2B2418),
          ],
          lightGradient: [
            Color(0xFFE0F2FE),
            Color(0xFFFEF9C3),
            Color(0xFFFFEDD5),
          ],
          accentColor: Color(0xFF3B82F6),
          secondaryAccentColor: Color(0xFFF59E0B),
        ),
      SeasonalSplashTheme.midsummerKite => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.midsummerKite,
          badgeKey: 'splash_season_midsummer_badge',
          titleKey: 'splash_season_midsummer_title',
          subtitleKey: 'splash_season_midsummer_subtitle',
          mascotAsset:
              'assets/mascots/sprites/ensembles/trio_travel_adventure_packers.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/seasonal/midsummer_kite_camp.jpg',
          darkGradient: [
            Color(0xFF102424),
            Color(0xFF1C3830),
            Color(0xFF2F2816),
          ],
          lightGradient: [
            Color(0xFFECFCCB),
            Color(0xFFFEF3C7),
            Color(0xFFE0F2FE),
          ],
          accentColor: Color(0xFF10B981),
          secondaryAccentColor: Color(0xFFFBBF24),
        ),
      SeasonalSplashTheme.midAutumn => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.midAutumn,
          badgeKey: 'splash_season_mid_autumn_badge',
          titleKey: 'splash_season_mid_autumn_title',
          subtitleKey: 'splash_season_mid_autumn_subtitle',
          mascotAsset: 'assets/mascots/sprites/echo/candlelight.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/seasonal/mid_autumn_moon_festival.jpg',
          darkGradient: [
            Color(0xFF0E162B),
            Color(0xFF1A2847),
            Color(0xFF2A2018),
          ],
          lightGradient: [
            Color(0xFFEEF2FF),
            Color(0xFFFEF3C7),
            Color(0xFFFFEDD5),
          ],
          accentColor: Color(0xFFF59E0B),
          secondaryAccentColor: Color(0xFFFDE68A),
        ),
      SeasonalSplashTheme.autumnHarvest => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.autumnHarvest,
          badgeKey: 'splash_season_autumn_badge',
          titleKey: 'splash_season_autumn_title',
          subtitleKey: 'splash_season_autumn_subtitle',
          mascotAsset: 'assets/mascots/sprites/seren/tea_time.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/seasonal/autumn_harvest_festival.jpg',
          darkGradient: [
            Color(0xFF241410),
            Color(0xFF382016),
            Color(0xFF1C181B),
          ],
          lightGradient: [
            Color(0xFFFFF7ED),
            Color(0xFFFEF3C7),
            Color(0xFFFCE7D6),
          ],
          accentColor: Color(0xFFD97706),
          secondaryAccentColor: Color(0xFFE04A3A),
        ),
      SeasonalSplashTheme.halloween => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.halloween,
          badgeKey: 'splash_season_halloween_badge',
          titleKey: 'splash_season_halloween_title',
          subtitleKey: 'splash_season_halloween_subtitle',
          mascotAsset: 'assets/mascots/sprites/echo/candlelight.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/seasonal/halloween_pumpkin_night.jpg',
          darkGradient: [
            Color(0xFF1C102B),
            Color(0xFF2E1B42),
            Color(0xFF2A1812),
          ],
          lightGradient: [
            Color(0xFFF3E8FF),
            Color(0xFFFFEDD5),
            Color(0xFFFEF3C7),
          ],
          accentColor: Color(0xFFF97316),
          secondaryAccentColor: Color(0xFFFACC15),
        ),
      SeasonalSplashTheme.cozyLantern => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.cozyLantern,
          badgeKey: 'splash_season_cozy_badge',
          titleKey: 'splash_season_cozy_title',
          subtitleKey: 'splash_season_cozy_subtitle',
          mascotAsset:
              'assets/mascots/sprites/ensembles/trio_evening_wind_down_crew.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/seasonal/november_cozy_hearth.jpg',
          darkGradient: [
            Color(0xFF121524),
            Color(0xFF1E2236),
            Color(0xFF261E24),
          ],
          lightGradient: [
            Color(0xFFF1F5F9),
            Color(0xFFEDE9FE),
            Color(0xFFFEF3C7),
          ],
          accentColor: Color(0xFF8B5CF6),
          secondaryAccentColor: Color(0xFFFF9E1B),
        ),
      SeasonalSplashTheme.gratitudeHarvest => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.gratitudeHarvest,
          badgeKey: 'splash_season_gratitude_badge',
          titleKey: 'splash_season_gratitude_title',
          subtitleKey: 'splash_season_gratitude_subtitle',
          mascotAsset:
              'assets/mascots/sprites/ensembles/trio_evening_wind_down_crew.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/seasonal/gratitude_harvest_table.jpg',
          darkGradient: [
            Color(0xFF231510),
            Color(0xFF3A2116),
            Color(0xFF1D1719),
          ],
          lightGradient: [
            Color(0xFFFFF7ED),
            Color(0xFFFEF3C7),
            Color(0xFFFCE7D6),
          ],
          accentColor: Color(0xFFD97706),
          secondaryAccentColor: Color(0xFFFBBF24),
        ),
      SeasonalSplashTheme.everydaySunnyPicnic => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.everydaySunnyPicnic,
          badgeKey: 'splash_season_everyday_picnic_badge',
          titleKey: 'splash_season_everyday_picnic_title',
          subtitleKey: 'splash_season_everyday_picnic_subtitle',
          mascotAsset:
              'assets/mascots/sprites/ensembles/trio_morning_awakening_squad.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/everyday/everyday_sunny_picnic.jpg',
          darkGradient: [
            Color(0xFF10241D),
            Color(0xFF1C3A2C),
            Color(0xFF2B2A18),
          ],
          lightGradient: [
            Color(0xFFECFDF5),
            Color(0xFFFEF9C3),
            Color(0xFFE0F2FE),
          ],
          accentColor: Color(0xFF10B981),
          secondaryAccentColor: Color(0xFFFBBF24),
        ),
      SeasonalSplashTheme.everydayTreehouse => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.everydayTreehouse,
          badgeKey: 'splash_season_everyday_treehouse_badge',
          titleKey: 'splash_season_everyday_treehouse_title',
          subtitleKey: 'splash_season_everyday_treehouse_subtitle',
          mascotAsset:
              'assets/mascots/sprites/ensembles/trio_inspiration_quote_atelier.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/everyday/everyday_treehouse_welcome.jpg',
          darkGradient: [
            Color(0xFF1B1912),
            Color(0xFF2B2418),
            Color(0xFF17221B),
          ],
          lightGradient: [
            Color(0xFFFEF3C7),
            Color(0xFFECFCCB),
            Color(0xFFFFEDD5),
          ],
          accentColor: Color(0xFFF59E0B),
          secondaryAccentColor: Color(0xFFFDE68A),
        ),
      SeasonalSplashTheme.everydayFireplace => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.everydayFireplace,
          badgeKey: 'splash_season_everyday_fireplace_badge',
          titleKey: 'splash_season_everyday_fireplace_title',
          subtitleKey: 'splash_season_everyday_fireplace_subtitle',
          mascotAsset:
              'assets/mascots/sprites/ensembles/trio_evening_wind_down_crew.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/everyday/everyday_rainy_fireplace.jpg',
          darkGradient: [
            Color(0xFF1F1412),
            Color(0xFF33201B),
            Color(0xFF161D2B),
          ],
          lightGradient: [
            Color(0xFFFFEDD5),
            Color(0xFFFEF3C7),
            Color(0xFFE2E8F0),
          ],
          accentColor: Color(0xFFE04A3A),
          secondaryAccentColor: Color(0xFFFFB74D),
        ),
      SeasonalSplashTheme.everydayStarlight => const SeasonalLoadingSpec(
          theme: SeasonalSplashTheme.everydayStarlight,
          badgeKey: 'splash_season_everyday_starlight_badge',
          titleKey: 'splash_season_everyday_starlight_title',
          subtitleKey: 'splash_season_everyday_starlight_subtitle',
          mascotAsset: 'assets/mascots/sprites/seren/starlight_blanket.png',
          wallpaperAsset:
              'assets/mascots/wallpapers/everyday/everyday_starlight_slumber.jpg',
          darkGradient: [
            Color(0xFF0B1226),
            Color(0xFF152242),
            Color(0xFF0E1D21),
          ],
          lightGradient: [
            Color(0xFFEEF2FF),
            Color(0xFFE0E7FF),
            Color(0xFFECFDF5),
          ],
          accentColor: Color(0xFF8B5CF6),
          secondaryAccentColor: Color(0xFFFDE68A),
        ),
    };
  }
}
