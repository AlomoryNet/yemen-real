import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yemen_real_estate_portal/core/theme/app_theme.dart';
import 'package:yemen_real_estate_portal/core/theme/app_theme_scope.dart';
import 'package:yemen_real_estate_portal/providers/settings_provider.dart';

void main() {
  testWidgets('theme changes rebuild pages without dropping the route stack', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(settingsProvider.notifier).loaded;

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        ShellRoute(
          builder: (context, state, child) => AppThemeScope(child: child),
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) =>
                  const _ProbePage(label: 'home', next: '/details'),
            ),
            GoRoute(
              path: '/details',
              builder: (context, state) => const _ProbePage(label: 'details'),
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        parent: container,
        child: Consumer(
          builder: (context, ref, _) {
            final mode = ref.watch(
              settingsProvider.select((state) => state.themeMode),
            );
            return MaterialApp.router(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: mode,
              routeInformationProvider: router.routeInformationProvider,
              routeInformationParser: router.routeInformationParser,
              routerDelegate: router.routerDelegate,
            );
          },
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('push_details')));
    await tester.pumpAndSettle();
    expect(find.text('details'), findsOneWidget);

    container.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
    await tester.pumpAndSettle();

    // The route stack survives the brightness-driven page rebuild.
    expect(find.text('details'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('details'))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.byKey(const ValueKey('pop_page')));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });
}

class _ProbePage extends StatelessWidget {
  const _ProbePage({required this.label, this.next});

  final String label;
  final String? next;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            if (next != null)
              TextButton(
                key: const ValueKey('push_details'),
                onPressed: () => context.push(next!),
                child: const Text('push'),
              ),
            TextButton(
              key: const ValueKey('pop_page'),
              onPressed: () => context.pop(),
              child: const Text('pop'),
            ),
          ],
        ),
      ),
    );
  }
}
