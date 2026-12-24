import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Design system using Montserrat font exclusively and surfacing the selected
/// Accent Color across buttons, interactive controls, borders, and highlights.
class AppTheme {
  static const String fontFamily = 'Montserrat';
  static const Color defaultAccentColor = Color(0xFFFF9933);

  // Light neutral surfaces
  static const Color lightBg = Color(0xFFFFFFFF);
  static const Color lightSidebar = Color(0xFFF9F9F9);
  static const Color lightSurface = Color(0xFFF4F4F4);
  static const Color lightBorder = Color(0xFFE5E5E5);
  static const Color lightText = Color(0xFF0D0D0D);
  static const Color lightTextSecondary = Color(0xFF676767);

  // Dark neutral surfaces
  static const Color darkBg = Color(0xFF0D0D0D);
  static const Color darkSidebar = Color(0xFF171717);
  static const Color darkSurface = Color(0xFF212121);
  static const Color darkSurfaceElevated = Color(0xFF2F2F2F);
  static const Color darkBorder = Color(0xFF333333);
  static const Color darkText = Color(0xFFECECEC);
  static const Color darkTextSecondary = Color(0xFF9B9B9B);

  static Color _contrastOn(Color color) {
    return color.computeLuminance() > 0.45 ? const Color(0xFF0D0D0D) : Colors.white;
  }

  static TextTheme _buildTextTheme(Color primary, Color secondary) {
    return TextTheme(
      displayLarge: TextStyle(fontFamily: fontFamily, color: primary, fontWeight: FontWeight.w700),
      displayMedium: TextStyle(fontFamily: fontFamily, color: primary, fontWeight: FontWeight.w700),
      displaySmall: TextStyle(fontFamily: fontFamily, color: primary, fontWeight: FontWeight.w600),
      headlineLarge: TextStyle(fontFamily: fontFamily, color: primary, fontWeight: FontWeight.w700),
      headlineMedium: TextStyle(fontFamily: fontFamily, color: primary, fontWeight: FontWeight.w600),
      headlineSmall: TextStyle(fontFamily: fontFamily, color: primary, fontWeight: FontWeight.w600),
      titleLarge: TextStyle(fontFamily: fontFamily, color: primary, fontWeight: FontWeight.w600),
      titleMedium: TextStyle(fontFamily: fontFamily, color: primary, fontWeight: FontWeight.w600),
      titleSmall: TextStyle(fontFamily: fontFamily, color: primary, fontWeight: FontWeight.w500),
      bodyLarge: TextStyle(fontFamily: fontFamily, color: primary, fontWeight: FontWeight.w400),
      bodyMedium: TextStyle(fontFamily: fontFamily, color: primary, fontWeight: FontWeight.w400),
      bodySmall: TextStyle(fontFamily: fontFamily, color: secondary, fontWeight: FontWeight.w400),
      labelLarge: TextStyle(fontFamily: fontFamily, color: primary, fontWeight: FontWeight.w600),
      labelMedium: TextStyle(fontFamily: fontFamily, color: secondary, fontWeight: FontWeight.w500),
      labelSmall: TextStyle(fontFamily: fontFamily, color: secondary, fontWeight: FontWeight.w500),
    );
  }

