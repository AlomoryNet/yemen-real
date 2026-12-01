import 'package:latlong2/latlong.dart';

/// Immutable result returned from the full-screen location picker.
///
/// `center` is null only when the user closed the picker without choosing
/// (cancel / back). `mode` is 'point' (exact pin) or 'area' (100m radius).
class LocationSelection {
  const LocationSelection({
    this.center,
    this.mode = 'point',
    this.radiusMeters = 0,
  });

  final LatLng? center;
  final String mode;
  final double radiusMeters;

  bool get isArea => mode == 'area' && radiusMeters > 0;
}

/// One-time seed sent into the full-screen location picker.
class LocationPickerArgs {
  const LocationPickerArgs({
    this.initialCenter,
    this.initialMode = 'point',
    this.radiusMeters = 0,
    this.initialGovernorate,
    this.initialDistrict,
  });

  final LatLng? initialCenter;
  final String initialMode;
  final double radiusMeters;
  final String? initialGovernorate;
  final String? initialDistrict;
}