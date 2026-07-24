import 'package:flutter/material.dart';
import 'package:tiffynz/models/saved_address.dart';
import 'base_service.dart';
import 'auth_service.dart';

class AddressService extends BaseService {
  final AuthService _authService = AuthService();

  /// Get saved addresses for a user
  Future<List<SavedAddress>> getSavedAddresses(String userId) async {
    try {
      final response = await supabase
          .from('user_addresses')
          .select('*')
          .eq('user_id', userId);
      
      return response.map<SavedAddress>((json) => SavedAddress.fromJson(json)).toList();
    } catch (e) {
      // Use print or a logging framework instead
      print('Error fetching addresses: $e');
      return [];
    }
  }

  /// Save a new address
  Future<SavedAddress> saveAddress(
    String userId,
    SavedAddress address,
  ) async {
    try {
      final response = await supabase
          .from('user_addresses')
          .insert(address.copyWith(userId: userId).toJson(includeId: false))
          .select()
          .single();

      return SavedAddress.fromJson(response);
    } catch (e) {
      // Use debugPrint which is available in Flutter
      debugPrint('Error saving address: $e');
      rethrow;
    }
  }

  /// Set default address for a user
  Future<void> setDefaultAddress(String userId, String addressId) async {
    try {
      // First, unset all addresses as default for this user
      await supabase
          .from('user_addresses')
          .update({'is_default': false})
          .eq('user_id', userId);
      
      // Then set the selected address as default
      await supabase
          .from('user_addresses')
          .update({'is_default': true})
          .eq('id', addressId)
          .eq('user_id', userId);
    } catch (e) {
      debugPrint('Error setting default address: $e');
      rethrow;
    }
  }

  /// Delete an address
  Future<void> deleteAddress(String userId, String addressId) async {
    try {
      await supabase
          .from('user_addresses')
          .delete()
          .eq('id', addressId)
          .eq('user_id', userId);
    } catch (e) {
      debugPrint('Error deleting address: $e');
      rethrow;
    }
  }

  /// Get current user's saved addresses
  Future<List<SavedAddress>> getCurrentUserAddresses() async {
    final uid = await _authService.getCurrentUserId();
    return await getSavedAddresses(uid);
  }

  /// Get current user's default address
  Future<SavedAddress?> getCurrentUserDefaultAddress() async {
    final addresses = await getCurrentUserAddresses();
    if (addresses.isEmpty) return null;
    
    // Try to find default address first
    try {
      final defaultAddress = addresses.firstWhere((addr) => addr.isDefault);
      return defaultAddress;
    } catch (e) {
      // If no default address found, return the first one
      return addresses.isNotEmpty ? addresses.first : null;
    }
  }
}