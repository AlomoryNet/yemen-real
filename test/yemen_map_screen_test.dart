import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:yemen_real_estate_portal/core/theme/app_fonts.dart';
import 'package:yemen_real_estate_portal/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yemen_real_estate_portal/config/app_config.dart';
import 'package:yemen_real_estate_portal/core/l10n/app_locale.dart';
import 'package:yemen_real_estate_portal/core/theme/app_colors.dart';
import 'package:yemen_real_estate_portal/features/map/presentation/yemen_map_screen.dart';
import 'package:yemen_real_estate_portal/models/property_type.dart';
import 'package:yemen_real_estate_portal/providers/location_provider.dart';
import 'package:yemen_real_estate_portal/providers/settings_provider.dart';
import 'package:yemen_real_estate_portal/services/supabase_service.dart';
import 'helpers/maplibre_test_stub.dart';

void main() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final cairoFont = (await rootBundle.load(
    'assets/fonts/Cairo.ttf',
  )).buffer.asByteData();
  final fontLoader = FontLoader(AppFonts.family)
    ..addFont(Future<ByteData>.value(cairoFont));
  await fontLoader.load();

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
    expect(find.text('الفلاتر'), findsOneWidget);
    expect(find.byIcon(Icons.tune), findsOneWidget);
    expect(find.text('عرض القائمة'), findsOneWidget);

    // M3 chips keep a 32dp visible container while their tap target expands to
    // 48dp. All header chips share that geometry, including the status chip.
    final countHeight = tester
        .getSize(find.byKey(const ValueKey('map_result_count_chip')))
        .height;
    expect(countHeight, lessThanOrEqualTo(48));
    expect(
      tester.getSize(find.byKey(const ValueKey('map_filter_button'))).height,
      countHeight,
    );
    final chipFinders = find.byType(Chip);
    expect(chipFinders, findsWidgets);
    for (var i = 0; i < chipFinders.evaluate().length; i++) {
      expect(tester.getSize(chipFinders.at(i)).height, countHeight);
    }

    // The restored token treatment: inactive filter/applied chips use the
    // muted surface, while the filter button and live count use primary fill
    // when filters are active.
    final filterChip = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, 'الفلاتر'),
    );
    expect(filterChip.backgroundColor, AppColors.surfaceVariant);
    expect(filterChip.selectedColor, AppColors.primaryFill);
    expect(
      tester
          .widget<Chip>(find.byKey(const ValueKey('map_result_count_chip')))
          .backgroundColor,
      AppColors.primaryFill,
    );
    final countChip = tester.widget<Chip>(
      find.byKey(const ValueKey('map_result_count_chip')),
    );
    final appliedChip = tester.widget<InputChip>(
      find.widgetWithText(InputChip, 'إب'),
    );
    expect(appliedChip.backgroundColor, AppColors.surfaceVariant);

    // Restoring colours must not change the M3 rounded-rectangle geometry.
    const expectedChipRadius = BorderRadius.all(Radius.circular(8));
    expect(filterChip.shape, isA<RoundedRectangleBorder>());
    expect(
      (filterChip.shape! as RoundedRectangleBorder).borderRadius,
      expectedChipRadius,
    );
    expect(countChip.shape, isA<RoundedRectangleBorder>());
    expect(
      (countChip.shape! as RoundedRectangleBorder).borderRadius,
      expectedChipRadius,
    );
    expect(appliedChip.shape, isA<RoundedRectangleBorder>());
    expect(
      (appliedChip.shape! as RoundedRectangleBorder).borderRadius,
      expectedChipRadius,
    );

    // The locate button shares the same compact FAB container as draw/layers.
    final locateFab = tester.widget<FloatingActionButton>(
      find.descendant(
        of: find.byKey(const ValueKey('map_locate_me_fab')),
        matching: find.byType(FloatingActionButton),
      ),
    );
    final drawFab = tester.widget<FloatingActionButton>(
      find.byWidgetPredicate(
        (widget) =>
            widget is FloatingActionButton && widget.heroTag == 'map_draw_area',
      ),
    );
    expect(locateFab.backgroundColor, drawFab.backgroundColor);
    expect(locateFab.elevation, drawFab.elevation);
    // Both inherit the same M3 small-FAB shape; neither overrides it.
    expect(locateFab.shape, drawFab.shape);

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

    await tester.tap(find.byKey(const ValueKey('map_filter_button')));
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

    await tester.tap(find.byKey(const ValueKey('map_filter_button')));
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

    await tester.tap(find.byKey(const ValueKey('map_filter_button')));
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
    expect(find.widgetWithText(InputChip, 'Ibb'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('map_filter_button')));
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

    final governorateChip = find.widgetWithText(InputChip, 'Ibb');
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

  testWidgets('draw mode uses a compact bottom bar with clear exit states', (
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
          home: YemenMapScreen(key: UniqueKey()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byTooltip('Draw search area'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Draw area'), findsOneWidget);
    expect(
      find.text(
        "Touch and drag on the map to draw the area you're looking for",
      ),
      findsOneWidget,
    );
    expect(find.text('Cancel'), findsOneWidget);
    // Floating actions step aside while drawing so the bar never covers them.
    expect(find.byTooltip('My location'), findsNothing);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('map_draw_gesture'))),
    );
    await gesture.moveBy(const Offset(20, 0));
    await gesture.moveBy(const Offset(20, 20));
    await gesture.moveBy(const Offset(0, 20));
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Draw area'), findsNothing);
    final completionText = tester.widget<Text>(
      find.textContaining('Search limited to drawn area'),
    );
    expect(completionText.maxLines, isNull);

    // The applied-area confirmation uses the same restored chip palette.
    final drawnAreaFinder = find.byKey(const ValueKey('map_drawn_area_chip'));
    expect(
      tester.widget<Material>(drawnAreaFinder).color,
      AppColors.surfaceVariant,
    );
    expect(completionText.style?.color, AppColors.textPrimary);
    expect(
      tester
          .widget<Icon>(
            find.descendant(
              of: drawnAreaFinder,
              matching: find.byIcon(Icons.check_circle),
            ),
          )
          .color,
      AppColors.textPrimary,
    );

    // The confirmation chip must never grow into the floating control stack.
    final drawnChip = tester.getRect(drawnAreaFinder);
    final listToggle = tester.getRect(
      find.byKey(const ValueKey('map_list_toggle')),
    );
    expect(drawnChip.right, lessThan(listToggle.left));

    await tester.tap(find.byTooltip('Clear drawing'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('Search limited to drawn area'), findsNothing);
    expect(find.byTooltip('Draw search area'), findsOneWidget);
  });

  // At phone width the completed-area chip is anchored from the opposite side
  // to the floating controls. The old 160dp reserve let the Arabic chip's
  // clear action cross into the wider Arabic list toggle.
  for (final testLocale in [
    const Locale('en', 'US'),
    const Locale('ar', 'YE'),
  ]) {
    testWidgets(
      'draw completion clears the control stack in ${testLocale.languageCode}',
      (tester) async {
        final previousLocale = AppLocale.current;
        addTearDown(() => AppLocale.current = previousLocale);
        AppLocale.current = testLocale;

        tester.view.physicalSize = const Size(720, 1600);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        await tester.pumpWidget(const SizedBox.shrink());

        final isRtl = testLocale.languageCode == 'ar';
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: testLocale,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.15)),
                child: child!,
              ),
              home: YemenMapScreen(key: UniqueKey()),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        await tester.tap(
          find.byTooltip(isRtl ? 'رسم منطقة البحث' : 'Draw search area'),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        final gesture = await tester.startGesture(
          tester.getCenter(find.byKey(const ValueKey('map_draw_gesture'))),
        );
        await gesture.moveBy(const Offset(20, 0));
        await gesture.moveBy(const Offset(20, 20));
        await gesture.moveBy(const Offset(0, 20));
        await gesture.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        final messageFinder = find.textContaining(
          isRtl ? 'تم حصر البحث بالرسم' : 'Search limited to drawn area',
        );
        expect(messageFinder, findsOneWidget);
        final paragraph = tester.renderObject<RenderParagraph>(messageFinder);
        expect(
          paragraph.didExceedMaxLines,
          isFalse,
          reason: 'The full $testLocale message must not be ellipsized',
        );
        expect(
          paragraph.textSize.height,
          lessThanOrEqualTo(paragraph.preferredLineHeight * 6 + 1),
          reason: 'The message must stay inside a reasonable chip height',
        );

        final chipRect = tester.getRect(
          find.byKey(const ValueKey('map_drawn_area_chip')),
        );
        final toggleRect = tester.getRect(
          find.byKey(const ValueKey('map_list_toggle')),
        );
        if (isRtl) {
          expect(
            chipRect.left - toggleRect.right,
            greaterThanOrEqualTo(8),
            reason: 'Arabic chip $chipRect must clear toggle $toggleRect',
          );
        } else {
          expect(
            toggleRect.left - chipRect.right,
            greaterThanOrEqualTo(8),
            reason: 'English chip $chipRect must clear toggle $toggleRect',
          );
        }
      },
    );
  }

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
