// import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:tiffynz/models/user_profile.dart';
// import 'package:tiffynz/models/user_stats.dart';
// import 'package:tiffynz/models/specialoffer.dart';
// import 'package:tiffynz/models/order.dart';
// import 'package:tiffynz/models/menu.dart';
// import 'package:tiffynz/models/subscription_plan.dart';
// import 'package:tiffynz/models/extra_item.dart';
// import 'package:tiffynz/models/coupon.dart';
// import 'package:flutter/material.dart';
// import 'package:tiffynz/models/wallet_transaction.dart';
// import 'package:tiffynz/models/kitchen.dart';
// import 'package:tiffynz/models/saved_address.dart';
// class SupabaseService {
//   final SupabaseClient _supabase = Supabase.instance.client;
//   // Generate a simple ID (you can also use uuid package)
//   String _generateId() {
//     return '${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecondsSinceEpoch}';
//   }
//   // Create or update user profile
//   Future<void> saveUserProfile(UserProfile profile) async {
//     try {
//       await _supabase
//           .from('user_profiles')
//           .upsert(profile.toMap(), onConflict: 'uid');
//     } catch (e) {
//       throw Exception('Failed to save user profile: $e');
//     }
//   }
//   Future<String> getuid () async{
//     final user = _supabase.auth.currentUser;
//     if (user != null) {
//       return user.id;
//     } else {
//       throw Exception('No authenticated user found');
//     }
//   }
//   // Get user profile by Supabase UID
//   Future<UserProfile?> getUserProfile(String uid) async {
//     try {
//       final response = await _supabase
//           .from('user_profiles')
//           .select()
//           .eq('uid', uid)
//           .single();

//       return UserProfile.fromMap(response);
//     } catch (e) {
//       // If no profile found, return null
//       return null;
//     }
//   }

//   // Check if user profile exists
//   Future<bool> hasProfile(String uid) async {
//     try {
//       final response = await _supabase
//           .from('user_profiles')
//           .select('uid')
//           .eq('uid', uid)
//           .single();

//       return response != null;
//     } catch (e) {
//       return false;
//     }
//   }

//   // Update user profile
//   Future<void> updateUserProfile(
//     String uid,
//     Map<String, dynamic> updates,
//   ) async {
//     try {
//       if (uid.isEmpty) {
//         throw Exception('Invalid UID: cannot be empty');
//       }

//       updates['updated_at'] = DateTime.now().toIso8601String();

//       print('Updating profile for UID: $uid with data: $updates');

//       final response = await _supabase
//           .from('user_profiles')
//           .update(updates)
//           .eq('uid', uid);

//       print('Update response: $response');
//       print('Profile updated successfully for UID: $uid');
//     } catch (e) {
//       print('Error in updateUserProfile: $e');
//       throw Exception('Failed to update user profile: $e');
//     }
//   }

//   // Delete user profile
//   Future<void> deleteUserProfile(String uid) async {
//     try {
//       await _supabase.from('user_profiles').delete().eq('uid', uid);
//     } catch (e) {
//       throw Exception('Failed to delete user profile: $e');
//     }
//   }

//   // Get user stats
//   Future<UserStats?> getUserStats(String uid) async {
//     try {
//       print('Fetching stats for UID: $uid');
//       final response = await _supabase
//           .from('user_stats')
//           .select()
//           .eq('uid', uid)
//           .single();

//       print('Stats fetched: $response');
//       return UserStats.fromMap(response);
//     } catch (e) {
//       print('Error fetching stats: $e');
//       // Create default stats if not found
//       return null;
//     }
//   }

//   // Initialize user stats (called after profile creation)
//   Future<void> initializeUserStats(String uid) async {
//     try {
//       if (uid.isEmpty) {
//         throw Exception('Invalid UID: cannot be empty');
//       }

//       print('Initializing stats for UID: $uid');

