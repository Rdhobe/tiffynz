import 'package:supabase_flutter/supabase_flutter.dart';

class BaseService {
  static final SupabaseClient _supabase = Supabase.instance.client;
  
  SupabaseClient get supabase => _supabase;
  
  String generateId() {
    return '${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecondsSinceEpoch}';
  }
}