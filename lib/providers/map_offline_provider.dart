import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre/maplibre.dart';

import '../services/map_offline_service.dart';

class MapOfflineState {
  const MapOfflineState({
    this.region,
    this.progress,
    this.downloading = false,
    this.error,
    this.loaded = false,
  });

  final OfflineRegion? region;
  final double? progress;
  final bool downloading;
  final String? error;
  final bool loaded;

  MapOfflineState copyWith({
    OfflineRegion? region,
    bool clearRegion = false,
    double? progress,
    bool clearProgress = false,
    bool? downloading,
    String? error,
    bool clearError = false,
    bool? loaded,
  }) {
    return MapOfflineState(
      region: clearRegion ? null : (region ?? this.region),
      progress: clearProgress ? null : (progress ?? this.progress),
      downloading: downloading ?? this.downloading,
      error: clearError ? null : (error ?? this.error),
      loaded: loaded ?? this.loaded,
    );
  }
}

class MapOfflineNotifier extends StateNotifier<MapOfflineState> {
  MapOfflineNotifier() : super(const MapOfflineState()) {
    unawaited(loadRegion());
  }

  StreamSubscription<DownloadProgress>? _subscription;

  Future<void> loadRegion() async {
    if (!MapOfflineService.isSupported) {
      state = state.copyWith(loaded: true, clearError: true);
      return;
    }
    try {
      final regions = await MapOfflineService.listRegions();
      state = state.copyWith(
        region: MapOfflineService.yemenRegion(regions),
        clearRegion: MapOfflineService.yemenRegion(regions) == null,
        loaded: true,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(error: error.toString(), loaded: true);
    }
  }

  Future<void> download() async {
    if (!MapOfflineService.isSupported || state.downloading) return;
    state = state.copyWith(
      downloading: true,
      progress: 0,
      clearError: true,
    );
    await _subscription?.cancel();
    _subscription = MapOfflineService.downloadYemen().listen(
      (progress) {
        state = state.copyWith(
          region: progress.region,
          progress: progress.progress,
          downloading: !progress.downloadCompleted,
          clearError: true,
        );
      },
      onError: (Object error) {
        state = state.copyWith(
          downloading: false,
          error: error.toString(),
        );
      },
      onDone: () {
        state = state.copyWith(downloading: false);
      },
    );
  }

  Future<void> deleteRegion() async {
    final region = state.region;
    if (region == null || state.downloading) return;
    try {
      await MapOfflineService.deleteRegion(region.id);
      // Re-read from native storage so UI reflects actual state.
      final regions = await MapOfflineService.listRegions();
      final remaining = MapOfflineService.yemenRegion(regions);
      state = state.copyWith(
        region: remaining,
        clearRegion: remaining == null,
        clearProgress: true,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(error: error.toString());
    }
  }

  @override
  void dispose() {
    // Do not cancel an active native download; the app-level provider keeps
    // tracking it. Subscription is only released when provider is disposed.
    _subscription?.cancel();
    super.dispose();
  }
}

final mapOfflineDownloadProvider =
    StateNotifierProvider<MapOfflineNotifier, MapOfflineState>(
  (ref) => MapOfflineNotifier(),
);
