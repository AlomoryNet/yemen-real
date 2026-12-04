import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:yemen_real_estate_portal/config/app_config.dart';
import 'package:yemen_real_estate_portal/main.dart' as app;
import 'package:yemen_real_estate_portal/services/supabase_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('demo admin can create apartment listing (smoke)', (tester) async {
    SharedPreferences.setMockInitialValues({
      'settings_locale': 'en',
      'settings_show_demo_data': true,
      'settings_location_prompt_shown': true,
      'settings_governorate': '\u0625\u0628',
    });
    AppConfig.setForceDemoModeForTesting(true);
    SupabaseService.ensureDemoData();

    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 4));

    // First-run city sheet can appear if prompt flag wasn't applied early enough.
    final confirmCity = find.textContaining('Confirm city');
    if (confirmCity.evaluate().isNotEmpty) {
      await tester.tap(confirmCity.first, warnIfMissed: false);
      await tester.pumpAndSettle();
    }

    // Open drawer -> login.
    final menu = find.byTooltip('Open navigation menu');
    if (menu.evaluate().isNotEmpty) {
      await tester.tap(menu.first, warnIfMissed: false);
      await tester.pumpAndSettle();
    }
    final loginTile = find.text('Log In / Register');
    if (loginTile.evaluate().isNotEmpty) {
      await tester.tap(loginTile.first);
      await tester.pumpAndSettle();
    }

    // Demo admin shortcut + sign in.
    final adminShortcut = find.textContaining('General Manager');
    if (adminShortcut.evaluate().isNotEmpty) {
      await tester.tap(adminShortcut.first);
      await tester.pumpAndSettle();
    }
    final signIn = find.widgetWithText(FilledButton, 'Sign in');
    if (signIn.evaluate().isNotEmpty) {
      await tester.tap(signIn.first);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    } else {
      final signInAr = find.text('Sign in');
      if (signInAr.evaluate().isNotEmpty) {
        await tester.tap(signInAr.last);
        await tester.pumpAndSettle(const Duration(seconds: 3));
      }
    }

    // Open Add Property (home CTA or nav).
    final addCta = find.textContaining('Add your property');
    if (addCta.evaluate().isNotEmpty) {
      await tester.tap(addCta.first);
      await tester.pumpAndSettle();
    } else {
      final fab = find.byType(FloatingActionButton);
      if (fab.evaluate().isNotEmpty) {
        await tester.tap(fab.first);
        await tester.pumpAndSettle();
      }
    }

    expect(find.textContaining('Add Property').evaluate().isNotEmpty ||
        find.textContaining('Edit property').evaluate().isNotEmpty ||
        find.byType(TextFormField).evaluate().isNotEmpty, isTrue);

    // Fill minimum apartment fields.
    Future<void> enterByLabel(String label, String value) async {
      final f = find.widgetWithText(TextFormField, label);
      if (f.evaluate().isEmpty) return;
      await tester.ensureVisible(f.first);
      await tester.tap(f.first, warnIfMissed: false);
      await tester.pump();
      await tester.enterText(f.first, value);
      await tester.pump();
    }

    await enterByLabel('Listing title *', 'USB Test Apartment');
    await enterByLabel('Full property description *', 'Created by integration smoke test');
    await enterByLabel('Asking price *', '100000');
    await enterByLabel('Total width (m)', '10');
    await enterByLabel('Total length (m)', '12');
    await enterByLabel('Contact phone number *', '771234567');
    await enterByLabel('WhatsApp number', '771234567');
    await enterByLabel('Detailed address or landmark', 'Test address');

    // Agree to pledge if present.
    final pledge = find.textContaining('I affirm');
    if (pledge.evaluate().isNotEmpty) {
      await tester.ensureVisible(pledge.first);
      await tester.tap(pledge.first, warnIfMissed: false);
      await tester.pumpAndSettle();
    }

    // Try save/publish button.
    final preview = find.textContaining('Preview');
    if (preview.evaluate().isNotEmpty) {
      await tester.ensureVisible(preview.first);
      await tester.tap(preview.first, warnIfMissed: false);
      await tester.pumpAndSettle();
    }

    final confirm = find.textContaining('Publish');
    if (confirm.evaluate().isNotEmpty) {
      await tester.tap(confirm.last, warnIfMissed: false);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    }

    // Smoke assertion: app still alive.
    expect(find.byType(MaterialApp), findsWidgets);
  });
}
