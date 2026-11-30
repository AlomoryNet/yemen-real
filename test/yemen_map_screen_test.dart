import 'package:flutter/material.dart';
import 'package:yemen_real_estate_portal/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yemen_real_estate_portal/config/app_config.dart';
import 'package:yemen_real_estate_portal/core/l10n/app_locale.dart';
import 'package:yemen_real_estate_portal/features/map/presentation/yemen_map_screen.dart';
import 'package:yemen_real_estate_portal/models/property_type.dart';
import 'package:yemen_real_estate_portal/providers/location_provider.dart';
import 'package:yemen_real_estate_portal/providers/settings_provider.dart';
import 'package:yemen_real_estate_portal/services/supabase_service.dart';
import 'helpers/maplibre_test_stub.dart';

void main() {
  setUp(() async {
    registerFakeMapLibrePlatform();
    AppConfig.setForceDemoModeForTesting(true);
    await SupabaseService.initialize();
  });

  tearDownAll(() {
    AppConfig.setForceDemoModeForTesting(false);
  });

  testWidgets('YemenMapScreen renders map controls, chips and header', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('ar', 'YE'),
          home: YemenMapScreen(key: UniqueKey()),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify presence of the floating search pill, filter button and map/list toggle
    expect(find.text('ابحث بالمحافظة، الحي، أو اسم العقار...'), findsWidgets);
    // A direct /map visit starts scoped to the default city, so the active
    // filter label is shown instead of the plain "Filters" chip.
    expect(find.text('الفلاتر ✓'), findsOneWidget);
    expect(find.byIcon(Icons.tune), findsOneWidget);
    expect(find.text('عرض القائمة'), findsOneWidget);

    // The filter button, live result badge and every active filter chip share
    // one height so the floating header reads as a single aligned chip row.
    final countHeight = tester
        .getSize(find.byKey(const ValueKey('map_result_count_chip')))
        .height;
    expect(
      tester.getSize(find.byKey(const ValueKey('map_filter_button'))).height,
      countHeight,
    );
    final chipFinders = find.byType(Chip);
    expect(chipFinders, findsWidgets);
    for (var i = 0; i < chipFinders.evaluate().length; i++) {
      expect(tester.getSize(chipFinders.at(i)).height, countHeight);
    }

    // The compact add-property FAB belongs to the list view *and* to the
    // "FAB above map FAB" setting. The default outline mode hides it.
    expect(find.byKey(const ValueKey('map_add_property_fab')), findsNothing);
    await tester.tap(find.text('عرض القائمة'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('map_add_property_fab')), findsNothing);
  });

  testWidgets('map list shows the add-property FAB only in FAB mode', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    SharedPreferences.setMockInitialValues({});
    // This test writes a non-default add-property style to the mock prefs;
    // reset them so later map tests still see the real app defaults.
    addTearDown(() => SharedPreferences.setMockInitialValues({}));
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(settingsProvider.notifier).loaded;
    await container.read(settingsProvider.notifier).setAddPropertyStyle('fab');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ar', 'YE'),
          home: YemenMapScreen(key: UniqueKey(), initialListView: true),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const ValueKey('map_add_property_fab')), findsOneWidget);
    expect(find.byIcon(Icons.add_home_outlined), findsOneWidget);
  });

  testWidgets('filter sheet opens scoped to the fallback governorate', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('ar', 'YE'),
          home: YemenMapScreen(key: UniqueKey()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('الفلاتر ✓'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is DropdownMenu<String> && widget.initialSelection == 'إب',
      ),
      findsOneWidget,
    );

    // Every choice chip in the sheet uses one builder and one height, matching
    // the floating header chips so switching between them feels consistent.
    final sheetChips = find.byType(FilterChip);
    expect(sheetChips, findsWidgets);
    final sheetChipHeight = tester.getSize(sheetChips.first).height;
    for (var i = 0; i < sheetChips.evaluate().length; i++) {
      expect(tester.getSize(sheetChips.at(i)).height, sheetChipHeight);
    }
  });

  testWidgets('filter sheet localizes property type labels', (tester) async {
    final previousLocale = AppLocale.current;
    addTearDown(() => AppLocale.current = previousLocale);
    AppLocale.current = const Locale('en', 'US');

    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('en', 'US'),
          home: YemenMapScreen(key: UniqueKey()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Filters ✓'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Apartments'), findsOneWidget);
    expect(find.text('شقق سكنية'), findsNothing);
  });

  testWidgets('Arabic filter sheet never shows a raw en property type', (
    tester,
  ) async {
    final previousLocale = AppLocale.current;
    addTearDown(() => AppLocale.current = previousLocale);
    AppLocale.current = const Locale('ar', 'YE');

    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          propertyTypesProvider.overrideWith(
            (ref) async => [
              PropertyType(
                id: 'apartment',
                // Backend bug being guarded against: the Arabic column holds
                // the locale code instead of the translated name.
                nameAr: 'en',
                nameEn: 'شقق سكنية',
              ),
            ],
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ar', 'YE'),
          home: YemenMapScreen(key: UniqueKey()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('الفلاتر ✓'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('en'), findsNothing);
    expect(find.text('شقق سكنية'), findsWidgets);
  });

  testWidgets('صنعاء + بيت بوس filter shows both listings', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());
    // Force a fresh element: MaterialApp reuses a same-type home route and
    // would otherwise keep the previous test's seeded map query.
    await tester.pumpWidget(const SizedBox.shrink());

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ar', 'YE'),
          home: YemenMapScreen(
            key: UniqueKey(),
            initialListView: true,
            initialFilters: MapScreenArgs(city: 'صنعاء', district: 'بيت بوس'),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('2 عقار'), findsWidgets);
    expect(find.textContaining('بيت بوس'), findsWidgets);
  });

  testWidgets('English governorate label keeps Arabic-keyed results', (
    tester,
  ) async {
    final previousLocale = AppLocale.current;
    addTearDown(() => AppLocale.current = previousLocale);
    AppLocale.current = const Locale('en', 'US');

    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());
    await tester.pumpWidget(const SizedBox.shrink());

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en', 'US'),
          home: YemenMapScreen(
            key: UniqueKey(),
            initialListView: true,
            initialFilters: MapScreenArgs(city: 'صنعاء', district: 'بيت بوس'),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('2 properties available'), findsOneWidget);
    expect(find.text("Sana'a Governorate"), findsWidgets);
    expect(find.text('Bayt Bous'), findsWidgets);
  });

  testWidgets('resetting the filter sheet keeps free text separate from chips', (
    tester,
  ) async {
    final previousLocale = AppLocale.current;
    addTearDown(() => AppLocale.current = previousLocale);
    AppLocale.current = const Locale('en', 'US');

    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en', 'US'),
          home: YemenMapScreen(key: UniqueKey(), initialListView: true),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final searchField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.hintText ==
              'Search by governorate, neighborhood, or property name...',
    );
    expect(tester.widget<TextField>(searchField).controller!.text, isEmpty);
    expect(find.widgetWithText(Chip, 'Ibb'), findsOneWidget);

    await tester.tap(find.text('Filters ✓'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    await tester.tap(find.byTooltip('Reset'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    await tester.tap(find.text('Apply filters'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    // Reset clears the governorate chip without ever injecting its label into
    // the user-owned search field, so all Arabic-keyed listings remain visible.
    expect(tester.widget<TextField>(searchField).controller!.text, isEmpty);
    expect(find.text('Filters'), findsOneWidget);
    expect(find.text('440 properties available'), findsOneWidget);
  });

  testWidgets('removing the governorate chip leaves free text untouched', (
    tester,
  ) async {
    final previousLocale = AppLocale.current;
    addTearDown(() => AppLocale.current = previousLocale);
    AppLocale.current = const Locale('en', 'US');

    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en', 'US'),
          home: YemenMapScreen(key: UniqueKey(), initialListView: true),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final searchField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.hintText ==
              'Search by governorate, neighborhood, or property name...',
    );
    expect(tester.widget<TextField>(searchField).controller!.text, isEmpty);

    final governorateChip = find.widgetWithText(Chip, 'Ibb');
    expect(governorateChip, findsOneWidget);
    await tester.tap(
      find.descendant(
        of: governorateChip,
        matching: find.byIcon(Icons.close_rounded),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();

    expect(tester.widget<TextField>(searchField).controller!.text, isEmpty);
    expect(find.text('Filters'), findsOneWidget);
    expect(find.text('440 properties available'), findsOneWidget);
  });

  testWidgets(
    'camera animation stops when the map screen is popped mid-flight',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('ar', 'YE'),
            home: YemenMapScreen(
              key: UniqueKey(),
              initialFilters: MapScreenArgs(city: 'صنعاء', district: 'بيت بوس'),
            ),
          ),
        ),
      );

      // The initial filter triggers the fit-to-results camera animation.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Popping while that animation is still running used to leave its listener
      // calling into a disposed _PropertyMapViewState.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 800));

      expect(tester.takeException(), isNull);
    },
  );
}
