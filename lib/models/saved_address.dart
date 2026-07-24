class SavedAddress {
  final String id;
  final String userId;

  final String label;

  final String name;
  final String mobileNumber;

  final String fullAddress;

  final String street;
  final String area;
  final String city;
  final String state;
  final String postalCode;

  final String flatNo;
  final String buildingName;
  final String landmark;

  final String deliveryInstructions;

  final double latitude;
  final double longitude;

  final bool isDefault;

  SavedAddress({
    required this.id,
    required this.userId,
    required this.label,
    required this.name,
    required this.mobileNumber,
    required this.fullAddress,
    required this.street,
    required this.area,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.flatNo,
    required this.buildingName,
    required this.landmark,
    required this.deliveryInstructions,
    required this.latitude,
    required this.longitude,
    required this.isDefault,
  });

  factory SavedAddress.fromJson(
    Map<String, dynamic> json,
  ) {
    return SavedAddress(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',

      label: json['label'] ?? 'Home',

      name: json['name'] ?? '',
      mobileNumber: json['mobile_number'] ?? '',

      fullAddress: json['full_address'] ?? '',

      street: json['street'] ?? '',
      area: json['area'] ?? '',
      city: json['city'] ?? '',
      state: json['state'] ?? '',
      postalCode: json['postal_code'] ?? '',

      flatNo: json['flat_no'] ?? '',
      buildingName: json['building_name'] ?? '',
      landmark: json['landmark'] ?? '',

      deliveryInstructions:
          json['delivery_instructions'] ?? '',

      latitude:
          (json['latitude'] as num?)?.toDouble() ??
          0,

      longitude:
          (json['longitude'] as num?)?.toDouble() ??
          0,

      isDefault:
          json['is_default'] ?? false,
    );
  }
  bool get hasCoordinates {
  return latitude != 0 &&
      longitude != 0;
}
  Map<String, dynamic> toJson({bool includeId = true}) {
    final json = <String, dynamic>{
      'user_id': userId,

      'label': label,

      'name': name,
      'mobile_number': mobileNumber,

      'full_address': fullAddress,

      'street': street,
      'area': area,
      'city': city,
      'state': state,
      'postal_code': postalCode,

      'flat_no': flatNo,
      'building_name': buildingName,
      'landmark': landmark,

      'delivery_instructions':
          deliveryInstructions,

      'latitude': latitude,
      'longitude': longitude,

      'is_default': isDefault,
    };

    if (includeId && id.isNotEmpty) {
      json['id'] = id;
    }

    return json;
  }
  SavedAddress copyWith({
  String? id,
  String? userId,
  String? label,
  String? name,
  String? mobileNumber,
  String? fullAddress,
  String? street,
  String? area,
  String? city,
  String? state,
  String? postalCode,
  String? flatNo,
  String? buildingName,
  String? landmark,
  String? deliveryInstructions,
  double? latitude,
  double? longitude,
  bool? isDefault,
}) {
  return SavedAddress(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    label: label ?? this.label,
    name: name ?? this.name,
    mobileNumber: mobileNumber ?? this.mobileNumber,
    fullAddress: fullAddress ?? this.fullAddress,
    street: street ?? this.street,
    area: area ?? this.area,
    city: city ?? this.city,
    state: state ?? this.state,
    postalCode: postalCode ?? this.postalCode,
    flatNo: flatNo ?? this.flatNo,
    buildingName: buildingName ?? this.buildingName,
    landmark: landmark ?? this.landmark,
    deliveryInstructions:
        deliveryInstructions ??
        this.deliveryInstructions,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    isDefault: isDefault ?? this.isDefault,
  );
}
}
