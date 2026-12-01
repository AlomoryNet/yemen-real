import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yemen_real_estate_portal/config/app_config.dart';
import 'package:yemen_real_estate_portal/core/constants/app_constants.dart';
import 'package:yemen_real_estate_portal/core/theme/app_colors.dart';
import 'package:yemen_real_estate_portal/core/theme/app_fonts.dart';
import 'package:yemen_real_estate_portal/core/theme/app_theme.dart';
import 'package:yemen_real_estate_portal/l10n/app_localizations.dart';
import 'package:yemen_real_estate_portal/models/property.dart';
import 'package:yemen_real_estate_portal/services/supabase_service.dart';
import 'package:yemen_real_estate_portal/shared/widgets/app_bottom_nav_bar.dart';
import 'package:yemen_real_estate_portal/shared/widgets/app_header.dart';
import 'package:yemen_real_estate_portal/shared/widgets/property_card.dart';
import 'package:yemen_real_estate_portal/shared/widgets/property_filter_sheet.dart';

// Golden tests are tagged 'golden'.
//
// Pixel-perfect `matchesGoldenFile` comparisons are platform-dependent: these
// goldens were generated on the maintainer's machine and pass locally, but on
// Ubuntu CI they fail with ~0.6-2.1% pixel diffs (font rasterization,
// anti-aliasing, scaling) even though no rendering changed. That's not a real
// regression, so CI runs `flutter test --exclude-tags=golden`; local `flutter
// test` still runs everything. If rendering changes intentionally, regenerate
// locally with `flutter test --update-goldens`. See AGENTS.md / TODO.md.

void main() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final cairoFont = (await rootBundle.load(
    'assets/fonts/Cairo.ttf',
  )).buffer.asByteData();

  Future<void> loadCairoFont() async {
    final loader = FontLoader(AppFonts.family)
      ..addFont(Future<ByteData>.value(cairoFont));
    await loader.load();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AppConfig.setForceDemoModeForTesting(true);
    await SupabaseService.initialize();
  });

  tearDown(() => AppColors.isDark = false);
  tearDownAll(() => AppConfig.setForceDemoModeForTesting(false));

  Future<void> pumpApp(
    WidgetTester tester, {
    required bool dark,
    required Locale locale,
    required Widget body,
  }) async {
    AppColors.isDark = dark;
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: locale,
          home: Scaffold(
            appBar: const AppHeader(),
            body: SingleChildScrollView(child: body),
            bottomNavigationBar: AppBottomNavBar(currentRoute: '/'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Property demoProperty() => Property(
    id: 'golden-property',
    ownerId: 'owner',
    title: 'شقة للبيع في صنعاء',
    description: 'عقار للاختبار',
    dealType: AppConstants.dealSale,
    propertyTypeId: 'apartment',
    city: 'صنعاء',
    district: 'بيت بوس',
    price: 125000000,
    areaSqm: 140,
    contactPhone: '+967770000000',
    createdAt: DateTime(2026),
  );

  testWidgets('goldens: Arabic home shell in light theme', tags: ['golden'], (tester) async {
    await loadCairoFont();
    await pumpApp(
      tester,
      dark: false,
      locale: const Locale('ar', 'YE'),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: PropertyCard(property: demoProperty(), onTap: () {}),
      ),
    );

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/arabic_home_shell_light.png'),
    );
  });

  testWidgets('goldens: Arabic home shell in dark theme', tags: ['golden'], (tester) async {
    await loadCairoFont();
    await pumpApp(
      tester,
      dark: true,
      locale: const Locale('ar', 'YE'),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: PropertyCard(property: demoProperty(), onTap: () {}),
      ),
    );

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/arabic_home_shell_dark.png'),
    );
  });

  testWidgets('goldens: English advanced filter sheet in light theme', tags: ['golden'], (
    tester,
  ) async {
    await loadCairoFont();
    AppColors.isDark = false;
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en', 'US'),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: PropertyFilterSheet(
              initial: PropertyFilterSelection(),
              showAdvancedFilters: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(PropertyFilterSheet),
      matchesGoldenFile('goldens/english_filter_sheet_light.png'),
    );
  });
}