//       // Prepare the data with explicit types
//       final statsData = {
//         'uid': uid,
//         'meals_ordered': 0,
//         'wallet_balance': 0.00,
//         'meals_skipped': 0,
//         'created_at': DateTime.now().toIso8601String(),
//         'updated_at': DateTime.now().toIso8601String(),
//       };

//       print('Stats data to insert: $statsData');

//       await _supabase.from('user_stats').upsert(statsData, onConflict: 'uid');

//       print('User stats initialized for UID: $uid');
//     } catch (e) {
//       print('Error initializing stats: $e');
//       throw Exception('Failed to initialize user stats: $e');
//     }
//   }

//   // Update user stats
//   Future<void> updateUserStats(String uid, Map<String, dynamic> updates) async {
//     try {
//       if (uid.isEmpty) {
//         throw Exception('Invalid UID: cannot be empty');
//       }

//       updates['updated_at'] = DateTime.now().toIso8601String();

//       print('Updating stats for UID: $uid with data: $updates');

//       await _supabase.from('user_stats').update(updates).eq('uid', uid);

//       print('Stats updated successfully for UID: $uid');
//     } catch (e) {
//       print('Error updating stats: $e');
//       throw Exception('Failed to update user stats: $e');
//     }
//   }

//   // Increment meals ordered
//   Future<void> incrementMealsOrdered(String uid) async {
//     try {
//       final stats = await getUserStats(uid);
//       if (stats != null) {
//         await updateUserStats(uid, {'meals_ordered': stats.mealsOrdered + 1});
//       }
//     } catch (e) {
//       throw Exception('Failed to increment meals ordered: $e');
//     }
//   }

//   // Increment meals skipped
//   Future<void> incrementMealsSkipped(String uid) async {
//     try {
//       final stats = await getUserStats(uid);
//       if (stats != null) {
//         await updateUserStats(uid, {'meals_skipped': stats.mealsSkipped + 1});
//       }
//     } catch (e) {
//       throw Exception('Failed to increment meals skipped: $e');
//     }
//   }
  
//  // ==================== WALLET METHODS (CORRECTED) ====================

//   /// Get wallet balance for a user
//   Future<UserStats> getWalletBalance(String uid) async {
//     try {
//       final response = await _supabase
//           .from('user_stats')
//           .select()
//           .eq('uid', uid)
//           .maybeSingle();
      
//       if (response == null) {
//         // Create default stats if not exists
//         final newStats = {
//           'uid': uid,
//           'wallet_balance': 0.0,
//           'meals_ordered': 0,
//           'meals_skipped': 0,
//           'created_at': DateTime.now().toIso8601String(),
//           'updated_at': DateTime.now().toIso8601String(),
//         };
//         await _supabase.from('user_stats').insert(newStats);
//         return UserStats(
//           uid: uid,
//           mealsOrdered: 0,
//           walletBalance: 0.0,
//           mealsSkipped: 0,
//           createdAt: DateTime.now(),
//           updatedAt: DateTime.now(),
//         );
//       }
      
//       return UserStats.fromMap(response);
//     } catch (e) {
//       debugPrint('Error getting wallet balance: $e');
//       return UserStats(
//         uid: uid,
//         mealsOrdered: 0,
//         walletBalance: 0.0,
//         mealsSkipped: 0,
//         createdAt: DateTime.now(),
//         updatedAt: DateTime.now(),
//       );
//     }
//   }

//   /// Get all wallet transactions for a user
//   Future<List<WalletTransaction>> getWalletTransactions(String uid) async {
//     try {
//       final response = await _supabase
//           .from('wallet_transactions')
//           .select()
//           .eq('uid', uid)
//           .order('created_at', ascending: false);
      
//       return (response as List)
//           .map((tx) => WalletTransaction.fromMap(tx))
//           .toList();
//     } catch (e) {
//       debugPrint('Error getting wallet transactions: $e');
//       return [];
//     }
//   }

