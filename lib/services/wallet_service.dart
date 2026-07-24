import 'package:flutter/material.dart';
import 'package:tiffynz/models/user_stats.dart';
import 'package:tiffynz/models/wallet_transaction.dart';
import 'base_service.dart';
import 'auth_service.dart';
import 'stats_service.dart';

class WalletService extends BaseService {
  final AuthService _authService = AuthService();
  final StatsService _statsService = StatsService();

  /// Get wallet balance for a user
  Future<UserStats> getWalletBalance(String uid) async {
    try {
      final response = await supabase
          .from('user_stats')
          .select()
          .eq('uid', uid)
          .maybeSingle();
      
      if (response == null) {
        // Create default stats if not exists
        final newStats = {
          'uid': uid,
          'wallet_balance': 0.0,
          'meals_ordered': 0,
          'meals_skipped': 0,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        };
        await supabase.from('user_stats').insert(newStats);
        return UserStats(
          uid: uid,
          mealsOrdered: 0,
          walletBalance: 0.0,
          mealsSkipped: 0,
          
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      }
      
      return UserStats.fromMap(response);
    } catch (e) {
      debugPrint('Error getting wallet balance: $e');
      return UserStats(
        uid: uid,
        mealsOrdered: 0,
        walletBalance: 0.0,
        mealsSkipped: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
  }

  /// Get all wallet transactions for a user
  Future<List<WalletTransaction>> getWalletTransactions(String uid) async {
    try {
      final response = await supabase
          .from('wallet_transactions')
          .select()
          .eq('uid', uid)
          .order('created_at', ascending: false);
      
      return (response as List)
          .map((tx) => WalletTransaction.fromMap(tx))
          .toList();
    } catch (e) {
      debugPrint('Error getting wallet transactions: $e');
      return [];
    }
  }

  /// Get recent wallet transactions
  Future<List<WalletTransaction>> getRecentWalletTransactions(
    String uid, {
    int limit = 5,
  }) async {
    try {
      final response = await supabase
          .from('wallet_transactions')
          .select()
          .eq('uid', uid)
          .order('created_at', ascending: false)
          .limit(limit);
      
      return (response as List)
          .map((tx) => WalletTransaction.fromMap(tx))
          .toList();
    } catch (e) {
      debugPrint('Error getting recent wallet transactions: $e');
      return [];
    }
  }

  /// Add money to wallet
  Future<Map<String, dynamic>> addMoneyToWallet(
    String uid,
    double amount,
    String razorpayPaymentId,
  ) async {
    try {
      // Create transaction
      final transaction = WalletTransaction(
        id: generateId(),
        uid: uid,
        title: 'Added to Wallet',
        description: 'Wallet recharge via Razorpay',
        amount: amount,
        type: TransactionType.credit,
        status: TransactionStatus.completed,
        createdAt: DateTime.now(),
        razorpayPaymentId: razorpayPaymentId,
      );
      
      // Insert transaction
      await supabase.from('wallet_transactions').insert(transaction.toMap());
      
      // Update user stats
      final currentStats = await getWalletBalance(uid);
      final newBalance = currentStats.walletBalance + amount;
      
      await supabase
          .from('user_stats')
          .update({'wallet_balance': newBalance, 'updated_at': DateTime.now().toIso8601String()})
          .eq('uid', uid);
      
      return {
        'success': true,
        'new_balance': newBalance,
        'transaction': transaction,
      };
    } catch (e) {
      debugPrint('Error adding money to wallet: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Deduct from wallet
  Future<bool> deductFromWallet(
    String uid,
    double amount,
    String title, {
    String? orderId,
    String? subscriptionId,
  }) async {
    try {
      final currentStats = await getWalletBalance(uid);
      
      if (currentStats.walletBalance < amount) {
        return false;
      }
      
      // Create debit transaction
      final transaction = WalletTransaction(
        id: generateId(),
        uid: uid,
        title: title,
        amount: amount,
        type: TransactionType.debit,
        status: TransactionStatus.completed,
        createdAt: DateTime.now(),
        orderId: orderId,
        subscriptionId: subscriptionId,
      );
      
      await supabase.from('wallet_transactions').insert(transaction.toMap());
      
      // Update user stats
      final newBalance = currentStats.walletBalance - amount;
      
      await supabase
          .from('user_stats')
          .update({'wallet_balance': newBalance, 'updated_at': DateTime.now().toIso8601String()})
          .eq('uid', uid);
      
      return true;
    } catch (e) {
      debugPrint('Error deducting from wallet: $e');
      return false;
    }
  }

  /// Get current user's wallet balance
  Future<UserStats> getCurrentUserWalletBalance() async {
    final uid = await _authService.getCurrentUserId();
    return await getWalletBalance(uid);
  }
}