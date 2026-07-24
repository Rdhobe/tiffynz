import 'package:flutter/material.dart';
import 'package:tiffynz/models/subscription_plan.dart';
import 'package:tiffynz/models/extra_item.dart';
import 'package:tiffynz/models/coupon.dart';
import 'package:tiffynz/models/kitchen.dart';
import 'package:tiffynz/models/specialoffer.dart';
import 'base_service.dart';

class CatalogService extends BaseService {
  /// Get active special offers
  Future<List<SpecialOffer>> getSpecialOffers() async {
    try {
      final response = await supabase
          .from('special_offers')
          .select()
          .eq('is_active', true);
      
      return (response as List)
          .map((offer) => SpecialOffer.fromMap(offer))
          .toList();
    } catch (e) {
      print('Error fetching special offers: $e');
      return [];
    }
  }

  /// Get subscription plans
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

  /// Get extra items
  Future<List<ExtraItemModel>> getExtraItems() async {
    try {
      final response = await supabase.from('extra_items').select();

      return (response as List).map((i) => ExtraItemModel.fromMap(i)).toList();
    } catch (e) {
      print('Error fetching extra items: $e');
      return [];
    }
  }

  /// Get active coupons
  Future<List<CouponModel>> getCoupons() async {
    try {
      final response = await supabase
          .from('coupons')
          .select()
          .eq('is_active', true)
          .order('created_at');

      return (response as List)
          .map((e) => CouponModel.fromMap(e))
          .toList();
    } catch (e) {
      print("Coupon Error: $e");
      return [];
    }
  }

  /// Get active kitchens
  Future<List<Kitchen>> getKitchens() async {
    try {
      final response = await supabase
          .from('kitchens')
          .select('*')
          .eq('status', 'Active')
          .eq('verification_status', 'verified');
      
      return response.map<Kitchen>((json) => Kitchen.fromMap(json)).toList();
    } catch (e) {
      print('Error fetching kitchens: $e');
      return [];
    }
  }
}