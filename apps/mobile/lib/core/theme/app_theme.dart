import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';

class AppTheme {
  static const String primaryFontFamily = 'PlusJakartaSans';

  static const List<String> fontFallbacks = [
    'PlusJakartaSans',
    'Plus Jakarta Sans',
    'DM Sans',
    'Roboto',
  ];

  static TextTheme _buildTextTheme(Color primary, Color secondary, Color muted) {
    return TextTheme(
      headlineMedium: TextStyle(
        fontFamily: primaryFontFamily,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: primary,
        fontFamilyFallback: fontFallbacks,
      ),
      titleLarge: TextStyle(
        fontFamily: primaryFontFamily,
        fontSize: 17.5,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.25,
        color: primary,
        fontFamilyFallback: fontFallbacks,
      ),
      titleMedium: TextStyle(
        fontFamily: primaryFontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: primary,
        fontFamilyFallback: fontFallbacks,
      ),
      titleSmall: TextStyle(
        fontFamily: primaryFontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: primary,
        fontFamilyFallback: fontFallbacks,
      ),
      bodyLarge: TextStyle(
        fontFamily: primaryFontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: primary,
        fontFamilyFallback: fontFallbacks,
      ),
      bodyMedium: TextStyle(
        fontFamily: primaryFontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: secondary,
        fontFamilyFallback: fontFallbacks,
      ),
      bodySmall: TextStyle(
        fontFamily: primaryFontFamily,
        fontSize: 11.5,
        fontWeight: FontWeight.w400,
        color: muted,
        fontFamilyFallback: fontFallbacks,
      ),
      labelLarge: TextStyle(
        fontFamily: primaryFontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: primary,
        fontFamilyFallback: fontFallbacks,
      ),
      labelMedium: TextStyle(
        fontFamily: primaryFontFamily,
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
        color: secondary,
        fontFamilyFallback: fontFallbacks,
      ),
      labelSmall: TextStyle(
        fontFamily: primaryFontFamily,
        fontSize: 11,
        fontWeight: FontWeight.w400,
        color: muted,
        fontFamilyFallback: fontFallbacks,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: primaryFontFamily,
      scaffoldBackgroundColor: AppColors.darkBg,
      canvasColor: AppColors.darkCard,
      dividerColor: AppColors.darkHairline,
      textTheme: _buildTextTheme(
        AppColors.darkTextPrimary,
        AppColors.darkTextSecondary,
        AppColors.darkTextMuted,
      ),
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primaryLight,
        secondary: AppColors.accent,
        surface: AppColors.darkCard,
        surfaceContainerLowest: AppColors.darkRecessed,
        surfaceContainerLow: AppColors.darkSheet,
        surfaceContainer: AppColors.darkPanel,
        surfaceContainerHigh: AppColors.darkCardElevated,
        surfaceContainerHighest: AppColors.darkTrack,
        outline: AppColors.darkHairline,
        outlineVariant: AppColors.darkHairline,
        error: AppColors.errorLight,
        onPrimary: Colors.white,
        onSecondary: Colors.black,
        onSurface: AppColors.darkTextPrimary,
        onSurfaceVariant: AppColors.darkTextSecondary,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkHairline,
        thickness: 0.5,
        space: 0.5,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.darkSheet,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.darkPanel,
        selectedColor: AppColors.primaryLight,
        secondarySelectedColor: AppColors.primaryLight,
        side: const BorderSide(color: AppColors.darkHairline, width: 0.5),
        labelStyle: WidgetStateTextStyle.resolveWith((states) {
          return TextStyle(
            fontSize: 12,
            color: states.contains(WidgetState.selected)
                ? Colors.white
                : AppColors.darkTextPrimary,
            fontWeight: FontWeight.w500,
            fontFamilyFallback: fontFallbacks,
          );
        }),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkBg,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        iconTheme: IconThemeData(color: AppColors.darkTextPrimary, size: 21),
        titleTextStyle: TextStyle(
          fontFamily: primaryFontFamily,
          fontSize: 17.5,
          fontWeight: FontWeight.w600,
          color: AppColors.darkTextPrimary,
          letterSpacing: -0.25,
          fontFamilyFallback: fontFallbacks,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.serenWarmCardDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: TextStyle(
          fontFamily: primaryFontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.25,
          color: AppColors.darkTextPrimary,
          fontFamilyFallback: fontFallbacks,
        ),
        contentTextStyle: TextStyle(
          fontFamily: primaryFontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.darkTextSecondary,
          fontFamilyFallback: fontFallbacks,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.darkCard,
        selectedItemColor: AppColors.primaryLight,
        unselectedItemColor: AppColors.darkTextSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 12,
        selectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 11.5),
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w400, fontSize: 11.5),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF2C2B29),
        labelStyle: const TextStyle(color: AppColors.darkTextSecondary),
        hintStyle: const TextStyle(color: AppColors.darkTextMuted),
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
          borderSide: const BorderSide(color: AppColors.primaryLight, width: 1.2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return Colors.white.withValues(alpha: 0.85);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.primaryLight;
          return AppColors.darkSwitchTrack;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: primaryFontFamily,
      scaffoldBackgroundColor: AppColors.lightBg,
      canvasColor: AppColors.lightCard,
      dividerColor: AppColors.lightHairline,
      textTheme: _buildTextTheme(
        AppColors.lightTextPrimary,
        AppColors.lightTextSecondary,
        AppColors.lightTextMuted,
      ),
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: AppColors.lightCard,
        surfaceContainerLowest: AppColors.lightRecessed,
        surfaceContainerLow: AppColors.lightSheet,
        surfaceContainer: AppColors.lightPanel,
        surfaceContainerHigh: AppColors.lightCardElevated,
        surfaceContainerHighest: AppColors.lightTrack,
        outline: AppColors.lightHairline,
        outlineVariant: AppColors.lightHairline,
        error: AppColors.error,
        onPrimary: Colors.white,
        onSecondary: Colors.black,
        onSurface: AppColors.lightTextPrimary,
        onSurfaceVariant: AppColors.lightTextSecondary,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.lightHairline,
        thickness: 0.5,
        space: 0.5,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.lightSheet,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.lightPanel,
        selectedColor: AppColors.primary,
        secondarySelectedColor: AppColors.primary,
        side: const BorderSide(color: AppColors.lightHairline, width: 0.5),
        labelStyle: WidgetStateTextStyle.resolveWith((states) {
          return TextStyle(
            fontSize: 12,
            color: states.contains(WidgetState.selected)
                ? Colors.white
                : AppColors.lightTextPrimary,
            fontWeight: FontWeight.w500,
            fontFamilyFallback: fontFallbacks,
          );
        }),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.lightBg,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        iconTheme: IconThemeData(color: AppColors.lightTextPrimary, size: 21),
        titleTextStyle: TextStyle(
          fontFamily: primaryFontFamily,
          fontSize: 17.5,
          fontWeight: FontWeight.w600,
          color: AppColors.lightTextPrimary,
          letterSpacing: -0.25,
          fontFamilyFallback: fontFallbacks,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.serenWarmCardLight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: TextStyle(
          fontFamily: primaryFontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.25,
          color: AppColors.lightTextPrimary,
          fontFamilyFallback: fontFallbacks,
        ),
        contentTextStyle: TextStyle(
          fontFamily: primaryFontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.lightTextSecondary,
          fontFamilyFallback: fontFallbacks,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.lightCard,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.lightTextSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 12,
        selectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 11.5),
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w400, fontSize: 11.5),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF3F0EA),
        labelStyle: const TextStyle(color: AppColors.lightTextSecondary),
        hintStyle: const TextStyle(color: AppColors.lightTextMuted),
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
          borderSide: const BorderSide(color: AppColors.primary, width: 1.2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.primary;
          return AppColors.lightSwitchTrack;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );
  }
}
