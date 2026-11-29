import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';

/// Material 3 themes generated from the brand seed.
///
/// `ColorScheme.fromSeed` supplies a complete, internally consistent set of
/// role pairs. Brand amber is applied as the secondary role with its own tested
/// fill/ink pair. [AppPalette] carries the few extra semantic tokens the app
/// needs; both themes attach it so every widget can read colors reactively via
/// `AppPalette.of(context)`.
class AppTheme {
  static final ThemeData lightTheme = _build(Brightness.light);
  static final ThemeData darkTheme = _build(Brightness.dark);
}

ThemeData _build(Brightness brightness) {
  final seeded = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: brightness,
  );
  final dark = brightness == Brightness.dark;

  // Keep the heritage amber accent, but with a complete M3 scheme underneath.
  final scheme = seeded.copyWith(
    secondary: AppColors.accent,
    onSecondary: AppColors.onAccent,
    secondaryContainer: dark ? const Color(0xFF7C2D12) : AppColors.accentLight,
    onSecondaryContainer: dark ? AppColors.accentLight : AppColors.accentDark,
  );
  final palette = AppPalette.fromColorScheme(scheme);
  final base = AppFonts.cairoTextTheme();

  TextStyle cairo({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double height = 1.25,
  }) => AppFonts.cairo(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color ?? palette.textPrimary,
    height: height,
  );

  const radiusMedium = 14.0;
  const radiusLarge = 18.0;

  final textTheme = base.copyWith(
    displaySmall: cairo(fontSize: 34, fontWeight: FontWeight.bold),
    headlineLarge: cairo(
      fontSize: 27,
      fontWeight: FontWeight.bold,
      height: 1.2,
    ),
    headlineMedium: cairo(
      fontSize: 22,
      fontWeight: FontWeight.bold,
      height: 1.25,
    ),
    headlineSmall: cairo(fontSize: 18, fontWeight: FontWeight.bold),
    titleLarge: cairo(fontSize: 16, fontWeight: FontWeight.bold),
    titleMedium: cairo(fontSize: 14.5, fontWeight: FontWeight.w600),
    titleSmall: cairo(fontSize: 13, fontWeight: FontWeight.w600),
    bodyLarge: cairo(fontSize: 16, color: palette.textPrimary),
    bodyMedium: cairo(fontSize: 14, color: palette.textSecondary),
    bodySmall: cairo(fontSize: 12, color: palette.textSecondary),
    labelLarge: cairo(fontSize: 14, fontWeight: FontWeight.bold),
    labelMedium: cairo(fontSize: 12.5, fontWeight: FontWeight.w600),
    labelSmall: cairo(fontSize: 11, fontWeight: FontWeight.w500),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: palette.background,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    colorScheme: scheme,
    extensions: <ThemeExtension<dynamic>>[palette],
    textTheme: textTheme,
    primaryTextTheme: textTheme,

    appBarTheme: AppBarTheme(
      backgroundColor: palette.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      toolbarHeight: 64,
      iconTheme: IconThemeData(color: palette.primaryInk),
      titleTextStyle: cairo(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: palette.textPrimary,
      ),
    ),

    cardTheme: CardThemeData(
      color: palette.surface,
      elevation: dark ? 0 : 1.5,
      shadowColor: palette.shadow,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusLarge),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.surfaceVariant,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle: cairo(fontSize: 13.5, color: palette.textMuted),
      labelStyle: cairo(fontSize: 13.5, color: palette.textSecondary),
      prefixIconColor: palette.textSecondary,
      suffixIconColor: palette.textSecondary,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMedium),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMedium),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMedium),
        borderSide: BorderSide(color: palette.primaryInk, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMedium),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMedium),
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        minimumSize: const Size(48, 50),
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
        shape: const StadiumBorder(),
        textStyle: cairo(
          fontSize: 14.5,
          fontWeight: FontWeight.bold,
          color: scheme.onPrimary,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        minimumSize: const Size(48, 50),
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
        shape: const StadiumBorder(),
        textStyle: cairo(
          fontSize: 14.5,
          fontWeight: FontWeight.bold,
          color: scheme.onPrimary,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: palette.primaryInk,
        side: BorderSide(color: palette.primaryInk, width: 1.5),
        minimumSize: const Size(48, 50),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: const StadiumBorder(),
        textStyle: cairo(fontSize: 14, fontWeight: FontWeight.bold),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: palette.primaryInk,
        minimumSize: const Size(40, 44),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: const StadiumBorder(),
        textStyle: cairo(fontSize: 14, fontWeight: FontWeight.bold),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: palette.primaryInk,
        minimumSize: const Size(44, 44),
        iconSize: 24,
        shape: const CircleBorder(),
      ),
    ),

    chipTheme: ChipThemeData(
      showCheckmark: false,
      elevation: 0,
      pressElevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      labelPadding: const EdgeInsets.symmetric(horizontal: 12),
      side: BorderSide.none,
      shape: const StadiumBorder(),
      selectedColor: scheme.primary,
      backgroundColor: palette.surfaceVariant,
      labelStyle: cairo(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: palette.textSecondary,
      ),
      secondaryLabelStyle: cairo(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: scheme.onPrimary,
      ),
      checkmarkColor: scheme.onPrimary,
    ),

    dividerTheme: DividerThemeData(
      color: palette.divider,
      thickness: 1,
      space: 1,
    ),

    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: palette.surface,
      selectedItemColor: palette.primaryInk,
      unselectedItemColor: palette.textMuted,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
      showUnselectedLabels: true,
    ),

    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: palette.surface,
      selectedIconTheme: IconThemeData(color: palette.primaryInk),
      unselectedIconTheme: IconThemeData(color: palette.textSecondary),
      selectedLabelTextStyle: cairo(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: palette.primaryInk,
      ),
      unselectedLabelTextStyle: cairo(
        fontSize: 12,
        color: palette.textSecondary,
      ),
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusLarge + 2),
      ),
      titleTextStyle: cairo(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: palette.textPrimary,
      ),
      contentTextStyle: cairo(fontSize: 14, color: palette.textSecondary),
    ),

    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: palette.divider,
      dragHandleSize: const Size(40, 4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),

    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: cairo(fontSize: 13.5, color: scheme.onInverseSurface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusMedium),
      ),
    ),
  );
}
