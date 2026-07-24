class Order {
  final String id;
  final String uid;
  final String mealName;
  final String description;
  final String location;
  final String kitchenId;
  final String timeSlot;
  final String status; // 'Preparing', 'On The Way', 'Delivered'
  final bool isSkipped;
  final String price;
  final DateTime createdAt;
  final DateTime updatedAt;

  Order({
    required this.id,
    required this.uid,
    required this.mealName,
    required this.description,
    required this.location,
    required this.kitchenId,
    required this.timeSlot,
    required this.status,
    required this.isSkipped,
    required this.price,
    required this.createdAt,
    required this.updatedAt,
  });

  // Convert to Map for Supabase
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'uid': uid,
      'meal_name': mealName,
      'description': description,
      'location': location,
      'kitchen_id': kitchenId,
      'time_slot': timeSlot,
      'status': status,
      'is_skipped': isSkipped,
      'price': price,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Create from Supabase Map
  factory Order.fromMap(Map<String, dynamic> map) {
    return Order(
      id: map['id']?.toString() ?? '',
      uid: map['uid']?.toString() ?? '',
      mealName: map['meal_name']?.toString() ?? 'Meal Order',
      description: map['description']?.toString() ?? '',
      location: map['location']?.toString() ?? 'Address not available',
      kitchenId: map['kitchen_id']?.toString() ?? '',
      timeSlot: map['time_slot']?.toString() ?? 'ASAP',
      status: map['status']?.toString() ?? 'Preparing',
      isSkipped: map['is_skipped'] ?? false,
      price: map['price']?.toString() ?? "₹0",
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(map['updated_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
