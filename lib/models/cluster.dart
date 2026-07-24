class Clusters {
  final String id;
  final String kitchenId;
  final double latitude; // center = first user's location
  final double longitude;
  final String? addressId;
  final String status; // 'forming' | 'active' (active once threshold met)
  final DateTime createdAt;

  Clusters({
    required this.id,
    required this.kitchenId,
    required this.latitude,
    required this.longitude,
    this.addressId,
    required this.status,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id.isNotEmpty) 'id': id,
      'kitchen_id': kitchenId,
      'latitude': latitude,
      'longitude': longitude,
      'address_id': addressId,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Clusters.fromMap(Map<String, dynamic> map) {
    return Clusters(
      id: map['id']?.toString() ?? '',
      kitchenId: map['kitchen_id']?.toString() ?? '',
      latitude: _toDouble(map['latitude']),
      longitude: _toDouble(map['longitude']),
      addressId: map['address_id']?.toString(),
      status: map['status']?.toString() ?? 'forming',
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
    );
  }

  static double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }
}