import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yemen_real_estate_portal/core/l10n/app_locale.dart';
import 'package:yemen_real_estate_portal/core/theme/app_theme.dart';
import 'package:yemen_real_estate_portal/l10n/app_localizations.dart';
import 'package:yemen_real_estate_portal/shared/widgets/city_selection_sheet.dart';

void main() {
  setUp(() => AppLocale.current = const Locale('en', 'US'));
  tearDown(() => AppLocale.current = const Locale('ar', 'YE'));

  testWidgets('confirming returns the preselected city', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en', 'US'),
        home: const _CitySheetHarness(
          initial: CitySelection(governorate: 'إب', district: 'بيت بوس'),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Choose your city'), findsOneWidget);
    expect(find.text('Confirm city'), findsOneWidget);
    expect(find.text('Ibb'), findsWidgets);
    expect(find.text('Bayt Bous'), findsWidgets);

    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();

    expect(find.text('CitySelection(إب, بيت بوس)'), findsOneWidget);
  });

  testWidgets('changing governorate resets the district field', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en', 'US'),
        home: const _CitySheetHarness(
          initial: CitySelection(governorate: 'إب', district: 'بيت بوس'),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ibb').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hodeidah').last);
    await tester.pumpAndSettle();

    expect(find.text('All districts in Hodeidah'), findsWidgets);
    expect(find.text('Bayt Bous'), findsNothing);

    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();

    expect(find.text('CitySelection(الحديدة, )'), findsOneWidget);
  });

  testWidgets('non-dismissible city sheet has no drag affordance', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en', 'US'),
        home: const _CitySheetHarness(
          initial: CitySelection(governorate: 'إب'),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.constraints ==
                const BoxConstraints.tightFor(width: 42, height: 4),
      ),
      findsNothing,
    );
    expect(find.byTooltip('Close'), findsNothing);
  });

  testWidgets('scrim tap does not dismiss first-run city selection', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en', 'US'),
        home: const _CitySheetHarness(
          initial: CitySelection(governorate: 'إب'),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.text('Choose your city'), findsOneWidget);
  });
}

class _CitySheetHarness extends StatefulWidget {
  const _CitySheetHarness({required this.initial});

  final CitySelection initial;

  @override
  State<_CitySheetHarness> createState() => _CitySheetHarnessState();
}

class _CitySheetHarnessState extends State<_CitySheetHarness> {
  CitySelection? _result;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: () async {
                final result = await showCitySelectionSheet(
                  context: context,
                  initial: widget.initial,
                );
                setState(() => _result = result);
              },
              child: const Text('open'),
            ),
            Text(_result?.toString() ?? 'none'),
          ],
        ),
      ),
    );
  }
}
