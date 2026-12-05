import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import '../models/property.dart';

/// Lightweight local cache for offline-first reads.
/// Stores viewed properties and favorites as JSON maps in Hive boxes.
/// Read-only cache for now (no offline mutation queue).
class LocalCacheService {
  static const _boxName = 'app_cache';
  static const _favoritesPrefix = 'favorites_';
  static const _viewedKey = 'viewed_properties';
  static const _maxViewed = 100;

  static Box<dynamic>? _box;

  static Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox<dynamic>(_boxName);
  }

  static Box<dynamic> get _safeBox {
    final box = _box;
    if (box == null || !box.isOpen) {
      throw StateError('LocalCacheService not initialized');
    }
    return box;
  }

  static Future<void> cacheProperty(Property property) async {
    try {
      final box = _safeBox;
      final raw = box.get(_viewedKey);
      final list = _decodeList(raw);
      list.removeWhere((e) => e['id'] == property.id);
      list.insert(0, {
        ...property.toJson(),
        '_cached_at': DateTime.now().toIso8601String(),
      });
      if (list.length > _maxViewed) {
        list.removeRange(_maxViewed, list.length);
      }
      await box.put(_viewedKey, jsonEncode(list));
    } catch (e) {
      debugPrint('LocalCacheService.cacheProperty: $e');
    }
  }

  static List<Property> getViewedProperties() {
    try {
      final list = _decodeList(_safeBox.get(_viewedKey));
      return list
          .map((e) => Property.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      debugPrint('LocalCacheService.getViewedProperties: $e');
      return const [];
    }
  }

  static Property? getCachedProperty(String id) {
    try {
      final list = _decodeList(_safeBox.get(_viewedKey));
      final match = list.where((e) => e['id'] == id).toList();
      if (match.isEmpty) return null;
      return Property.fromJson(Map<String, dynamic>.from(match.first));
    } catch (_) {
      return null;
    }
  }

  static Future<void> cacheFavorites(String userId, List<Property> properties) async {
    try {
      final box = _safeBox;
      final payload = properties.map((p) => p.toJson()).toList();
      await box.put('$_favoritesPrefix$userId', jsonEncode(payload));
      // also cache individual properties for detail/offline use
      final viewed = _decodeList(box.get(_viewedKey));
      for (final p in properties) {
        viewed.removeWhere((e) => e['id'] == p.id);
        viewed.insert(0, {
          ...p.toJson(),
          '_cached_at': DateTime.now().toIso8601String(),
        });
      }
      if (viewed.length > _maxViewed) viewed.removeRange(_maxViewed, viewed.length);
      await box.put(_viewedKey, jsonEncode(viewed));
    } catch (e) {
      debugPrint('LocalCacheService.cacheFavorites: $e');
    }
  }

  static List<Property> getCachedFavorites(String userId) {
    try {
      final raw = _safeBox.get('$_favoritesPrefix$userId');
      if (raw is! String || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((e) => Property.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      debugPrint('LocalCacheService.getCachedFavorites: $e');
      return const [];
    }
  }

  static Future<void> clearUserData() async {
    try {
      final box = _safeBox;
      final keys = box.keys
          .where((k) => k.toString().startsWith(_favoritesPrefix))
          .toList();
      for (final k in keys) {
        await box.delete(k);
      }
      await box.delete(_viewedKey);
    } catch (e) {
      debugPrint('LocalCacheService.clearUserData: $e');
    }
  }

  static List<Map<String, dynamic>> _decodeList(dynamic raw) {
    if (raw is! String || raw.isEmpty) return <Map<String, dynamic>>[];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return <Map<String, dynamic>>[];
    return decoded
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }
}
