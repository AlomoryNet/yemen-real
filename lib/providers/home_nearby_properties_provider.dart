import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' as latlong;

import '../features/home/presentation/home_nearby_calculator.dart';
import '../models/property.dart';
import '../services/device_location_service.dart';
import 'property_provider.dart';
import 'settings_provider.dart';

/// Dashboard centre. Starts at Ibb and moves once first-run location consent
/// succeeds; keeping it in a provider avoids a full `setState` rebuild.
final homeCenterProvider =
    StateProvider<latlong.LatLng>((ref) => DeviceLocationService.ibbCenter);

/// Isolated so tests can override the radius without touching SharedPreferences.
final homeSearchRadiusProvider = Provider<double>(
  (ref) => ref.watch(settingsProvider.select((state) => state.searchRadiusKm)),
);

/// Nearby listings used by the dashboard section.
///
/// Riverpod caches this value: the 440-item scan and sort only reruns when the
/// centre, radius or one of the dashboard listing feeds changes. This keeps the
/// work off `HomeScreen.build`, which previously repeated it on every rebuild.
final nearbyPropertiesProvider = Provider<List<Property>>((ref) {
  // Subscribing to the dashboard feeds invalidates the cached result after an
  // add/edit/refresh. The listing source itself comes from the repository via
  // allMapPropertiesProvider, so real mode with an empty backend shows nothing.
  ref.watch(featuredPropertiesProvider);
  ref.watch(propertiesForSaleProvider);
  ref.watch(propertiesForRentProvider);
  final allListings = ref.watch(allMapPropertiesProvider).valueOrNull;

  final center = ref.watch(homeCenterProvider);
  final radiusKm = ref.watch(homeSearchRadiusProvider);
  final listings = allListings ?? const <Property>[];

  return computeNearbyProperties(
    listings: listings,
    center: center,
    radiusKm: radiusKm,
  );
});