  static ThemeData lightTheme(Color accentColor) {
    final onAccent = _contrastOn(accentColor);
    final colorScheme = ColorScheme.light(
      primary: accentColor,
      onPrimary: onAccent,
      secondary: accentColor,
      onSecondary: onAccent,
      surface: lightBg,
      onSurface: lightText,
      surfaceContainerLowest: lightBg,
      surfaceContainerLow: lightSidebar,
      surfaceContainer: lightSurface,
      surfaceContainerHigh: const Color(0xFFECECEC),
      surfaceContainerHighest: const Color(0xFFE3E3E3),
      primaryContainer: accentColor.withValues(alpha: 0.14),
      onPrimaryContainer: lightText,
      outline: lightBorder,
      outlineVariant: const Color(0xFFEFEFEF),
      error: const Color(0xFFD92D20),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      textTheme: _buildTextTheme(lightText, lightTextSecondary),
      colorScheme: colorScheme,
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBg,
      canvasColor: lightBg,
      dividerColor: lightBorder,
      hintColor: lightTextSecondary,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? onAccent : const Color(0xFF9E9E9E),
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? accentColor : lightSurface,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? accentColor : lightBorder,
        ),
      ),
      chipTheme: ChipThemeData(
        selectedColor: accentColor,
        backgroundColor: lightSurface,
        labelStyle: const TextStyle(fontFamily: fontFamily, fontSize: 13),
        secondaryLabelStyle: TextStyle(fontFamily: fontFamily, fontSize: 13, color: onAccent),
        side: const BorderSide(color: lightBorder, width: 0.7),
        shape: const StadiumBorder(),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: lightBg,
        foregroundColor: lightText,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        iconTheme: IconThemeData(color: lightText, size: 22),
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: lightText,
          fontSize: 16.5,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: lightSidebar,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: lightSurface,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: lightBorder, width: 0.7),
        ),
      ),
      dialogTheme: DialogThemeData(
        elevation: 0,
        backgroundColor: lightBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: lightBorder, width: 0.8),
        ),
        titleTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: lightText,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: lightTextSecondary,
          fontSize: 13.5,
          height: 1.45,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: lightBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalBackgroundColor: lightBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        showDragHandle: true,
        dragHandleColor: Color(0xFFD0D0D0),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: lightBg,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: Colors.black.withValues(alpha: 0.12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: lightBorder, width: 0.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: accentColor,
          foregroundColor: onAccent,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: lightText,
          side: BorderSide(color: accentColor.withValues(alpha: 0.45)),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentColor,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: lightBorder, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accentColor, width: 1.5),
        ),
        hintStyle: const TextStyle(fontFamily: fontFamily, color: lightTextSecondary, fontSize: 14.5),
        labelStyle: const TextStyle(fontFamily: fontFamily, color: lightTextSecondary, fontSize: 13.5),
      ),
      dividerTheme: const DividerThemeData(
        color: lightBorder,
        thickness: 0.7,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: lightText,
        contentTextStyle: const TextStyle(fontFamily: fontFamily, color: Colors.white, fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  static ThemeData darkTheme(Color accentColor) {
    final onAccent = _contrastOn(accentColor);
    final colorScheme = ColorScheme.dark(
      primary: accentColor,
      onPrimary: onAccent,
      secondary: accentColor,
      onSecondary: onAccent,
      surface: darkSurface,
      onSurface: darkText,
      surfaceContainerLowest: darkBg,
      surfaceContainerLow: darkSidebar,
      surfaceContainer: darkSurface,
      surfaceContainerHigh: darkSurfaceElevated,
      surfaceContainerHighest: const Color(0xFF3A3A3A),
      primaryContainer: accentColor.withValues(alpha: 0.2),
      onPrimaryContainer: darkText,
      outline: darkBorder,
      outlineVariant: const Color(0xFF282828),
      error: const Color(0xFFF97066),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      textTheme: _buildTextTheme(darkText, darkTextSecondary),
      colorScheme: colorScheme,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBg,
      canvasColor: darkBg,
      dividerColor: darkBorder,
      hintColor: darkTextSecondary,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? onAccent : const Color(0xFF9E9E9E),
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? accentColor : darkSurfaceElevated,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? accentColor : darkBorder,
        ),
      ),
      chipTheme: ChipThemeData(
        selectedColor: accentColor,
        backgroundColor: darkSurfaceElevated,
        labelStyle: const TextStyle(fontFamily: fontFamily, fontSize: 13, color: darkText),
        secondaryLabelStyle: TextStyle(fontFamily: fontFamily, fontSize: 13, color: onAccent),
        side: const BorderSide(color: darkBorder, width: 0.7),
        shape: const StadiumBorder(),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkBg,
        foregroundColor: darkText,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        iconTheme: IconThemeData(color: darkText, size: 22),
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: darkText,
          fontSize: 16.5,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: darkSidebar,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: darkSurface,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: darkBorder, width: 0.7),
        ),
      ),
      dialogTheme: DialogThemeData(
        elevation: 0,
        backgroundColor: darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: darkBorder, width: 0.8),
        ),
        titleTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: darkText,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: darkTextSecondary,
          fontSize: 13.5,
          height: 1.45,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: darkSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalBackgroundColor: darkSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        showDragHandle: true,
        dragHandleColor: Color(0xFF525252),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: darkSurfaceElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: darkBorder, width: 0.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: accentColor,
          foregroundColor: onAccent,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: darkText,
          side: BorderSide(color: accentColor.withValues(alpha: 0.55)),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentColor,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurfaceElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: darkBorder, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accentColor, width: 1.5),
        ),
        hintStyle: const TextStyle(fontFamily: fontFamily, color: darkTextSecondary, fontSize: 14.5),
        labelStyle: const TextStyle(fontFamily: fontFamily, color: darkTextSecondary, fontSize: 13.5),
      ),
      dividerTheme: const DividerThemeData(
        color: darkBorder,
        thickness: 0.7,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: darkSurfaceElevated,
        contentTextStyle: const TextStyle(fontFamily: fontFamily, color: darkText, fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
