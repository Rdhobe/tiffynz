import 'package:tiffynz/models/user_profile.dart';
import 'base_service.dart';
import 'auth_service.dart';

class ProfileService extends BaseService {
  final AuthService _authService = AuthService();

  /// Create or update user profile
  Future<void> saveUserProfile(UserProfile profile) async {
    try {
      await supabase
          .from('user_profiles')
          .upsert(profile.toMap(), onConflict: 'uid');
    } catch (e) {
      throw Exception('Failed to save user profile: $e');
    }
  }

  /// Get user profile by Supabase UID
  Future<UserProfile?> getUserProfile(String uid) async {
    try {
      final response = await supabase
          .from('user_profiles')
          .select()
          .eq('uid', uid)
          .single();

      return UserProfile.fromMap(response);
    } catch (e) {
      return null;
    }
  }

  /// Check if user profile exists
  Future<bool> hasProfile(String uid) async {
    try {
      final response = await supabase
          .from('user_profiles')
          .select('uid')
          .eq('uid', uid)
          .single();

      return response != null;
    } catch (e) {
      return false;
    }
  }

  /// Update user profile
  Future<void> updateUserProfile(
    String uid,
    Map<String, dynamic> updates,
  ) async {
    try {
      if (uid.isEmpty) {
        throw Exception('Invalid UID: cannot be empty');
      }

      updates['updated_at'] = DateTime.now().toIso8601String();
      await supabase
          .from('user_profiles')
          .update(updates)
          .eq('uid', uid);
    } catch (e) {
      throw Exception('Failed to update user profile: $e');
    }
  }

  /// Delete user profile
  Future<void> deleteUserProfile(String uid) async {
    try {
      await supabase.from('user_profiles').delete().eq('uid', uid);
    } catch (e) {
      throw Exception('Failed to delete user profile: $e');
    }
  }

  /// Get current user's profile
  Future<UserProfile?> getCurrentUserProfile() async {
    final uid = await _authService.getCurrentUserId();
    return await getUserProfile(uid);
  }
}