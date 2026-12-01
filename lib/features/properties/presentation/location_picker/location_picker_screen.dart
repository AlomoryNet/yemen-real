import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import 'package:yemen_real_estate_portal/core/constants/app_constants.dart';
import 'package:yemen_real_estate_portal/core/l10n/context_l10n.dart';
import 'package:yemen_real_estate_portal/core/theme/app_fonts.dart';
import 'package:yemen_real_estate_portal/models/location_selection.dart';
import 'package:yemen_real_estate_portal/providers/settings_provider.dart';
import 'package:yemen_real_estate_portal/services/device_location_service.dart';
import '../widgets/location_pin_picker.dart';

class LocationPickerScreen extends ConsumerStatefulWidget {
  const LocationPickerScreen({super.key, this.args});

  final LocationPickerArgs? args;

  @override
  ConsumerState<LocationPickerScreen> createState() =>
      _LocationPickerScreenState();
}

class _LocationPickerScreenState extends ConsumerState<LocationPickerScreen> {
  final GlobalKey<LocationPinPickerState> _pickerKey =
      GlobalKey<LocationPinPickerState>();

  late final ValueNotifier<LatLng?> _selectedPin;
  late String _locationMode;
  late double _radiusMeters;

  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  List<_SearchHit> _searchResults = const [];
  bool _resolvingInitial = true;

  @override
  void initState() {
    super.initState();
    final args = widget.args;
    _locationMode = args?.initialMode ?? 'point';
    _radiusMeters = args?.radiusMeters ?? 0;
    if (_radiusMeters == 0 && _locationMode == 'area') _radiusMeters = 100;

    // Resolve the initial centre: explicit arg → device GPS (if permitted) →
    // saved settings city → Ibb fallback. GPS wins over the saved city when
    // permission is already granted, per the "camera on the user's city" UX.
    _resolveInitial(args);
  }

  Future<void> _resolveInitial(LocationPickerArgs? args) async {
    LatLng? center = args?.initialCenter;
    String? gov = args?.initialGovernorate;

    if (center == null) {
      // 1. GPS if already permitted.
      final gps = await DeviceLocationService.currentLocationIfPermitted();
      if (gps.hasPosition && gps.position != null) {
        center = gps.position;
        gov = AppConstants.getNearestGovernorate(
          gps.position!.latitude,
          gps.position!.longitude,
        );
      } else {
        // 2. Saved settings city.
        final settings = ref.read(settingsProvider);
        final g = settings.selectedGovernorate.trim();
        if (g.isNotEmpty) {
          center = _coordsForGovernorate(g);
          gov = g;
        }
      }
    }
    center ??= DeviceLocationService.ibbCenter;
    gov ??= 'إب';

    if (!mounted) return;
    _selectedPin = ValueNotifier<LatLng?>(center);
    setState(() {
      _resolvingInitial = false;
    });
    // Keep the city controller in sync with the resolved governorate so the
    // search field placeholder and any downstream consumers stay consistent.
    _searchController.text = '';
  }

  LatLng _coordsForGovernorate(String gov) {
    final c = AppConstants.getCoordinatesForGovernorate(gov);
    return LatLng(c.$1, c.$2);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _selectedPin.dispose();
    super.dispose();
  }

  void _onModeChanged(String mode) {
    setState(() {
      _locationMode = mode;
      _radiusMeters = mode == 'area' ? 100 : 0;
    });
  }

