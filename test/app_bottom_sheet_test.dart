import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yemen_real_estate_portal/core/theme/app_colors.dart';
import 'package:yemen_real_estate_portal/core/theme/app_theme.dart';
import 'package:yemen_real_estate_portal/l10n/app_localizations.dart';
import 'package:yemen_real_estate_portal/shared/widgets/app_bottom_sheet.dart';

void main() {
  setUp(() => AppColors.isDark = false);

  testWidgets('shared sheet keeps long action labels readable at 320dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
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
        home: Scaffold(
          body: AppBottomSheet(
            title: 'Filter results',
            body: const Text('Body'),
            actions: [
              AppSheetAction(
                label: 'Save and apply changes',
                style: AppSheetActionStyle.filled,
                onPressed: () {},
              ),
              AppSheetAction(
                label: 'I want to follow my rental requests',
                style: AppSheetActionStyle.outlined,
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );

    final saveButton = find.widgetWithText(
      FilledButton,
      'Save and apply changes',
    );
    final followButton = find.widgetWithText(
      OutlinedButton,
      'I want to follow my rental requests',
    );

    expect(tester.getSize(saveButton).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(followButton).height, greaterThanOrEqualTo(48));

    for (final button in <Finder>[saveButton, followButton]) {
      final label = tester.widget<Text>(
        find.descendant(of: button, matching: find.byType(Text)),
      );
      expect(label.maxLines, 2);
      expect(label.overflow, TextOverflow.ellipsis);
    }

    expect(tester.takeException(), isNull);
  });
}