//   /// Get recent wallet transactions (limited)
//   Future<List<WalletTransaction>> getRecentWalletTransactions(
//     String uid, {
//     int limit = 5,
//   }) async {
//     try {
//       final response = await _supabase
//           .from('wallet_transactions')
//           .select()
//           .eq('uid', uid)
//           .order('created_at', ascending: false)
//           .limit(limit);
      
//       return (response as List)
//           .map((tx) => WalletTransaction.fromMap(tx))
//           .toList();
//     } catch (e) {
//       debugPrint('Error getting recent wallet transactions: $e');
//       return [];
//     }
//   }

//   /// Add money to wallet
//   Future<Map<String, dynamic>> addMoneyToWallet(
//     String uid,
//     double amount,
//     String razorpayPaymentId,
//   ) async {
//     try {
//       // Create transaction
//       final transaction = WalletTransaction(
//         id: _generateId(),
//         uid: uid,
//         title: 'Added to Wallet',
//         description: 'Wallet recharge via Razorpay',
//         amount: amount,
//         type: TransactionType.credit,
//         status: TransactionStatus.completed,
//         createdAt: DateTime.now(),
//         razorpayPaymentId: razorpayPaymentId,
//       );
      
//       // Insert transaction
//       await _supabase.from('wallet_transactions').insert(transaction.toMap());
      
//       // Update user stats (increment wallet balance)
//       final currentStats = await getWalletBalance(uid);
//       final newBalance = currentStats.walletBalance + amount;
      
//       await _supabase
//           .from('user_stats')
//           .update({'wallet_balance': newBalance, 'updated_at': DateTime.now().toIso8601String()})
//           .eq('uid', uid);
      
//       return {
//         'success': true,
//         'new_balance': newBalance,
//         'transaction': transaction,
//       };
//     } catch (e) {
//       debugPrint('Error adding money to wallet: $e');
//       return {'success': false, 'error': e.toString()};
//     }
//   }

//   /// Deduct from wallet (for orders/subscriptions)
//   Future<bool> deductFromWallet(
//     String uid,
//     double amount,
//     String title, {
//     String? orderId,
//     String? subscriptionId,
//   }) async {
//     try {
//       final currentStats = await getWalletBalance(uid);
      
//       if (currentStats.walletBalance < amount) {
//         return false; // Insufficient balance
//       }
      
//       // Create debit transaction
//       final transaction = WalletTransaction(
//         id: _generateId(),
//         uid: uid,
//         title: title,
//         amount: amount,
//         type: TransactionType.debit,
//         status: TransactionStatus.completed,
//         createdAt: DateTime.now(),
//         orderId: orderId,
//         subscriptionId: subscriptionId,
//       );
      
//       await _supabase.from('wallet_transactions').insert(transaction.toMap());
      
//       // Update user stats (decrement wallet balance)
//       final newBalance = currentStats.walletBalance - amount;
      
//       await _supabase
//           .from('user_stats')
//           .update({'wallet_balance': newBalance, 'updated_at': DateTime.now().toIso8601String()})
//           .eq('uid', uid);
      
//       return true;
//     } catch (e) {
//       debugPrint('Error deducting from wallet: $e');
//       return false;
//     }
//   }

//   /// Update wallet balance directly
//   Future<void> updateWalletBalance(String uid, double amount) async {
//     try {
//       final stats = await getUserStats(uid);
//       if (stats != null) {
//         final newBalance = stats.walletBalance + amount;
//         await updateUserStats(uid, {'wallet_balance': newBalance});
//       }
//     } catch (e) {
//       throw Exception('Failed to update wallet balance: $e');
//     }
//   }

//   // Get active special offers
//   Future<List<SpecialOffer>> getSpecialOffers() async {
//     try {
//       final response = await _supabase
//           .from('special_offers')
//           .select()
//           .eq('is_active', true);
//       print('Special offers fetched: $response');
//       return (response as List)
//           .map((offer) => SpecialOffer.fromMap(offer))
//           .toList();
//     } catch (e) {
//       print('Error fetching special offers: $e');
//       return [];
//     }
//   }

