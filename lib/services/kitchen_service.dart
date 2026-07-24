import 'package:flutter/foundation.dart';
import 'package:tiffynz/models/kitchen.dart';
import 'base_service.dart';

/// NOTE: I haven't seen your actual kitchen_service.dart, so this is a
/// minimal version with just what the matching flow needs. If you already
/// have a fuller KitchenService, merge this method into it instead of
/// using this file.
class KitchenService extends BaseService {
  /// Get active kitchens. Filter locally so status casing in Supabase
  /// ('Active', 'active', etc.) does not block subscription matching.
  Future<List<Kitchen>> getActiveKitchens() async {
    try {
      final response = await supabase.from('kitchens').select();
      final kitchens = (response as List).map((e) => Kitchen.fromMap(e)).toList();

      return kitchens.where((kitchen) {
        final status = kitchen.status.toLowerCase();
        final verification = kitchen.verificationStatus.toLowerCase();
        return status == 'active' &&
            (verification.isEmpty ||
                verification == 'verified' ||
                verification == 'approved');
      }).toList();
    } catch (e) {
      debugPrint('Error fetching active kitchens: $e');
      return [];
    }
  }

  Future<Kitchen?> getKitchenById(String id) async {
    try {
      final response =
          await supabase.from('kitchens').select().eq('id', id).single();
      return Kitchen.fromMap(response);
    } catch (e) {
      debugPrint('Error fetching kitchen by id: $e');
      return null;
    }
  }
}
