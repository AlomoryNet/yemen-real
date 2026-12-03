class PropertyRoom {
  final String? id;
  final String propertyId;
  final String? name;
  final double widthM;
  final double lengthM;
  final bool hasBathroom;
  final int sortOrder;

  const PropertyRoom({
    this.id,
    this.propertyId = '',
    this.name,
    required this.widthM,
    required this.lengthM,
    this.hasBathroom = false,
    this.sortOrder = 0,
  });

  double get areaSqm => widthM * lengthM;

  factory PropertyRoom.fromJson(Map<String, dynamic> json) {
    return PropertyRoom(
      id: json['id'] as String?,
      propertyId: json['property_id'] as String? ?? '',
      name: json['name'] as String?,
      widthM: (json['width_m'] as num?)?.toDouble() ?? 0,
      lengthM: (json['length_m'] as num?)?.toDouble() ?? 0,
      hasBathroom: json['has_bathroom'] as bool? ?? false,
      sortOrder: json['sort_order'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson({String? propertyIdOverride}) {
    return {
      if (id != null) 'id': id,
      'property_id': propertyIdOverride ?? propertyId,
      'name': name,
      'width_m': widthM,
      'length_m': lengthM,
      'has_bathroom': hasBathroom,
      'sort_order': sortOrder,
    };
  }

  PropertyRoom copyWith({
    String? id,
    String? propertyId,
    String? name,
    double? widthM,
    double? lengthM,
    bool? hasBathroom,
    int? sortOrder,
    bool clearName = false,
  }) {
    return PropertyRoom(
      id: id ?? this.id,
      propertyId: propertyId ?? this.propertyId,
      name: clearName ? null : (name ?? this.name),
      widthM: widthM ?? this.widthM,
      lengthM: lengthM ?? this.lengthM,
      hasBathroom: hasBathroom ?? this.hasBathroom,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}