//   // Get user's meals for today
//   Future<List<Order>> getTodayMeals(String uid) async {
//     try {
//       final today = DateTime.now();
//       final startOfDay = DateTime(
//         today.year,
//         today.month,
//         today.day,
//       ).toIso8601String();
//       final endOfDay = DateTime(
//         today.year,
//         today.month,
//         today.day,
//         23,
//         59,
//         59,
//       ).toIso8601String();

//       final response = await _supabase
//           .from('orders')
//           .select()
//           .eq('uid', uid)
//           .gte('created_at', startOfDay)
//           .lte('created_at', endOfDay)
//           .order('created_at', ascending: false);

//       return (response as List).map((order) => Order.fromMap(order)).toList();
//     } catch (e) {
//       print('Error fetching today\'s meals: $e');
//       return [];
//     }
//   }

//   // Get latest user's meal for today
//   Future<Order?> getTodayMeal(String uid) async {
//     try {
//       final meals = await getTodayMeals(uid);
//       return meals.isEmpty ? null : meals.first;
//     } catch (e) {
//       print('Error fetching today\'s meal: $e');
//       return null;
//     }
//   }

//   // Get user's meals for the current week
//   Future<List<Order>> getWeeklyMeals(String uid) async {
//     try {
//       final now = DateTime.now();
//       final lastMonday = now.subtract(Duration(days: now.weekday - 1));
//       final startOfWeek = DateTime(
//         lastMonday.year,
//         lastMonday.month,
//         lastMonday.day,
//       ).toIso8601String();

//       final response = await _supabase
//           .from('orders')
//           .select()
//           .eq('uid', uid)
//           .gte('created_at', startOfWeek);

//       return (response as List).map((order) => Order.fromMap(order)).toList();
//     } catch (e) {
//       print('Error fetching weekly meals: $e');
//       return [];
//     }
//   }

//   // Skip today's meal
//   Future<void> skipTodayMeal(String uid, String orderId) async {
//     try {
//       await _supabase
//           .from('orders')
//           .update({'is_skipped': true})
//           .eq('id', orderId);

//       await incrementMealsSkipped(uid);
//     } catch (e) {
//       throw Exception('Failed to skip today\'s meal: $e');
//     }
//   }

//   // Get menus for a specific date range
//   Future<List<Menu>> getMenuForDateRange(DateTime start, DateTime end) async {
//     try {
//       final startStr = DateTime(
//         start.year,
//         start.month,
//         start.day,
//       ).toIso8601String();
//       final endStr = DateTime(
//         end.year,
//         end.month,
//         end.day,
//         23,
//         59,
//         59,
//       ).toIso8601String();

//       final response = await _supabase
//           .from('menus')
//           .select()
//           .gte('scheduled_date', startStr)
//           .lte('scheduled_date', endStr)
//           .order('scheduled_date');

//       return (response as List).map((m) => Menu.fromMap(m)).toList();
//     } catch (e) {
//       print('Error fetching menu range: $e');
//       return [];
//     }
//   }

//   // Get all orders for history
//   Future<List<Order>> getAllOrders(String uid) async {
//     try {
//       final response = await _supabase
//           .from('orders')
//           .select()
//           .eq('uid', uid)
//           .order('created_at', ascending: false);

//       return (response as List).map((o) => Order.fromMap(o)).toList();
//     } catch (e) {
//       print('Error fetching order history: $e');
//       return [];
//     }
//   }

//   // Create a new order
//   Future<void> createOrder({
//     required String uid,
//     required String mealName,
//     required String description,
//     required String location,
//     required String timeSlot,
//     required String price,
//     String status = 'Preparing',
//   }) async {
//     try {
//       final now = DateTime.now().toIso8601String();

