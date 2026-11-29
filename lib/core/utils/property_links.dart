import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

import '../constants/app_identity.dart';

const String _configuredWebOrigin = String.fromEnvironment('APP_BASE_URL');

/// The platform whose links [propertyShareUrl] should generate.
///
/// App code uses [PropertyLinks.currentPlatform]; tests pass this explicitly
/// so assertions do not depend on the host running the test suite.
enum PropertyLinkPlatform { android, ios, web }

/// Builds and parses links that open a property detail page.
///
/// Android shares HTTPS App Links on [AppIdentity.webOrigin]; iOS keeps the
/// custom `yemenreal://` scheme because Universal Links need a paid Apple
/// Developer Team ID. Web shares the current HTTPS origin.
abstract final class PropertyLinks {
  /// The custom URL scheme handled by the installed app.
  static const String customScheme = 'yemenreal';

  /// The host used by custom-scheme property links.
  static const String propertyHost = 'property';

  /// The first path segment of a web property link.
  static const String webSegment = 'property';

  static PropertyLinkPlatform get currentPlatform {
    if (kIsWeb) return PropertyLinkPlatform.web;
    return defaultTargetPlatform == TargetPlatform.android
        ? PropertyLinkPlatform.android
        : PropertyLinkPlatform.ios;
  }

  /// A build-time override, or the canonical domain for this app.
  static String get defaultWebOrigin {
    final configured = _configuredWebOrigin.trim();
    if (configured.isNotEmpty) {
      final parsed = Uri.tryParse(configured);
      if (parsed != null && parsed.hasScheme && parsed.hasAuthority) {
        return configured;
      }
    }
    return AppIdentity.webOrigin;
  }
}

/// Returns the app route for the property identified by [id].
String propertyPath(String id) =>
    '/${Uri(pathSegments: [PropertyLinks.webSegment, id])}';

/// Returns the custom-scheme URI that opens [id] in the installed app.
Uri propertyAppUri(String id) => Uri(
  scheme: PropertyLinks.customScheme,
  host: PropertyLinks.propertyHost,
  pathSegments: [id],
);

/// Returns the shareable URL for the property identified by [id].
///
/// Android and web use HTTPS; iOS uses [propertyAppUri]. An explicit
/// [webOrigin] wins over the default origin, and an invalid origin still falls
/// back to the custom scheme.
String propertyShareUrl(
  String id, {
  String? webOrigin,
  PropertyLinkPlatform? platform,
}) {
  final target = platform ?? PropertyLinks.currentPlatform;
  if (target == PropertyLinkPlatform.ios) {
    return propertyAppUri(id).toString();
  }

  final origin = (webOrigin ?? PropertyLinks.defaultWebOrigin).trim();
  final parsed = Uri.tryParse(origin);
  if (parsed == null || !parsed.hasScheme || !parsed.hasAuthority) {
    return propertyAppUri(id).toString();
  }
  return parsed
      .replace(
        pathSegments: [PropertyLinks.webSegment, id],
        query: null,
        fragment: null,
      )
      .toString();
}

/// Extracts a property id from an incoming app or web link.
///
/// HTTPS/HTTP links are accepted only when their host is the canonical
/// [AppIdentity.webHost], the build-time `APP_BASE_URL`, or one of
/// [allowedWebHosts]. This prevents an arbitrary web page from launching this
/// app just because it uses `/property/<id>`. The custom `yemenreal://` scheme
/// remains unrestricted because only this app registers it.
String? propertyIdFromLink(Uri uri, {Set<String>? allowedWebHosts}) {
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  final scheme = uri.scheme.toLowerCase();
  final isCustomScheme = scheme == PropertyLinks.customScheme;
  final host = uri.host.toLowerCase();

  if (isCustomScheme &&
      host == PropertyLinks.propertyHost &&
      segments.isNotEmpty) {
    return _decodeSegment(segments.first);
  }

  final isWebScheme = scheme == 'https' || scheme == 'http';
  if (segments.length >= 2 &&
      segments.first == PropertyLinks.webSegment &&
      (isCustomScheme ||
          (isWebScheme && _isAllowedWebHost(host, allowedWebHosts)))) {
    return _decodeSegment(segments[1]);
  }

  if (isCustomScheme && host == PropertyLinks.propertyHost) {
    return _decodeSegment(uri.queryParameters['id']);
  }

  return null;
}

bool _isAllowedWebHost(String host, Set<String>? allowedWebHosts) {
  final normalizedHost = host.toLowerCase();
  if (allowedWebHosts != null && allowedWebHosts.isNotEmpty) {
    return allowedWebHosts.any(
      (allowed) => allowed.toLowerCase() == normalizedHost,
    );
  }
  if (normalizedHost == AppIdentity.webHost) return true;
  final configured = Uri.tryParse(_configuredWebOrigin);
  return configured != null &&
      configured.hasAuthority &&
      configured.host.toLowerCase() == normalizedHost;
}

String? _decodeSegment(String? value) {
  if (value == null || value.isEmpty) return null;
  try {
    return Uri.decodeComponent(value);
  } catch (_) {
    return value;
  }
}
