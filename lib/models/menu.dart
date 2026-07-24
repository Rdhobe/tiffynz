class Menu {
  final String title;
  final String menutype;
  final List<String> items;
  final int price;
  final List<String> addons;
  final bool isVeg;
  final bool isSpecial;
  final String kitchenId;
  final DateTime scheduledDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  Menu({
    required this.title,
    required this.menutype,
    required this.items,
    required this.price,
    required this.addons,
    required this.isVeg,
    required this.isSpecial,
    required this.kitchenId,
    required this.scheduledDate,
    required this.createdAt,
    required this.updatedAt,
  });

  // Convert to Map for Supabase
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'menutype': menutype,
      'items': items,
      'price': price,
      'addons': addons,
      'is_veg': isVeg,
      'is_special': isSpecial,
      'kitchen_id': kitchenId,
      'scheduled_date': scheduledDate.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Create from Supabase Map
  factory Menu.fromMap(Map<String, dynamic> map) {
    return Menu(
      title: map['title'],
      menutype: map['menutype'],
      items: List<String>.from(map['items']),
      price: map['price'],
      addons: List<String>.from(map['addons']),
      isVeg: map['is_veg'],
      isSpecial: map['is_special'],
      kitchenId: map['kitchen_id']?.toString() ?? '',
      scheduledDate: DateTime.parse(map['scheduled_date']),
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }
}