  void _confirm() {
    final pin = _selectedPin.value;
    if (pin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.location_summary_none,
            style: AppFonts.cairo(),
          ),
        ),
      );
      return;
    }
    context.pop(
      LocationSelection(
        center: pin,
        mode: _locationMode,
        radiusMeters: _radiusMeters,
      ),
    );
  }

  void _cancel() => context.pop<LocationSelection?>(null);

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _searchResults = const [];
      });
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      final hits = _search(q);
      setState(() {
        _searchResults = hits;
      });
    });
  }

  List<_SearchHit> _search(String q) {
    final lower = q.toLowerCase();
    final results = <_SearchHit>[];
    // Governorates (22) — coordinate centres available.
    for (final gov in AppConstants.governorateCoordinates.keys) {
      final label = AppConstants.getGovernorateNameAr(gov);
      if (gov.contains(q) ||
          label.toLowerCase().contains(lower) ||
          canonicalContains(gov, q)) {
        final c = AppConstants.governorateCoordinates[gov]!;
        results.add(_SearchHit(
          title: label,
          subtitle: context.l10n.location_summary_pin == 'نقطة محددة'
              ? 'محافظة'
              : 'Governorate',
          center: LatLng(c.$1, c.$2),
          governorate: gov,
        ));
        if (results.length >= 8) return results;
      }
    }
    // Districts (103) — fall back to their governorate centre (no district
    // coordinates yet). See docs/TODO or AGENTS.md note.
    for (final entry in AppConstants.governorateDistricts.entries) {
      for (final d in entry.value) {
        final label = AppConstants.getDistrictNameAr(d);
        if (d.contains(q) || label.toLowerCase().contains(lower)) {
          final gov = entry.key;
          final c = AppConstants.governorateCoordinates[gov];
          if (c == null) continue;
          results.add(_SearchHit(
            title: label,
            subtitle: AppConstants.getGovernorateNameAr(gov),
            center: LatLng(c.$1, c.$2),
            governorate: gov,
          ));
          if (results.length >= 8) return results;
        }
      }
    }
    return results;
  }

  // Tiny helper so governorate keys stored in Arabic still match an English
  // query via the localized label.
  bool canonicalContains(String gov, String q) {
    return AppConstants.getGovernorateNameAr(gov).toLowerCase().contains(q.toLowerCase());
  }

  void _applySearchHit(_SearchHit hit) {
    _pickerKey.currentState?.moveTo(hit.center, zoom: 13);
    _searchController.text = hit.title;
    setState(() => _searchResults = const []);
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    if (_resolvingInitial) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.l10n.location_picker_title,
          style: AppFonts.cairo(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: context.l10n.location_picker_cancel,
          onPressed: _cancel,
        ),
        actions: [
          TextButton(
            onPressed: _cancel,
            child: Text(
              context.l10n.location_picker_cancel,
              style: AppFonts.cairo(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: SearchBar(
                controller: _searchController,
                hintText: context.l10n.location_picker_search_hint,
                leading: const Icon(Icons.search_rounded),
                trailing: [
                  if (_searchController.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    ),
                ],
                onChanged: _onSearchChanged,
                elevation: WidgetStateProperty.all(0),
                backgroundColor:
                    WidgetStateProperty.all(colors.surfaceContainerHighest),
              ),
            ),
            if (_searchResults.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Material(
                  elevation: 2,
                  borderRadius: BorderRadius.circular(12),
                  color: colors.surface,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _searchResults.length,
                      itemBuilder: (context, i) {
                        final hit = _searchResults[i];
                        return ListTile(
                          leading: const Icon(Icons.place_outlined),
                          title: Text(hit.title,
                              style: AppFonts.cairo(fontWeight: FontWeight.w600)),
                          subtitle: Text(hit.subtitle,
                              style: AppFonts.cairo(
                                  fontSize: 12, color: colors.onSurfaceVariant)),
                          onTap: () => _applySearchHit(hit),
                        );
                      },
                    ),
                  ),
                ),
              ),
            // Full-screen map area. The `Expanded` gives `LocationPinPicker`
            // (height: null) tight bounded constraints; its inner Column uses
            // flex to fill the remaining space. Without the `Expanded`, a
            // flex child nested in another Column receives unbounded height.
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: LocationPinPicker(
                  key: _pickerKey,
                  selectedPin: _selectedPin,
                  initialCenter: _selectedPin.value ?? DeviceLocationService.ibbCenter,
                  initialLocationMode: _locationMode,
                  onPinCommitted: (_) {},
                  onModeChanged: _onModeChanged,
                  height: null,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _cancel,
                      child: Text(context.l10n.location_picker_cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _confirm,
                      icon: const Icon(Icons.check_rounded),
                      label: Text(context.l10n.location_picker_confirm),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchHit {
  const _SearchHit({
    required this.title,
    required this.subtitle,
    required this.center,
    required this.governorate,
  });
  final String title;
  final String subtitle;
  final LatLng center;
  final String governorate;
}