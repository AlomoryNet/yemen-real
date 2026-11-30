import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yemen_real_estate_portal/core/constants/app_constants.dart';
import 'package:yemen_real_estate_portal/core/l10n/app_locale.dart';
import 'package:yemen_real_estate_portal/core/theme/app_colors.dart';
import 'package:yemen_real_estate_portal/l10n/app_localizations.dart';
import 'package:yemen_real_estate_portal/shared/widgets/property_filter_sheet.dart';

void main() {
  setUp(() {
    AppColors.isDark = false;
    AppLocale.current = const Locale('en', 'US');
  });
  tearDown(() => AppLocale.current = const Locale('ar', 'YE'));

  Future<void> pumpSheet(
    WidgetTester tester, {
    required PropertyFilterSelection initial,
    Future<void> Function(PropertyFilterSelection)? onSave,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en', 'US'),
        home: Scaffold(
          body: SingleChildScrollView(
            child: PropertyFilterSheet(
              initial: initial,
              showAdvancedFilters: true,
              onSave: onSave,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('Reset clears advanced filters and the GPS switch', (
    tester,
  ) async {
    await pumpSheet(
      tester,
      initial: const PropertyFilterSelection(
        dealType: AppConstants.dealSale,
        typeId: 'apartment',
        governorate: 'صنعاء',
        district: 'بيت بوس',
        minPrice: 1000,
        maxPrice: 2000,
        minBedrooms: 3,
        onlyExactCoordinates: true,
      ),
    );

    TextField priceField(String label) => tester.widget<TextField>(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      ),
    );

    final minController = priceField('Minimum').controller!;
    final maxController = priceField('Maximum').controller!;
    expect(minController.text, '1000');
    expect(maxController.text, '2000');
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(find.byIcon(Icons.restart_alt_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.restart_alt_rounded));
    await tester.pump();

    expect(minController.text, isEmpty);
    expect(maxController.text, isEmpty);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  testWidgets('Save search passes the current selection to the callback', (
    tester,
  ) async {
    PropertyFilterSelection? captured;
    await pumpSheet(
      tester,
      initial: const PropertyFilterSelection(),
      onSave: (selection) async => captured = selection,
    );

    final sheetScrollable = find
        .descendant(
          of: find.byType(PropertyFilterSheet),
          matching: find.byType(Scrollable),
        )
        .first;

    await tester.tap(find.widgetWithText(FilterChip, 'Apartments'));
    await tester.scrollUntilVisible(
      find.widgetWithText(FilterChip, '3+'),
      240,
      scrollable: sheetScrollable,
    );
    await tester.tap(find.widgetWithText(FilterChip, '3+'));

    final minPrice = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == 'Minimum',
    );
    await tester.enterText(minPrice, '50000');
    await tester.scrollUntilVisible(
      find.widgetWithText(OutlinedButton, 'Save search'),
      240,
      scrollable: sheetScrollable,
    );
    await tester.tap(find.widgetWithText(OutlinedButton, 'Save search'));
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.typeId, 'apartment');
    expect(captured!.minBedrooms, 3);
    expect(captured!.minPrice, 50000);
  });

  testWidgets('changing governorate resets the district hint', (tester) async {
    await pumpSheet(
      tester,
      initial: const PropertyFilterSelection(
        governorate: 'إب',
        district: 'بيت بوس',
      ),
    );

    final governorateMenu = find.byWidgetPredicate(
      (widget) =>
          widget is DropdownMenu<String> &&
          widget.label is Text &&
          (widget.label! as Text).data == 'Governorate',
    );
    await tester.ensureVisible(governorateMenu);
    await tester.tap(
      find.descendant(
        of: governorateMenu,
        matching: find.byIcon(Icons.arrow_drop_down),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hodeidah').last);
    await tester.pumpAndSettle();

    expect(find.text('Bayt Bous'), findsNothing);
    final district = tester.widget<DropdownMenu<String>>(
      find.byWidgetPredicate(
        (widget) =>
            widget is DropdownMenu<String> &&
            widget.hintText == 'All districts in Hodeidah',
      ),
    );
    expect(district.initialSelection, isNull);
  });
}