//       await _supabase.from('orders').insert({
//         'id': 'ORD-${DateTime.now().microsecondsSinceEpoch}',
//         'uid': uid,
//         'meal_name': mealName,
//         'description': description,
//         'location': location,
//         'time_slot': timeSlot,
//         'status': status,
//         'is_skipped': false,
//         'price': price,
//         'created_at': now,
//         'updated_at': now,
//       });

//       await incrementMealsOrdered(uid);
//     } catch (e) {
//       throw Exception('Failed to create order: $e');
//     }
//   }

//   // Get subscription plans
// // In SupabaseService class
// Future<List<SubscriptionPlan>> getSubscriptionPlans() async {
//   try {
//     final response = await _supabase
//         .from('subscription_plans')
//         .select()
//         .order('created_at');

//     return (response as List)
//         .map((e) => SubscriptionPlan.fromMap(e))
//         .toList();
//   } catch (e) {
//     debugPrint('Error fetching subscription plans: $e');
//     return [];
//   }
// } 
//   // Get extra items
//   Future<List<ExtraItemModel>> getExtraItems() async {
//     try {
//       final response = await _supabase.from('extra_items').select();

//       return (response as List).map((i) => ExtraItemModel.fromMap(i)).toList();
//     } catch (e) {
//       print('Error fetching extra items: $e');
//       return [];
//     }
//   }
//   Future<List<CouponModel>> getCoupons() async {
//   try {
//     final response = await _supabase
//         .from('coupons')
//         .select()
//         .eq('is_active', true)
//         .order('created_at');

//     return (response as List)
//         .map((e) => CouponModel.fromMap(e))
//         .toList();
//   } catch (e) {
//     print("Coupon Error: $e");
//     return [];
//   }
// }
// Future<List<Kitchen>> getKitchens() async {
//   try {
//     final response = await _supabase
//         .from('kitchens')
//         .select('*')
//         .eq('status', 'Active')
//         .eq('verification_status', 'verified');
    
//     return response.map<Kitchen>((json) => Kitchen.fromMap(json)).toList();
//   } catch (e) {
//     print('Error fetching kitchens: $e');
//     return [];
//   }
// }

// // Get saved addresses for a user
// Future<List<SavedAddress>> getSavedAddresses(String userId) async {
//   try {
//     final response = await _supabase
//         .from('user_addresses')
//         .select('*')
//         .eq('user_id', userId);
    
//     return response.map<SavedAddress>((json) => SavedAddress.fromJson(json)).toList();
//   } catch (e) {
//     print('Error fetching addresses: $e');
//     return [];
//   }
// }

// // Save a new address
// Future<SavedAddress> saveAddress(
//   String userId,
//   SavedAddress address,
// ) async {
//   try {
//     final response = await _supabase
//         .from('user_addresses')
//         .insert(address.copyWith(userId: userId).toJson(includeId: false))
//         .select()
//         .single();

//     return SavedAddress.fromJson(response);
//   } catch (e) {
//     debugPrint('Error saving address: $e');
//     rethrow;
//   }
// }

// // Set default address for a user
// Future<void> setDefaultAddress(String userId, String addressId) async {
//   try {
//     // First, unset all addresses as default for this user
//     await _supabase
//         .from('user_addresses')
//         .update({'is_default': false})
//         .eq('user_id', userId);
    
//     // Then set the selected address as default
//     await _supabase
//         .from('user_addresses')
//         .update({'is_default': true})
//         .eq('id', addressId)
//         .eq('user_id', userId);
//   } catch (e) {
//     debugPrint('Error setting default address: $e');
//     rethrow;
//   }
// }

// // Delete an address
// Future<void> deleteAddress(String userId, String addressId) async {
//   try {
//     await _supabase
//         .from('user_addresses')
//         .delete()
//         .eq('id', addressId)
//         .eq('user_id', userId);
//   } catch (e) {
//     debugPrint('Error deleting address: $e');
//     rethrow;
//   }
// }
// }
