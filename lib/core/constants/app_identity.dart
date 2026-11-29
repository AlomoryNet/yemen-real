import 'dart:ui' show Locale;

/// Single source of truth for the app's public identity.
///
/// Native build files cannot import Dart constants, so tests read those files
/// and assert they stay aligned with these values. The Dart package name
/// deliberately remains `yemen_real_estate_portal`; only native package IDs
/// change to [androidApplicationId]/[iosBundleId].
abstract final class AppIdentity {
  static const String nameAr = 'البوابة العقارية';
  static const String nameEn = 'Estate Portal';

  static const String androidApplicationId = 'net.alomory.estateportal';
  static const String iosBundleId = 'net.alomory.estateportal';

  static const String webHost = 'alomory.net';
  static const String webOrigin = 'https://alomory.net';

  static String nameFor(Locale locale) =>
      locale.languageCode == 'ar' ? nameAr : nameEn;
}
