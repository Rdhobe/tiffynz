class SubscriptionPlan {
  final String id;
  final String title;
  final double price; // numeric now — format for display with formatPrice()
  final List<String> features;
  final bool isPopular;
  final String period; // Monthly, 3 Months, Yearly

  SubscriptionPlan({
    required this.id,
    required this.title,
    required this.price,
    required this.features,
    this.isPopular = false,
    required this.period,
  });

  /// Display string, e.g. "₹499"
  String get priceLabel => '₹${price % 1 == 0 ? price.toInt() : price.toStringAsFixed(2)}';

  factory SubscriptionPlan.fromMap(Map<String, dynamic> map) {
    return SubscriptionPlan(
      id: map['id'],
      title: map['title'],
      price: _toDouble(map['price']),
      features: List<String>.from(map['features']),
      isPopular: map['is_popular'] ?? false,
      period: map['period'],
    );
  }

  static double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }
}

// models/subscription_with_time.dart
class SubscriptionWithTime {
  final SubscriptionPlan plan;
  final String lunchTime; // Format: "12:00 PM"
  final String dinnerTime; // Format: "7:00 PM"

  SubscriptionWithTime({
    required this.plan,
    required this.lunchTime,
    required this.dinnerTime,
  });
}