class SpecialOffer {
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final String imageUrl;
  final double discountAmount;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  SpecialOffer({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.imageUrl,
    required this.discountAmount,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  // Convert to Map for Supabase
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'description': description,
      'image_url': imageUrl,
      'discount_amount': discountAmount,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Create from Supabase Map
  factory SpecialOffer.fromMap(Map<String, dynamic> map) {
    return SpecialOffer(
      id: map['id'],
      title: map['title'],
      subtitle: map['subtitle'],
      description: map['description'],
      imageUrl: map['image_url'],
      discountAmount: (map['discount_amount'] ?? 0).toDouble(),
      isActive: map['is_active'] ?? true,
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }
}
