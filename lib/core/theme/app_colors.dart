import 'package:flutter/material.dart';

/// Brand palette constants plus the app's semantic color facade.
///
/// The facade exists for helpers that have no `BuildContext` (snackbars,
/// painters, text-style caches). It is backed by [AppPalette], an immutable
/// `ThemeExtension` attached to both `AppTheme` themes. `main.dart` calls
/// [AppColors.syncWithTheme] in the root `MaterialApp.builder`. A central
/// `ShellRoute` scope, plus wrappers around dialogs and bottom sheets, rebuild
/// context-free consumers when the theme changes without replacing the
/// `Navigator` or losing the back stack.
class AppColors {
  // Brand Primary & Heritage Tones
  static const Color primary = Color(0xFF134E4A); // Deep Teal Heritage
  static const Color primaryDark = Color(0xFF0F3B38);
  static const Color primaryLight = Color(0xFF14B8A6);
  static const Color lightPrimaryMuted = Color(0xFFCCFBF1);
  static const Color darkPrimaryMuted = Color(0xFF134E4A);

  // Amber & Accent Gold
  static const Color accent = Color(0xFFD97706); // Warm Amber Gold
  static const Color accentLight = Color(0xFFFDE68A);
  static const Color accentDark = Color(0xFF92400E);

  /// High-contrast foreground for text/icons placed on the amber accent fill.
  static const Color onAccent = lightTextPrimary;

  // Light palette constants (used by [AppTheme] to seed the M3 scheme).
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF1F5F9);
  static const Color lightDivider = Color(0xFFE2E8F0);
  static const Color lightBorder = Color(0xFFCBD5E1);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightTextMuted = Color(0xFF64748B);

  // Dark palette constants.
  static const Color darkBackground = Color(0xFF0B1320);
  static const Color darkSurface = Color(0xFF152238);
  static const Color darkSurfaceVariant = Color(0xFF1E2D4A);
  static const Color darkBorder = Color(0xFF334663);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  // Status & Feedback
  static const Color success = Color(0xFF16A34A);
  static const Color successMuted = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFEA580C);
  static const Color warningMuted = Color(0xFFFFEDD5);
  static const Color error = Color(0xFFDC2626);
  static const Color errorMuted = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF0284C7);
  static const Color infoMuted = Color(0xFFE0F2FE);

  /// Kept white for text over images/gradients/footers in either theme.
  static const Color textLight = Color(0xFFF8FAFC);

  /// Deep amber used behind the small "Featured" badge.
  static const Color accentBadgeFill = Color(0xFF92400E);
  static const Color onAccentBadge = textLight;

  static AppPalette _current = AppPalette.light();

  /// The palette currently attached to the active `Theme`.
  static AppPalette get palette => _current;

  /// Compatibility getter for legacy call sites and tests.
  static bool get isDark => _current.brightness == Brightness.dark;

  /// Compatibility setter used by unit tests that pump bare `MaterialApp`s.
  /// The app itself never calls this; [syncWithTheme] is the single source.
  static set isDark(bool value) {
    _current = value ? AppPalette.dark() : AppPalette.light();
  }

  /// Points the context-free facade at the theme currently in effect.
  static void sync(AppPalette next) {
    _current = next;
  }

  /// Reads the palette from the active `ThemeData` extension.
  static void syncWithTheme(BuildContext context) =>
      sync(AppPalette.of(context));

  // Semantic, brightness-aware tokens used throughout the UI.
  static Color get background => _current.background;
  static Color get surface => _current.surface;
  static Color get surfaceVariant => _current.surfaceVariant;
  static Color get divider => _current.divider;
  static Color get border => _current.border;
  static Color get textPrimary => _current.textPrimary;
  static Color get textSecondary => _current.textSecondary;
  static Color get textMuted => _current.textMuted;
  static Color get primaryMuted => _current.primaryMuted;
  static Color get primaryInk => _current.primaryInk;
  static Color get accentInk => _current.accentInk;
  static Color get shadow => _current.shadow;

  static Color get primaryFill => _current.primaryFill;
  static Color get successFill => _current.successFill;
  static Color get warningFill => _current.warningFill;
  static Color get errorFill => _current.errorFill;
  static Color get infoFill => _current.infoFill;
  static Color get successInk => _current.successInk;
  static Color get warningInk => _current.warningInk;
  static Color get errorInk => _current.errorInk;
  static Color get infoInk => _current.infoInk;
  static Color get violetInk => _current.violetInk;

  static Color get accentBadgeFillForTheme => _current.accentBadgeFill;
  static Color get onAccentBadgeForTheme => _current.onAccentBadge;
}

