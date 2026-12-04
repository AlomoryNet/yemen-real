class PropertyRoom {
  final String? id;
  final String propertyId;
  final String? name;

  /// 'room' or 'bathroom'. Bathrooms are stored as rooms with type=bathroom.
  final String type;
  final double? widthM;
  final double? lengthM;
  final int sortOrder;

  const PropertyRoom({
    this.id,
    this.propertyId = '',
    this.name,
    this.type = 'room',
    this.widthM,
    this.lengthM,
    this.sortOrder = 0,
  });

  bool get isBathroom => type == 'bathroom';
  bool get isRoom => type == 'room';
  bool get hasDimensions => (widthM ?? 0) > 0 && (lengthM ?? 0) > 0;
  double? get areaSqm => hasDimensions ? widthM! * lengthM! : null;

  factory PropertyRoom.fromJson(Map<String, dynamic> json) {
    return PropertyRoom(
      id: json['id'] as String?,
      propertyId: json['property_id'] as String? ?? '',
      name: json['name'] as String?,
      type: json['type'] as String? ?? 'room',
      widthM: (json['width_m'] as num?)?.toDouble(),
      lengthM: (json['length_m'] as num?)?.toDouble(),
      sortOrder: json['sort_order'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson({String? propertyIdOverride}) {
    return {
      if (id != null) 'id': id,
      'property_id': propertyIdOverride ?? propertyId,
      'name': name,
      'type': type,
      'width_m': widthM,
      'length_m': lengthM,
      'sort_order': sortOrder,
    };
  }

  PropertyRoom copyWith({
    String? id,
    String? propertyId,
    String? name,
    String? type,
    double? widthM,
    double? lengthM,
    int? sortOrder,
    bool clearName = false,
    bool clearWidth = false,
    bool clearLength = false,
  }) {
    return PropertyRoom(
      id: id ?? this.id,
      propertyId: propertyId ?? this.propertyId,
      name: clearName ? null : (name ?? this.name),
      type: type ?? this.type,
      widthM: clearWidth ? null : (widthM ?? this.widthM),
      lengthM: clearLength ? null : (lengthM ?? this.lengthM),
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}
