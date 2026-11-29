import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yemen_real_estate_portal/core/theme/app_colors.dart';
import 'package:yemen_real_estate_portal/core/theme/app_theme.dart';

void main() {
  tearDown(() => AppColors.isDark = false);

  test('both themes expose a complete semantic palette', () {
    for (final theme in <ThemeData>[AppTheme.lightTheme, AppTheme.darkTheme]) {
      final scheme = theme.colorScheme;
      final palette = theme.extension<AppPalette>();
      expect(palette, isNotNull, reason: 'ThemeExtension missing');
      expect(palette!.brightness, scheme.brightness);
      expect(theme.useMaterial3, isTrue);

      // Roles that Flutter would otherwise silently fall back to black/onSurface.
      expect(scheme.onSurfaceVariant, isNot(scheme.onSurface));
      expect(scheme.surfaceContainerHighest, isNot(scheme.surface));
      expect(scheme.inverseSurface, isNot(Colors.black));
      expect(scheme.onInverseSurface, isNot(Colors.black));
    }
  });

  test('semantic text/ink pairs meet WCAG AA in both themes', () {
    for (final theme in <ThemeData>[AppTheme.lightTheme, AppTheme.darkTheme]) {
      final scheme = theme.colorScheme;
      final p = theme.extension<AppPalette>()!;
      final name = scheme.brightness.name;

      expectContrast(
        scheme.onPrimary,
        scheme.primary,
        4.5,
        '$name primary button',
      );
      expectContrast(scheme.onSurface, scheme.surface, 4.5, '$name body text');
      expectContrast(p.textPrimary, p.surface, 4.5, '$name card title');
      expectContrast(p.textSecondary, p.surface, 4.5, '$name secondary text');
      expectContrast(
        scheme.onSurfaceVariant,
        scheme.surfaceContainerHighest,
        4.5,
        '$name surface variant text',
      );
      expectContrast(p.primaryInk, p.primaryFill, 4.5, '$name primary badge');
      expectContrast(
        p.accentBadgeFill,
        p.onAccentBadge,
        4.5,
        '$name featured badge',
      );
      expectContrast(AppColors.accent, AppColors.onAccent, 4.5, 'amber CTA');
      expectContrast(p.successInk, p.successFill, 4.5, '$name success badge');
      expectContrast(p.warningInk, p.warningFill, 4.5, '$name warning badge');
      expectContrast(p.errorInk, p.errorFill, 4.5, '$name error badge');
      expectContrast(p.infoInk, p.infoFill, 4.5, '$name info badge');
    }
  });

  test('context-free facade follows the synced palette', () {
    AppColors.sync(AppPalette.light());
    expect(AppColors.isDark, isFalse);
    final lightSurface = AppColors.surface;

    AppColors.sync(AppPalette.dark());
    expect(AppColors.isDark, isTrue);
    expect(AppColors.surface, isNot(lightSurface));
    expect(AppColors.textPrimary, AppPalette.dark().textPrimary);
  });
}

void expectContrast(Color ink, Color fill, double minimum, String label) {
  final ratio = contrastRatio(ink, fill);
  expect(
    ratio,
    greaterThanOrEqualTo(minimum),
    reason:
        '$label contrast is ${ratio.toStringAsFixed(2)}:1 '
        '(${(ink.value).toRadixString(16)} on '
        '${(fill.value).toRadixString(16)})',
  );
}

double contrastRatio(Color a, Color b) {
  final l1 = _relativeLuminance(a);
  final l2 = _relativeLuminance(b);
  final light = l1 > l2 ? l1 : l2;
  final dark = l1 > l2 ? l2 : l1;
  return (light + 0.05) / (dark + 0.05);
}

double _relativeLuminance(Color color) {
  double channel(int value) {
    final c = value / 255;
    return c <= 0.04045
        ? c / 12.92
        : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(color.red) +
      0.7152 * channel(color.green) +
      0.0722 * channel(color.blue);
}
