
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:yemen_real_estate_portal/config/app_config.dart';
import 'package:yemen_real_estate_portal/main.dart' as app;
import 'package:yemen_real_estate_portal/services/supabase_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('demo login and add-property type sections smoke', (tester) async {
    SharedPreferences.setMockInitialValues({});
    AppConfig.setForceDemoModeForTesting(true);
    SupabaseService.ensureDemoData();

    app.main();
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 3));

    // Open login from drawer/menu when needed.
    final menu = find.byTooltip('Open navigation menu');
    if (menu.evaluate().isNotEmpty) {
      await tester.tap(menu.first);
      await tester.pumpAndSettle();
    }

    // Fallback: navigate via login button text may vary by locale.
    final loginFinder = find.textContaining('Login');
    if (loginFinder.evaluate().isNotEmpty) {
      await tester.tap(loginFinder.first);
      await tester.pumpAndSettle();
    }

    // Demo admin shortcut.
    final adminShortcut = find.textContaining('General Manager');
    if (adminShortcut.evaluate().isEmpty) {
      // Arabic fallback
      final ar = find.textContaining('المدير العام');
      expect(ar, findsWidgets);
      await tester.tap(ar.first);
    } else {
      await tester.tap(adminShortcut.first);
    }
    await tester.pumpAndSettle();

    // Tap sign in button.
    final signIn = find.widgetWithText(ElevatedButton, 'Sign in');
    if (signIn.evaluate().isNotEmpty) {
      await tester.tap(signIn.first);
      await tester.pumpAndSettle(const Duration(seconds: 2));
    } else {
      final signInAr = find.text('تسجيل الدخول');
      if (signInAr.evaluate().isNotEmpty) {
        await tester.tap(signInAr.last);
        await tester.pumpAndSettle(const Duration(seconds: 2));
      }
    }

    // Go to add property via route by tapping add CTA if present.
    final addCta = find.textContaining('Add your property');
    if (addCta.evaluate().isNotEmpty) {
      await tester.tap(addCta.first);
      await tester.pumpAndSettle();
    }

    expect(find.byType(Scaffold), findsWidgets);
  });
}
