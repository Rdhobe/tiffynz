class Kitchen {
  final String id;
  final String name;
  final String ownerName;
  final String address;
  final double latitude;      // Add this
  final double longitude;     // Add this
  final int capacityPerDay;
  final String verificationStatus;
  final String fssaiStatus;
  final int hygieneScore;
  final int mealsPrepared;
  final double rating;
  final int issues;
  final double revenue;
  final String status;
  final String? documentUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  Kitchen({
    required this.id,
    required this.name,
    required this.ownerName,
    required this.address,
    required this.latitude,      // Add required
    required this.longitude,     // Add required
    required this.capacityPerDay,
    required this.verificationStatus,
    required this.fssaiStatus,
    required this.hygieneScore,
    required this.mealsPrepared,
    required this.rating,
    required this.issues,
    required this.revenue,
    required this.status,
    this.documentUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  String get capacityLabel => "$capacityPerDay meals/day";

  Map<String, dynamic> toMap() {
    return {
      if (id.isNotEmpty) 'id': id,
      'name': name,
      'owner_name': ownerName,
      'address': address,
      'capacity_per_day': capacityPerDay,
      'verification_status': verificationStatus,
      'fssai_status': fssaiStatus,
      'hygiene_score': hygieneScore,
      'meals_prepared': mealsPrepared,
      'rating': rating,
      'issues': issues,
      'revenue': revenue,
      'status': status,
      'document_url': documentUrl,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory Kitchen.fromMap(Map<String, dynamic> map) {
    return Kitchen(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      ownerName: map['owner_name']?.toString() ?? '',
      address: map['address']?.toString() ?? '',
      latitude: _toDouble(map['latitude']),      // Add this
      longitude: _toDouble(map['longitude']),    // Add this
      capacityPerDay: _toInt(map['capacity_per_day']),
      verificationStatus:
          map['verification_status']?.toString().toLowerCase() ?? 'pending',
      fssaiStatus: map['fssai_status']?.toString() ?? 'Pending',
      hygieneScore: _toInt(map['hygiene_score']),
      mealsPrepared: _toInt(map['meals_prepared']),
      rating: _toDouble(map['rating']),
      issues: _toInt(map['issues']),
      revenue: _toDouble(map['revenue']),
      status: map['status']?.toString() ?? 'Inactive',
      documentUrl: map['document_url']?.toString(),
      createdAt:
          map['created_at'] != null ? DateTime.parse(map['created_at']) : DateTime.now(),
      updatedAt:
          map['updated_at'] != null ? DateTime.parse(map['updated_at']) : DateTime.now(),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}