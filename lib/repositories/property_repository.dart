import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_config.dart';
import '../core/constants/app_constants.dart';
import '../data/demo_properties_generator.dart';
import '../core/exceptions/app_exception.dart';
import '../models/property.dart';
import '../models/property_image.dart';
import '../models/property_type.dart';
import '../models/user_property_stats.dart';
import '../services/supabase_service.dart';
import '../core/l10n/app_strings.dart';

class PropertyRepository {
  final SupabaseClient? _client = SupabaseService.client;

  /// Fetch properties with multi-criteria filtering, sorting, and pagination
  Future<List<Property>> getProperties({
    String? dealType,
    String? propertyTypeId,
    String? city,
    String? searchQuery,
    double? minPrice,
    double? maxPrice,
    double? minArea,
    double? maxArea,
    int? bedrooms,
    String sortBy = 'newest', // newest, price_asc, price_desc
    int limit = 20,
    int offset = 0,
    bool onlyFeatured = false,
  }) async {
    if (AppConfig.isDemoMode || _client == null) {
      var list = List<Property>.from(SupabaseService.demoProperties);

      // Status check (only published for public)
      list = list
          .where((p) => p.status == AppConstants.statusPublished)
          .toList();

      if (onlyFeatured) {
        list = list.where((p) => p.isFeatured).toList();
      }
      if (dealType != null && dealType.isNotEmpty) {
        list = list.where((p) => p.dealType == dealType).toList();
      }
      if (propertyTypeId != null && propertyTypeId.isNotEmpty) {
        list = list.where((p) => p.propertyTypeId == propertyTypeId).toList();
      }
      if (city != null && city.isNotEmpty) {
        list = list
            .where((p) => p.city.contains(city) || p.district.contains(city))
            .toList();
      }
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        list = list
            .where(
              (p) =>
                  p.title.toLowerCase().contains(q) ||
                  p.description.toLowerCase().contains(q) ||
                  p.district.toLowerCase().contains(q),
            )
            .toList();
      }
      if (minPrice != null) {
        list = list.where((p) => p.price >= minPrice).toList();
      }
      if (maxPrice != null) {
        list = list.where((p) => p.price <= maxPrice).toList();
      }
      if (minArea != null) {
        list = list.where((p) => (p.displayAreaSqm ?? 0) >= minArea).toList();
      }
      if (maxArea != null) {
        list = list
            .where((p) => (p.displayAreaSqm ?? double.infinity) <= maxArea)
            .toList();
      }
      if (bedrooms != null && bedrooms > 0) {
        list = list.where((p) => p.bedrooms >= bedrooms).toList();
      }

      // Sort
      if (sortBy == 'price_asc') {
        list.sort((a, b) => a.price.compareTo(b.price));
      } else if (sortBy == 'price_desc') {
        list.sort((a, b) => b.price.compareTo(a.price));
      } else {
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }

      final start = offset < list.length ? offset : list.length;
      final end = (start + limit) < list.length ? (start + limit) : list.length;
      return list.sublist(start, end);
    }

    try {
      var query = _client.from('properties').select('''
            *,
            property_images (*),
            property_rooms (*),
            property_types (*),
            profiles (*)
          ''');

      query = query.eq('status', AppConstants.statusPublished);

      if (onlyFeatured) {
        query = query.eq('is_featured', true);
      }
      if (dealType != null && dealType.isNotEmpty) {
        query = query.eq('deal_type', dealType);
      }
      if (propertyTypeId != null && propertyTypeId.isNotEmpty) {
        query = query.eq('property_type_id', propertyTypeId);
      }
      if (city != null && city.isNotEmpty) {
        query = query.ilike('city', '%$city%');
      }
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        query = query.or(
          'title.ilike.%$searchQuery%,description.ilike.%$searchQuery%,district.ilike.%$searchQuery%',
        );
      }
      if (minPrice != null) {
        query = query.gte('price', minPrice);
      }
      if (maxPrice != null) {
        query = query.lte('price', maxPrice);
      }
      if (minArea != null) {
        query = query.gte('area_sqm', minArea);
      }
      if (maxArea != null) {
        query = query.lte('area_sqm', maxArea);
      }
      if (bedrooms != null && bedrooms > 0) {
        query = query.gte('bedrooms', bedrooms);
      }

