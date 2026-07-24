import 'package:flutter/material.dart';
import 'package:tiffynz/models/subscription_plan.dart';
import 'package:tiffynz/models/order.dart';
import 'base_service.dart';
import 'auth_service.dart';
import 'stats_service.dart';

class SubscriptionService extends BaseService {
  final AuthService _authService = AuthService();
  final StatsService _statsService = StatsService();

  /// Get all subscription plans
  Future<List<SubscriptionPlan>> getSubscriptionPlans() async {
    try {
      final response = await supabase
          .from('subscription_plans')
          .select()
          .order('created_at');

      return (response as List)
          .map((e) => SubscriptionPlan.fromMap(e))
          .toList();
    } catch (e) {
      debugPrint('Error fetching subscription plans: $e');
      return [];
    }
  }

  /// Get active subscription plans
  Future<List<SubscriptionPlan>> getActiveSubscriptionPlans() async {
    try {
      final response = await supabase
          .from('subscription_plans')
          .select()
          .eq('is_active', true)
          .order('price');

      return (response as List)
          .map((e) => SubscriptionPlan.fromMap(e))
          .toList();
    } catch (e) {
      debugPrint('Error fetching active subscription plans: $e');
      return [];
    }
  }

  /// Get subscription plan by ID
  Future<SubscriptionPlan?> getSubscriptionPlanById(String planId) async {
    try {
      final response = await supabase
          .from('subscription_plans')
          .select()
          .eq('id', planId)
          .single();

      return SubscriptionPlan.fromMap(response);
    } catch (e) {
      debugPrint('Error fetching subscription plan: $e');
      return null;
    }
  }

  /// Get user's current subscription
  Future<SubscriptionPlan?> getCurrentUserSubscription() async {
    try {
      final uid = await _authService.getCurrentUserId();
      final response = await supabase
          .from('user_subscriptions')
          .select('''
            *,
            subscription_plans (*)
          ''')
          .eq('uid', uid)
          .eq('status', 'active')
          .maybeSingle();

      if (response == null) return null;

      // Extract subscription plan from the joined data
      final planData = response['subscription_plans'];
      if (planData == null) return null;

      return SubscriptionPlan.fromMap(planData);
    } catch (e) {
      debugPrint('Error fetching current subscription: $e');
      return null;
    }
  }

  /// Check if user has an active subscription
  Future<bool> hasActiveSubscription() async {
    try {
      final subscription = await getCurrentUserSubscription();
      return subscription != null;
    } catch (e) {
      debugPrint('Error checking active subscription: $e');
      return false;
    }
  }

  /// Get subscription meals for a specific date
  Future<List<Order>> getSubscriptionMealsForDate(String uid, DateTime date) async {
    try {
      final dateStr = DateTime(
        date.year,
        date.month,
        date.day,
      ).toIso8601String();

      final response = await supabase
          .from('orders')
          .select()
          .eq('uid', uid)
          .eq('is_subscription_order', true)
          .eq('order_date', dateStr)
          .order('created_at');

      return (response as List).map((o) => Order.fromMap(o)).toList();
    } catch (e) {
      debugPrint('Error fetching subscription meals: $e');
      return [];
    }
  }

  /// Get current user's subscription meals for today
  Future<List<Order>> getCurrentUserSubscriptionMealsToday() async {
    final uid = await _authService.getCurrentUserId();
    return await getSubscriptionMealsForDate(uid, DateTime.now());
  }

  /// Get upcoming subscription meals (next 7 days)
  Future<List<Order>> getUpcomingSubscriptionMeals() async {
    try {
      final uid = await _authService.getCurrentUserId();
      final today = DateTime.now();
      final nextWeek = today.add(Duration(days: 7));

      final response = await supabase
          .from('orders')
          .select()
          .eq('uid', uid)
          .eq('is_subscription_order', true)
          .eq('status', 'Scheduled')
          .gte('order_date', today.toIso8601String())
          .lte('order_date', nextWeek.toIso8601String())
          .order('order_date');

      return (response as List).map((o) => Order.fromMap(o)).toList();
    } catch (e) {
      debugPrint('Error fetching upcoming subscription meals: $e');
      return [];
    }
  }

  /// Skip a specific subscription meal
  Future<bool> skipSubscriptionMeal(String orderId) async {
    try {
      await supabase
          .from('orders')
          .update({
            'is_skipped': true,
            'status': 'Skipped',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', orderId);

      // Update stats
      final uid = await _authService.getCurrentUserId();
      await _statsService.incrementMealsSkipped(uid);

      return true;
    } catch (e) {
      debugPrint('Error skipping subscription meal: $e');
      return false;
    }
  }

  /// Get subscription usage stats
  Future<Map<String, dynamic>> getSubscriptionStats() async {
    try {
      final uid = await _authService.getCurrentUserId();
      
      // Get total meals from subscription
      final response = await supabase
          .from('orders')
          .select()
          .eq('uid', uid)
          .eq('is_subscription_order', true);

      final orders = (response as List).map((o) => Order.fromMap(o)).toList();
      
      final totalMeals = orders.length;
      final skippedMeals = orders.where((o) => o.isSkipped).length;
      final consumedMeals = totalMeals - skippedMeals;

      return {
        'total_meals': totalMeals,
        'skipped_meals': skippedMeals,
        'consumed_meals': consumedMeals,
        'completion_rate': totalMeals > 0 
            ? (consumedMeals / totalMeals * 100).round() 
            : 0,
      };
    } catch (e) {
      debugPrint('Error fetching subscription stats: $e');
      return {
        'total_meals': 0,
        'skipped_meals': 0,
        'consumed_meals': 0,
        'completion_rate': 0,
      };
    }
  }

}