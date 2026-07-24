import 'package:flutter/material.dart';
import 'package:tiffynz/models/user_stats.dart';
import 'base_service.dart';
import 'auth_service.dart';

class StatsService extends BaseService {
  final AuthService _authService = AuthService();

  /// Get user stats
  Future<UserStats?> getUserStats(String uid) async {
    try {
      final response = await supabase
          .from('user_stats')
          .select()
          .eq('uid', uid)
          .single();

      return UserStats.fromMap(response);
    } catch (e) {
      debugPrint('Error fetching user stats: $e');
      return null;
    }
  }

  /// Initialize user stats
  Future<void> initializeUserStats(String uid) async {
    try {
      if (uid.isEmpty) {
        debugPrint('Invalid UID: cannot be empty');
        throw Exception('Invalid UID: cannot be empty');
      }

      final  Map<String, dynamic> statsData = {
        'uid': uid,
        'meals_ordered': 0,
        'wallet_balance': 0.00,
        'meals_skipped': 0,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      await supabase.from('user_stats').upsert(statsData, onConflict: 'uid');
    } catch (e) {
      debugPrint('Error initializing user stats: $e');
      throw Exception('Failed to initialize user stats: $e');
    }
  }

  /// Update user stats
  Future<void> updateUserStats(String uid, Map<String, dynamic> updates) async {
    try {
      if (uid.isEmpty) {
        throw Exception('Invalid UID: cannot be empty');
      }
      updates['updated_at'] = DateTime.now().toIso8601String();
      await supabase.from('user_stats').update(updates).eq('uid', uid);
    } catch (e) {
      debugPrint('Error updating user stats: $e');
      throw Exception('Failed to update user stats: $e');
      
    }
  }

  /// Increment meals ordered
  Future<void> incrementMealsOrdered(String uid) async {
    try {
      final stats = await getUserStats(uid);
      if (stats != null) {
        await updateUserStats(uid, {'meals_ordered': stats.mealsOrdered + 1});
      }
    } catch (e) {
      debugPrint('Error incrementing meals ordered: $e');
      throw Exception('Failed to increment meals ordered: $e');
    }
  }

  /// Increment meals skipped
  Future<void> incrementMealsSkipped(String uid) async {
    try {
      final stats = await getUserStats(uid);
      if (stats != null) {
        await updateUserStats(uid, {'meals_skipped': stats.mealsSkipped + 1});
      }
    } catch (e) {
      debugPrint('Error incrementing meals skipped: $e');
      throw Exception('Failed to increment meals skipped: $e');
    }
  }

  /// Get current user's stats
  Future<UserStats?> getCurrentUserStats() async {
    final uid = await _authService.getCurrentUserId();
    return await getUserStats(uid);
  }
}