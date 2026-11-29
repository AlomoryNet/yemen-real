import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yemen_real_estate_portal/config/app_config.dart';
import 'package:yemen_real_estate_portal/core/constants/app_constants.dart';
import 'package:yemen_real_estate_portal/core/theme/app_colors.dart';
import 'package:yemen_real_estate_portal/l10n/app_localizations.dart';
import 'package:yemen_real_estate_portal/models/property.dart';
import 'package:yemen_real_estate_portal/services/supabase_service.dart';
import 'package:yemen_real_estate_portal/shared/widgets/property/favorite_button.dart';
import 'package:yemen_real_estate_portal/shared/widgets/property_card.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AppConfig.setForceDemoModeForTesting(true);
    AppColors.isDark = false;
    await SupabaseService.initialize();
  });

  tearDownAll(() => AppConfig.setForceDemoModeForTesting(false));

  Property demoProperty() => Property(
    id: 'layout-property',
    ownerId: 'owner',
    title: 'Layout test property',
    description: 'Test description',
    dealType: AppConstants.dealSale,
    propertyTypeId: 'apartment',
    city: 'صنعاء',
    district: 'بيت بوس',
    price: 1000000,
    areaSqm: 120,
    contactPhone: '+967770000000',
    isFeatured: false,
    createdAt: DateTime(2026),
  );

  Future<void> pumpCard(
    WidgetTester tester,
    PropertyCardLayout layout, {
    List<Widget>? actions,
    Widget? secondaryAction,
    Widget? footer,
    Widget? priceCaption,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en', 'US'),
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: 400,
                child: PropertyCard(
                  property: demoProperty(),
                  layout: layout,
                  onTap: () {},
                  actions: actions,
                  secondaryAction: secondaryAction,
                  footer: footer,
                  priceCaption: priceCaption,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('every PropertyCard layout renders the shared title and price', (
    tester,
  ) async {
    for (final layout in PropertyCardLayout.values) {
      await pumpCard(tester, layout);

      expect(
        find.text('Layout test property'),
        findsOneWidget,
        reason: '$layout',
      );
      expect(find.textContaining('1,000,000'), findsWidgets, reason: '$layout');
    }
  });

  testWidgets('favorite visibility follows the layout default', (tester) async {
    await pumpCard(tester, PropertyCardLayout.grid);
    expect(find.byType(FavoriteButton), findsOneWidget);

    await pumpCard(tester, PropertyCardLayout.row);
    expect(find.byType(FavoriteButton), findsNothing);

    await pumpCard(tester, PropertyCardLayout.overlay);
    expect(find.byType(FavoriteButton), findsOneWidget);

    await pumpCard(tester, PropertyCardLayout.management);
    expect(find.byType(FavoriteButton), findsNothing);
    expect(
      find.text(
        AppConstants.getPropertyStatusNameAr(AppConstants.statusPublished),
      ),
      findsOneWidget,
    );
  });

  testWidgets('overlay slots render actions, footer and price caption', (
    tester,
  ) async {
    await pumpCard(
      tester,
      PropertyCardLayout.overlay,
      actions: const [SizedBox(key: Key('call'), width: 24, height: 24)],
      secondaryAction: const Text('secondary action'),
      footer: const Text('card footer'),
      priceCaption: const Text('price caption'),
    );

    expect(find.byKey(const Key('call')), findsOneWidget);
    expect(find.text('secondary action'), findsOneWidget);
    expect(find.text('card footer'), findsOneWidget);
    expect(find.text('price caption'), findsOneWidget);
  });
}
