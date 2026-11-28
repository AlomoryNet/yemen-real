import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../services/supabase_service.dart';
import 'admin_provider.dart';
import 'auth_provider.dart';
import 'favorites_provider.dart';
import 'home_nearby_properties_provider.dart';
import 'location_provider.dart';
import 'notification_provider.dart';
import 'property_provider.dart';
import 'rental_request_provider.dart';
import 'saved_search_provider.dart';
import 'settings_provider.dart';

/// Remembers the value last applied to [AppConfig]. Kept outside Riverpod so
/// applying a change never has to write to another provider during a build.
final _appliedDemoMode = _AppliedDemoMode();

class _AppliedDemoMode {
  bool? value;
}

void resetDemoModeSyncForTesting() {
  _appliedDemoMode.value = null;
}

/// Bridges the persisted Settings toggle to the data layer.
///
/// Repositories read [AppConfig.isDemoMode] directly, so this provider is the
/// single place that flips that static value, seeds (or clears) the in-memory
/// demo stores and invalidates cached results that may hold demo data. Both
/// the sign-out and the invalidation run in a microtask: Riverpod forbids
/// creating/invalidating other providers while this provider is building.
final demoModeSyncProvider = Provider<void>((ref) {
  final enabled = ref.watch(settingsProvider.select((s) => s.showDemoData));

  Future<void>.microtask(() {
    _applyDemoMode(ref, enabled);
  });
});

void _applyDemoMode(Ref ref, bool enabled) {
  final applied = _appliedDemoMode.value;
  if (applied == enabled) return;

  // Sign out in whichever mode is active before the static flag is flipped,
  // so a real session is not left behind in demo mode and a demo session is
  // not mistaken for a real one when switching back.
  if (applied != null || enabled) {
    unawaited(ref.read(authProvider.notifier).signOut());
  }

  AppConfig.setRuntimeDemoMode(enabled ? true : null);
  if (enabled) {
    SupabaseService.ensureDemoData();
  } else {
    SupabaseService.clearDemoSession();
  }

  // Only lazy FutureProviders are invalidated here. Invalidating the eager
  // admin paginators would instantiate them just to mark them dirty, and their
  // first-page requests could finish after the container was disposed.
  for (final provider in <ProviderOrFamily>[
    featuredPropertiesProvider,
    propertiesForSaleProvider,
    propertiesForRentProvider,
    featuredCountProvider,
    propertiesForSaleCountProvider,
    propertiesForRentCountProvider,
    pendingPropertiesProvider,
    allMapPropertiesProvider,
    searchPropertiesProvider,
    propertyDetailProvider,
    userPropertiesProvider,
    nearbyPropertiesProvider,
    favoritesProvider,
    userRentalRequestsProvider,
    allRentalRequestsProvider,
    savedSearchesProvider,
    notificationsProvider,
    unreadNotificationsCountProvider,
    propertyTypesProvider,
    locationsProvider,
    adminStatsProvider,
    allUsersProvider,
    adminCommissionsProvider,
    adminReportsProvider,
  ]) {
    ref.invalidate(provider);
  }

  _appliedDemoMode.value = enabled;
}
