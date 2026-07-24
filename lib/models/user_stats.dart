// lib/models/user_stats.dart
class UserStats {
  final String uid;
  final int mealsOrdered;
  final double walletBalance;
  final int mealsSkipped;
  final String? planType;
  final String? lunchTime; // Format: "12:00 PM"
  final String? dinnerTime; // Format: "7:00 PM"
  final String? subscriptionStatus;
  final String? subscriptionPlanId;
  final DateTime? subscriptionStartDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserStats({
    required this.uid,
    required this.mealsOrdered,
    required this.walletBalance,
    required this.mealsSkipped,
    required this.createdAt,
    required this.updatedAt,
    this.planType,
    this.lunchTime ,
    this.dinnerTime,
    this.subscriptionStatus,
    this.subscriptionPlanId,
    this.subscriptionStartDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'meals_ordered': mealsOrdered,
      'wallet_balance': walletBalance,
      'meals_skipped': mealsSkipped,
      'plan_type': planType,
      'lunch_time': lunchTime,
      'dinner_time': dinnerTime,
      'subscription_status': subscriptionStatus,
      'subscription_plan_id': subscriptionPlanId,
      'subscription_start_date': subscriptionStartDate?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory UserStats.fromMap(Map<String, dynamic> map) {
    return UserStats(
      uid: map['uid'],
      mealsOrdered: (map['meals_ordered'] ?? 0).toInt(),
      walletBalance: (map['wallet_balance'] ?? 0).toDouble(),
      mealsSkipped: (map['meals_skipped'] ?? 0).toInt(),
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
      planType: map['plan_type'] as String?,
      lunchTime: map['lunch_time'] as String?,
      dinnerTime: map['dinner_time'] as String?,
      subscriptionStatus: map['subscription_status'] as String?,
      subscriptionPlanId: map['subscription_plan_id'] as String?,
      subscriptionStartDate: map['subscription_start_date'] != null && (map['subscription_start_date'] as String).isNotEmpty
          ? DateTime.parse(map['subscription_start_date'] as String)
          : null,
    );
  }
}