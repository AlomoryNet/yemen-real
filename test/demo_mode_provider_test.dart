import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yemen_real_estate_portal/config/app_config.dart';
import 'package:yemen_real_estate_portal/data/demo_properties_generator.dart';
import 'package:yemen_real_estate_portal/providers/demo_mode_provider.dart';
import 'package:yemen_real_estate_portal/providers/settings_provider.dart';
import 'package:yemen_real_estate_portal/repositories/property_repository.dart';
import 'package:yemen_real_estate_portal/services/supabase_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppConfig.setForceDemoModeForTesting(false);
    AppConfig.setRuntimeDemoMode(null);
    resetDemoModeSyncForTesting();
  });

  tearDown(() {
    AppConfig.setForceDemoModeForTesting(false);
    AppConfig.setRuntimeDemoMode(null);
    resetDemoModeSyncForTesting();
  });

  test('toggle applies and clears the runtime demo override', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(settingsProvider.notifier).loaded;

    container.read(demoModeSyncProvider);
    await Future<void>.delayed(Duration.zero);
    expect(AppConfig.runtimeDemoMode, isNull);

    await container.read(settingsProvider.notifier).setShowDemoData(true);
    container.read(demoModeSyncProvider);
    await Future<void>.delayed(Duration.zero);
    expect(AppConfig.runtimeDemoMode, true);
    expect(AppConfig.isDemoMode, isTrue);
    expect(SupabaseService.demoProperties, isNotEmpty);

    await container.read(settingsProvider.notifier).setShowDemoData(false);
    container.read(demoModeSyncProvider);
    await Future<void>.delayed(Duration.zero);
    expect(AppConfig.runtimeDemoMode, isNull);
    expect(SupabaseService.demoCurrentUser, isNull);
  });

  test(
    'detail lookup finds a generated demo id even if the mutable store is empty',
    () async {
      AppConfig.setForceDemoModeForTesting(true);
      await SupabaseService.initialize();
      final original = SupabaseService.demoProperties;
      final id = DemoPropertiesGenerator.cachedDemoProperties.first.id;
      SupabaseService.demoProperties = [];
      addTearDown(() {
        SupabaseService.demoProperties = original;
        AppConfig.setForceDemoModeForTesting(false);
      });

      final property = await PropertyRepository().getPropertyById(id);
      expect(property.id, id);
    },
  );
}
