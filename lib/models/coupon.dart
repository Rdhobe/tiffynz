class CouponModel {
  final String id;
  final String code;
  final String title;
  final String description;
  final String color;
  final bool isActive;
  final DateTime? expiryDate;

  CouponModel({
    required this.id,
    required this.code,
    required this.title,
    required this.description,
    required this.color,
    required this.isActive,
    this.expiryDate,
  });

  factory CouponModel.fromMap(Map<String, dynamic> map) {
    return CouponModel(
      id: map['id'],
      code: map['code'],
      title: map['title'],
      description: map['description'],
      color: map['color'] ?? 'green',
      isActive: map['is_active'] ?? true,
      expiryDate: map['expiry_date'] != null
          ? DateTime.parse(map['expiry_date'])
          : null,
    );
  }
}