      // Sort & Range
      PostgrestTransformBuilder<PostgrestList> transformQuery;
      if (sortBy == 'price_asc') {
        transformQuery = query.order('price', ascending: true);
      } else if (sortBy == 'price_desc') {
        transformQuery = query.order('price', ascending: false);
      } else {
        transformQuery = query.order('created_at', ascending: false);
      }

      final data = await transformQuery.range(offset, offset + limit - 1);
      return data.map((item) => Property.fromJson(item)).toList();
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  /// Lightweight published-property count for dashboard section headers.
  ///
  /// The dashboard previews are intentionally capped at 10 items, so using
  /// their list length as the section count made "View all" appear to disagree
  /// with the map (10 previews vs 88 featured listings). A count query avoids
  /// downloading the full list just to show the real total.
  Future<int> getPropertyCount({
    String? dealType,
    bool onlyFeatured = false,
  }) async {
    if (AppConfig.isDemoMode || _client == null) {
      var list = SupabaseService.demoProperties
          .where((p) => p.status == AppConstants.statusPublished)
          .toList();
      if (onlyFeatured) {
        list = list.where((p) => p.isFeatured).toList();
      }
      if (dealType != null && dealType.isNotEmpty) {
        list = list.where((p) => p.dealType == dealType).toList();
      }
      return list.length;
    }

    try {
      var query = _client
          .from('properties')
          .count()
          .eq('status', AppConstants.statusPublished);
      if (onlyFeatured) {
        query = query.eq('is_featured', true);
      }
      if (dealType != null && dealType.isNotEmpty) {
        query = query.eq('deal_type', dealType);
      }
      return await query;
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  /// Get property details by ID
  Future<Property> getPropertyById(String id) async {
    if (AppConfig.isDemoMode || _client == null) {
      // Cards rendered from either demo source must open in demo mode, even if
      // the mutable demo store has not been seeded yet.
      final sources = <List<Property>>[
        SupabaseService.demoProperties,
        DemoPropertiesGenerator.cachedDemoProperties,
      ];
      for (final source in sources) {
        for (final prop in source) {
          if (prop.id == id) return prop;
        }
      }
      throw AppException(tr.sys_property_not_found);
    }

    try {
      final data = await _client
          .from('properties')
          .select('''
            *,
            property_images (*),
            property_rooms (*),
            property_types (*),
            profiles (*)
          ''')
          .eq('id', id)
          .single();

      // Increment view count in background
      _client
          .rpc('increment_property_views', params: {'prop_id': id})
          .catchError((_) {});

      return Property.fromJson(data);
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  /// Create new property (Self review flow)
  Future<Property> createProperty({
    required Property property,
    required List<String> imageUrls,
  }) async {
    if (AppConfig.isDemoMode || _client == null) {
      final newId = 'prop-${DateTime.now().millisecondsSinceEpoch}';
      final images = imageUrls.asMap().entries.map((entry) {
        return PropertyImage(
          id: 'img-${entry.key}-${DateTime.now().millisecondsSinceEpoch}',
          propertyId: newId,
          imageUrl: entry.value,
          isPrimary: entry.key == 0,
          sortOrder: entry.key,
        );
      }).toList();

      final created = Property(
        id: newId,
        ownerId: property.ownerId,
        title: property.title,
        description: property.description,
        dealType: property.dealType,
        propertyTypeId: property.propertyTypeId,
        locationId: property.locationId,
        city: property.city,
        district: property.district,
        addressDetails: property.addressDetails,
        latitude: property.latitude,
        longitude: property.longitude,
        locationType: property.locationType,
        radiusMeters: property.radiusMeters,
        price: property.price,
        currency: property.currency,
        areaSqm: property.areaSqm,
        bedrooms: property.bedrooms,
        bathrooms: property.bathrooms,
        numberOfLevels: property.numberOfLevels,
        totalWidth: property.totalWidth,
        totalLength: property.totalLength,
        commissionRate: property.commissionRate,
        contactPhone: property.contactPhone,
        contactWhatsapp: property.contactWhatsapp,
        status: property.status,
        publishingMode: 'self_review',
        isFeatured: false,
        viewsCount: 0,
        hasOwnershipPledge: true,
        createdAt: DateTime.now(),
        images: images,
        rooms: property.rooms
            .asMap()
            .entries
            .map(
              (e) => e.value.copyWith(
                id: 'room-${e.key}-$newId',
                propertyId: newId,
                sortOrder: e.key,
              ),
            )
            .toList(),
        propertyType: SupabaseService.demoPropertyTypes.firstWhere(
          (t) => t.id == property.propertyTypeId,
          orElse: () => PropertyType(
            id: property.propertyTypeId,
            nameAr: 'عقار',
            nameEn: 'Property',
          ),
        ),
      );

      SupabaseService.demoProperties.insert(0, created);
      return created;
    }

    try {
      final propertyData = property.toJson();
      propertyData.remove('id'); // let PostgreSQL generate UUID
      // Remove nested objects that don't belong in the properties table
      propertyData.remove('property_images');
      propertyData.remove('property_rooms');
      propertyData.remove('property_types');
      propertyData.remove('profiles');

      final inserted = await _client
          .from('properties')
          .insert(propertyData)
          .select()
          .single();

      final newPropertyId = inserted['id'] as String;

      // Insert images
      if (imageUrls.isNotEmpty) {
        final imageRows = imageUrls.asMap().entries.map((entry) {
          return {
            'property_id': newPropertyId,
            'image_url': entry.value,
            'is_primary': entry.key == 0,
            'sort_order': entry.key,
          };
        }).toList();

        await _client.from('property_images').insert(imageRows);
      }

      if (property.rooms.isNotEmpty) {
        final roomRows = property.rooms.asMap().entries.map((entry) {
          final room = entry.value.copyWith(sortOrder: entry.key);
          final row = room.toJson(propertyIdOverride: newPropertyId);
          row.remove('id');
          return row;
        }).toList();
        await _client.from('property_rooms').insert(roomRows);
      }

      return await getPropertyById(newPropertyId);
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  /// Update existing property
  Future<Property> updateProperty(Property property) async {
    if (AppConfig.isDemoMode || _client == null) {
      final idx = SupabaseService.demoProperties.indexWhere(
        (p) => p.id == property.id,
      );
      if (idx != -1) {
        SupabaseService.demoProperties[idx] = property;
      }
      return property;
    }

    try {
      // Build update payload — exclude id (PK), nested relations, and read-only audit fields
      final payload = {
        'owner_id': property.ownerId,
        'title': property.title,
        'description': property.description,
        'deal_type': property.dealType,
        'property_type_id': property.propertyTypeId,
        'location_id': property.locationId,
        'city': property.city,
        'district': property.district,
        'address_details': property.addressDetails,
        'latitude': property.latitude,
        'longitude': property.longitude,
        'location_type': property.locationType,
        'radius_meters': property.radiusMeters,
        'price': property.price,
        'currency': property.currency,
        'area_sqm': property.areaSqm,
        'bedrooms': property.bedrooms,
        'bathrooms': property.bathrooms,
        'number_of_levels': property.numberOfLevels,
        'total_width': property.totalWidth,
        'total_length': property.totalLength,
        'commission_rate': property.commissionRate,
        'contact_phone': property.contactPhone,
        'contact_whatsapp': property.contactWhatsapp,
        'status': property.status,
        'publishing_mode': property.publishingMode,
        'is_featured': property.isFeatured,
        'has_ownership_pledge': property.hasOwnershipPledge,
      };

      await _client.from('properties').update(payload).eq('id', property.id);

      await _client
          .from('property_rooms')
          .delete()
          .eq('property_id', property.id);
      if (property.rooms.isNotEmpty) {
        final roomRows = property.rooms.asMap().entries.map((entry) {
          final room = entry.value.copyWith(sortOrder: entry.key);
          final row = room.toJson(propertyIdOverride: property.id);
          row.remove('id');
          return row;
        }).toList();
        await _client.from('property_rooms').insert(roomRows);
      }

      return await getPropertyById(property.id);
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  /// Update status only (published, hidden, archived, pending, rejected)
  Future<void> updatePropertyStatus(String id, String newStatus) async {
    if (AppConfig.isDemoMode || _client == null) {
      final idx = SupabaseService.demoProperties.indexWhere((p) => p.id == id);
      if (idx != -1) {
        final current = SupabaseService.demoProperties[idx];
        SupabaseService.demoProperties[idx] = current.copyWith(
          status: newStatus,
        );
      }
      return;
    }

    try {
      await _client
          .from('properties')
          .update({'status': newStatus})
          .eq('id', id);
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  /// Get all properties awaiting admin approval (status = 'pending')
  Future<List<Property>> getPendingProperties() async {
    if (AppConfig.isDemoMode || _client == null) {
      return SupabaseService.demoProperties
          .where((p) => p.status == AppConstants.statusPending)
          .toList();
    }

    try {
      final data = await _client
          .from('properties')
          .select('''
            *,
            property_images (*),
            property_rooms (*),
            property_types (*),
            profiles (*)
          ''')
          .eq('status', AppConstants.statusPending)
          .order('created_at', ascending: false);

      return (data as List)
          .map((item) => Property.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  /// Approve property publishing (Exclusive to sole admin: Mohammed Al-Saqqaf)
  Future<void> approvePropertyPublishing(String id) async {
    if (AppConfig.isDemoMode || _client == null) {
      final idx = SupabaseService.demoProperties.indexWhere((p) => p.id == id);
      if (idx != -1) {
        final current = SupabaseService.demoProperties[idx];
        SupabaseService.demoProperties[idx] = current.copyWith(
          status: AppConstants.statusPublished,
          reviewedAt: DateTime.now(),
        );
      }
      return;
    }

    try {
      final currentUserId = _client.auth.currentUser?.id;
      await _client
          .from('properties')
          .update({
            'status': AppConstants.statusPublished,
            'reviewed_by': currentUserId,
            'reviewed_at': DateTime.now().toIso8601String(),
            'rejection_reason': null,
          })
          .eq('id', id);
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  /// Reject property publishing (Exclusive to sole admin: Mohammed Al-Saqqaf)
  Future<void> rejectPropertyPublishing(String id, String reason) async {
    if (AppConfig.isDemoMode || _client == null) {
      final idx = SupabaseService.demoProperties.indexWhere((p) => p.id == id);
      if (idx != -1) {
        final current = SupabaseService.demoProperties[idx];
        SupabaseService.demoProperties[idx] = current.copyWith(
          status: AppConstants.statusRejected,
          rejectionReason: reason,
          reviewedAt: DateTime.now(),
        );
      }
      return;
    }

    try {
      final currentUserId = _client.auth.currentUser?.id;
      await _client
          .from('properties')
          .update({
            'status': AppConstants.statusRejected,
            'reviewed_by': currentUserId,
            'reviewed_at': DateTime.now().toIso8601String(),
            'rejection_reason': reason,
          })
          .eq('id', id);
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  /// Delete property
  Future<void> deleteProperty(String id) async {
    if (AppConfig.isDemoMode || _client == null) {
      SupabaseService.demoProperties.removeWhere((p) => p.id == id);
      return;
    }

    try {
      await _client.from('properties').delete().eq('id', id);
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  /// Get one page of properties published by a specific user.
  ///
  /// Pagination is done here (not only in the UI) so the My Properties tab
  /// never builds a full catalog of cards at once.
  Future<List<Property>> getUserProperties(
    String userId, {
    int limit = 12,
    int offset = 0,
  }) async {
    if (AppConfig.isDemoMode || _client == null) {
      final owned = SupabaseService.demoProperties
          .where((p) => p.ownerId == userId || userId == 'demo-admin-1')
          .toList();
      final start = offset < 0
          ? 0
          : (offset > owned.length ? owned.length : offset);
      final end = (start + limit) > owned.length
          ? owned.length
          : (start + limit);
      return owned.sublist(start, end);
    }

    try {
      final data = await _client
          .from('properties')
          .select('''
            *,
            property_images (*),
            property_rooms (*),
            property_types (*)
          ''')
          .eq('owner_id', userId)
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      return (data as List)
          .map((item) => Property.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  /// Lightweight status counts for the owner's listings.
  Future<UserPropertyStats> getUserPropertyStats(String userId) async {
    if (AppConfig.isDemoMode || _client == null) {
      final owned = SupabaseService.demoProperties
          .where((p) => p.ownerId == userId || userId == 'demo-admin-1')
          .toList();
      return UserPropertyStats(
        total: owned.length,
        published: owned
            .where((p) => p.status == AppConstants.statusPublished)
            .length,
        pending: owned
            .where((p) => p.status == AppConstants.statusPending)
            .length,
        draft: owned
            .where((p) => p.status == AppConstants.statusDraft)
            .length,
      );
    }

    try {
      final data = await _client
          .from('properties')
          .select('status')
          .eq('owner_id', userId);

      final statuses = (data as List)
          .map((item) => (item as Map<String, dynamic>)['status'] as String?)
          .whereType<String>();
      var published = 0;
      var pending = 0;
      var draft = 0;
      var total = 0;
      for (final status in statuses) {
        total++;
        if (status == AppConstants.statusPublished) published++;
        if (status == AppConstants.statusPending) pending++;
        if (status == AppConstants.statusDraft) draft++;
      }
      return UserPropertyStats(
        total: total,
        published: published,
        pending: pending,
        draft: draft,
      );
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  // ===========================================================================
  // Favorites Management
  // ===========================================================================
  Future<bool> toggleFavorite(String userId, String propertyId) async {
    if (AppConfig.isDemoMode || _client == null) {
      if (SupabaseService.demoFavoriteIds.contains(propertyId)) {
        SupabaseService.demoFavoriteIds.remove(propertyId);
        return false;
      } else {
        SupabaseService.demoFavoriteIds.add(propertyId);
        return true;
      }
    }

    try {
      final existing = await _client
          .from('favorites')
          .select('id')
          .eq('user_id', userId)
          .eq('property_id', propertyId)
          .maybeSingle();

      if (existing != null) {
        await _client
            .from('favorites')
            .delete()
            .eq('user_id', userId)
            .eq('property_id', propertyId);
        return false;
      } else {
        await _client.from('favorites').insert({
          'user_id': userId,
          'property_id': propertyId,
        });
        return true;
      }
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  Future<bool> isFavorite(String userId, String propertyId) async {
    if (AppConfig.isDemoMode || _client == null) {
      return SupabaseService.demoFavoriteIds.contains(propertyId);
    }

    try {
      final data = await _client
          .from('favorites')
          .select('id')
          .eq('user_id', userId)
          .eq('property_id', propertyId)
          .maybeSingle();
      return data != null;
    } catch (_) {
      return false;
    }
  }

  Future<List<Property>> getUserFavorites(String userId) async {
    if (AppConfig.isDemoMode || _client == null) {
      return SupabaseService.demoProperties
          .where((p) => SupabaseService.demoFavoriteIds.contains(p.id))
          .toList();
    }

    try {
      final data = await _client
          .from('favorites')
          .select('''
            properties (
              *,
              property_images (*),
              property_rooms (*),
              property_types (*)
            )
          ''')
          .eq('user_id', userId);

      final list = <Property>[];
      for (final row in data as List) {
        if (row['properties'] != null) {
          list.add(
            Property.fromJson(row['properties'] as Map<String, dynamic>),
          );
        }
      }
      return list;
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }
}
