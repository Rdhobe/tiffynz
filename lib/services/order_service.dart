import 'package:tiffynz/models/order.dart';
import 'base_service.dart';
import 'auth_service.dart';
import 'stats_service.dart';

class OrderService extends BaseService {
  final AuthService _authService = AuthService();
  final StatsService _statsService = StatsService();

  /// Get user's meals for today
  Future<List<Order>> getTodayMeals(String uid) async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(
        today.year,
        today.month,
        today.day,
      ).toIso8601String();
      final endOfDay = DateTime(
        today.year,
        today.month,
        today.day,
        23,
        59,
        59,
      ).toIso8601String();

      final response = await supabase
          .from('orders')
          .select()
          .eq('uid', uid)
          .gte('created_at', startOfDay)
          .lte('created_at', endOfDay)
          .order('created_at', ascending: false);

      return (response as List).map((order) => Order.fromMap(order)).toList();
    } catch (e) {
      print('Error fetching today\'s meals: $e');
      return [];
    }
  }

  /// Get latest user's meal for today
  Future<Order?> getTodayMeal(String uid) async {
    try {
      final meals = await getTodayMeals(uid);
      return meals.isEmpty ? null : meals.first;
    } catch (e) {
      print('Error fetching today\'s meal: $e');
      return null;
    }
  }

  /// Get user's meals for the current week
  Future<List<Order>> getWeeklyMeals(String uid) async {
    try {
      final now = DateTime.now();
      final lastMonday = now.subtract(Duration(days: now.weekday - 1));
      final startOfWeek = DateTime(
        lastMonday.year,
        lastMonday.month,
        lastMonday.day,
      ).toIso8601String();

      final response = await supabase
          .from('orders')
          .select()
          .eq('uid', uid)
          .gte('created_at', startOfWeek);

      return (response as List).map((order) => Order.fromMap(order)).toList();
    } catch (e) {
      print('Error fetching weekly meals: $e');
      return [];
    }
  }

  /// Skip today's meal
  Future<void> skipTodayMeal(String uid, String orderId) async {
    try {
      await supabase
          .from('orders')
          .update({'is_skipped': true})
          .eq('id', orderId);

      await _statsService.incrementMealsSkipped(uid);
    } catch (e) {
      throw Exception('Failed to skip today\'s meal: $e');
    }
  }

  /// Get all orders for history
  Future<List<Order>> getAllOrders(String uid) async {
    try {
      final response = await supabase
          .from('orders')
          .select()
          .eq('uid', uid)
          .order('created_at', ascending: false);

      return (response as List).map((o) => Order.fromMap(o)).toList();
    } catch (e) {
      print('Error fetching order history: $e');
      return [];
    }
  }

  /// Create a new order
  Future<String> createOrder({
    required String uid,
    required String mealName,
    required String description,
    required String location,
    required String timeSlot,
    required String price,
    String? kitchenId,
    String status = 'Preparing',
    String? orderId,
  }) async {
    try {
      final now = DateTime.now().toIso8601String();
      final id = orderId ?? 'ORD-${DateTime.now().microsecondsSinceEpoch}';

      await supabase.from('orders').insert({
        'id': id,
        'uid': uid,
        'meal_name': mealName,
        'description': description,
        'location': location,
        if (kitchenId != null) 'kitchen_id': kitchenId,
        'time_slot': timeSlot,
        'status': status,
        'is_skipped': false,
        'price': price,
        'created_at': now,
        'updated_at': now,
      });

      await _statsService.incrementMealsOrdered(uid);
      return id;
    } catch (e) {
      throw Exception('Failed to create order: $e');
    }
  }

  /// Get current user's today's meal
  Future<Order?> getCurrentUserTodayMeal() async {
    final uid = await _authService.getCurrentUserId();
    return await getTodayMeal(uid);
  }
}