/// Immutable semantic palette attached to `ThemeData.extensions`.
///
/// This is the Flutter/Material 3 way to expose custom colors: because `Theme`
/// is an `InheritedWidget`, all descendants — including overlay routes —
/// rebuild automatically when the brightness changes.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.divider,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.primaryMuted,
    required this.primaryInk,
    required this.accentInk,
    required this.shadow,
    required this.primaryFill,
    required this.successFill,
    required this.warningFill,
    required this.errorFill,
    required this.infoFill,
    required this.successInk,
    required this.warningInk,
    required this.errorInk,
    required this.infoInk,
    required this.violetInk,
    required this.accentBadgeFill,
    required this.onAccentBadge,
  });

  factory AppPalette.light() => AppPalette.fromColorScheme(
    ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ),
  );

  factory AppPalette.dark() => AppPalette.fromColorScheme(
    ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
    ),
  );

  factory AppPalette.fromColorScheme(ColorScheme scheme) {
    final dark = scheme.brightness == Brightness.dark;
    return AppPalette(
      brightness: scheme.brightness,
      background: scheme.surface,
      surface: scheme.surface,
      surfaceVariant: scheme.surfaceContainerHighest,
      divider: scheme.outlineVariant,
      border: scheme.outlineVariant,
      textPrimary: scheme.onSurface,
      textSecondary: scheme.onSurfaceVariant,
      textMuted: scheme.onSurfaceVariant,
      primaryMuted: scheme.primaryContainer,
      primaryInk: scheme.onPrimaryContainer,
      accentInk: dark ? AppColors.accentLight : AppColors.accentDark,
      shadow: scheme.shadow,
      primaryFill: scheme.primaryContainer,
      successFill: dark ? const Color(0xFF14532D) : AppColors.successMuted,
      warningFill: dark ? const Color(0xFF7C2D12) : AppColors.warningMuted,
      errorFill: dark ? const Color(0xFF7F1D1D) : AppColors.errorMuted,
      infoFill: dark ? const Color(0xFF0C4A6E) : AppColors.infoMuted,
      successInk: dark ? const Color(0xFF86EFAC) : const Color(0xFF15803D),
      warningInk: dark ? const Color(0xFFFDBA74) : const Color(0xFFC2410C),
      errorInk: dark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C),
      infoInk: dark ? const Color(0xFF7DD3FC) : const Color(0xFF0369A1),
      violetInk: dark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9),
      accentBadgeFill: AppColors.accentBadgeFill,
      onAccentBadge: AppColors.onAccentBadge,
    );
  }

  static AppPalette of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppPalette>() ??
        AppPalette.fromColorScheme(theme.colorScheme);
  }

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color divider;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color primaryMuted;
  final Color primaryInk;
  final Color accentInk;
  final Color shadow;
  final Color primaryFill;
  final Color successFill;
  final Color warningFill;
  final Color errorFill;
  final Color infoFill;
  final Color successInk;
  final Color warningInk;
  final Color errorInk;
  final Color infoInk;
  final Color violetInk;
  final Color accentBadgeFill;
  final Color onAccentBadge;

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(covariant AppPalette? other, double t) {
    if (other == null || identical(this, other)) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return AppPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceVariant: mix(surfaceVariant, other.surfaceVariant),
      divider: mix(divider, other.divider),
      border: mix(border, other.border),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textMuted: mix(textMuted, other.textMuted),
      primaryMuted: mix(primaryMuted, other.primaryMuted),
      primaryInk: mix(primaryInk, other.primaryInk),
      accentInk: mix(accentInk, other.accentInk),
      shadow: mix(shadow, other.shadow),
      primaryFill: mix(primaryFill, other.primaryFill),
      successFill: mix(successFill, other.successFill),
      warningFill: mix(warningFill, other.warningFill),
      errorFill: mix(errorFill, other.errorFill),
      infoFill: mix(infoFill, other.infoFill),
      successInk: mix(successInk, other.successInk),
      warningInk: mix(warningInk, other.warningInk),
      errorInk: mix(errorInk, other.errorInk),
      infoInk: mix(infoInk, other.infoInk),
      violetInk: mix(violetInk, other.violetInk),
      accentBadgeFill: mix(accentBadgeFill, other.accentBadgeFill),
      onAccentBadge: mix(onAccentBadge, other.onAccentBadge),
    );
  }
}
