import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/app_feedback.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/map_offline_provider.dart';
import '../../services/map_offline_service.dart';

/// Settings control for the MapLibre offline pack.
///
/// Download state is owned by [mapOfflineDownloadProvider] so it continues
/// when the user leaves Settings (app stays running). On restart, existing
/// downloaded regions are detected.
class MapCacheTile extends ConsumerStatefulWidget {
  const MapCacheTile({super.key});

  @override
  ConsumerState<MapCacheTile> createState() => _MapCacheTileState();
}

class _MapCacheTileState extends ConsumerState<MapCacheTile> {
  bool _wasDownloading = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(mapOfflineDownloadProvider);
    final notifier = ref.read(mapOfflineDownloadProvider.notifier);
    final supported = MapOfflineService.isSupported;

    if (_wasDownloading && !state.downloading && state.error == null && state.region != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showOptionalFeedback(
          context,
          ref,
          l10n.set_offline_map_downloaded,
          backgroundColor: AppColors.primary,
        );
      });
    }
    _wasDownloading = state.downloading;

    final status = !supported
        ? l10n.set_offline_map_unsupported
        : state.error != null
        ? state.error!
        : state.downloading
        ? state.progress == null
            ? l10n.set_offline_map_downloading
            : '${l10n.set_offline_map_downloading} ${(state.progress! * 100).round()}%'
        : state.region != null
        ? l10n.set_offline_map_downloaded
        : l10n.set_offline_map_hint;

    return Card(
      child: ListTile(
        leading: Icon(Icons.download_for_offline_outlined,
            color: AppColors.primaryInk),
        title: Text(
          l10n.set_offline_map_title,
          style: AppFonts.cairo(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 4),
            Text(l10n.set_offline_map_hint, style: AppFonts.cairo(fontSize: 11)),
            if (state.downloading && supported)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(
                  value: state.progress,
                  minHeight: 4,
                  backgroundColor: AppColors.divider,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
            const SizedBox(height: 4),
            Text(
              status,
              style: AppFonts.cairo(
                fontSize: 11.5,
                color: state.error == null ? AppColors.textSecondary : AppColors.error,
              ),
            ),
          ],
        ),
        isThreeLine: true,
        trailing: !supported
            ? null
            : state.downloading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : TextButton(
                onPressed: state.region == null ? notifier.download : notifier.deleteRegion,
                child: Text(
                  state.region == null
                      ? l10n.set_offline_map_download
                      : l10n.set_offline_map_delete,
                  style: AppFonts.cairo(fontWeight: FontWeight.bold),
                ),
              ),
      ),
    );
  }
}
