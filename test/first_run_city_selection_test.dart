import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yemen_real_estate_portal/config/app_config.dart';
import 'package:yemen_real_estate_portal/core/l10n/app_locale.dart';
import 'package:yemen_real_estate_portal/core/theme/app_theme.dart';
import 'package:yemen_real_estate_portal/features/home/presentation/home_screen.dart';
import 'package:yemen_real_estate_portal/l10n/app_localizations.dart';
import 'package:yemen_real_estate_portal/services/supabase_service.dart';
import 'package:yemen_real_estate_portal/shared/widgets/city_selection_sheet.dart';

import 'helpers/fake_geolocator.dart';
import 'helpers/maplibre_test_stub.dart';

void main() {
  setUp(() async {
    registerFakeMapLibrePlatform();
    AppConfig.setForceDemoModeForTesting(true);
    AppLocale.current = const Locale('ar', 'YE');
    await SupabaseService.initialize();
  });

  tearDown(() {
    resetGeolocatorMock();
    AppConfig.setForceDemoModeForTesting(false);
    AppLocale.current = const Locale('ar', 'YE');
  });

  Future<void> pumpHome(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ar', 'YE'),
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pump();
    // Advance past the 2s first-run delay, then let the async chain
    // (settings load -> permission -> sheet) and its entrance animation run.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
  }

  testWidgets('first run asks for permission and confirms a city', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final calls = <String>[];
    mockGeolocator(
      checkPermission: LocationPermission.denied,
      requestPermission: LocationPermission.denied,
      calls: calls,
    );

    await pumpHome(tester);

    expect(calls, contains('requestPermission'));
    expect(find.byType(CitySelectionSheet), findsOneWidget);
    expect(find.text('اختر مدينتك'), findsOneWidget);

    final confirm = find.text('تأكيد المدينة');
    await tester.ensureVisible(confirm);
    await tester.pump();
    await tester.tap(confirm);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    await tester.pump();
    await tester.pump();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('settings_location_prompt_shown'), isTrue);
    expect(prefs.getString('settings_governorate'), 'إب');
  });

  testWidgets('a completed first run does not prompt again', (tester) async {
    SharedPreferences.setMockInitialValues({
      'settings_location_prompt_shown': true,
      'settings_governorate': 'عدن',
    });
    final calls = <String>[];
    mockGeolocator(
      checkPermission: LocationPermission.always,
      position: null,
      calls: calls,
    );

    await pumpHome(tester);

    expect(calls, isNot(contains('requestPermission')));
    expect(find.byType(CitySelectionSheet), findsNothing);
  });
}
