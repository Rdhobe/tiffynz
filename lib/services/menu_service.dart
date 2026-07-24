import 'package:tiffynz/models/menu.dart';
import 'base_service.dart';

class MenuService extends BaseService {
  /// Get menus for a specific date range
  Future<List<Menu>> getMenuForDateRange(DateTime start, DateTime end) async {
    try {
      final startStr = DateTime(
        start.year,
        start.month,
        start.day,
      ).toIso8601String();
      final endStr = DateTime(
        end.year,
        end.month,
        end.day,
        23,
        59,
        59,
      ).toIso8601String();

      final response = await supabase
          .from('menus')
          .select()
          .gte('scheduled_date', startStr)
          .lte('scheduled_date', endStr)
          .order('scheduled_date');

      return (response as List).map((m) => Menu.fromMap(m)).toList();
    } catch (e) {
      print('Error fetching menu range: $e');
      return [];
    }
  }

  /// Get today's menu
  Future<List<Menu>> getTodayMenu() async {
    final today = DateTime.now();
    final tomorrow = today.add(Duration(days: 1));
    return await getMenuForDateRange(today, tomorrow);
  }

  /// Get today's menu for a specific kitchen
  Future<List<Menu>> getTodayMenuForKitchen(String kitchenId) async {
    try {
      final today = DateTime.now();
      final tomorrow = today.add(Duration(days: 1));
      final startStr = DateTime(today.year, today.month, today.day).toIso8601String();
      final endStr = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 23, 59, 59).toIso8601String();

      final response = await supabase
          .from('menus')
          .select()
          .eq('kitchen_id', kitchenId)
          .gte('scheduled_date', startStr)
          .lte('scheduled_date', endStr)
          .order('scheduled_date');

      return (response as List).map((m) => Menu.fromMap(m)).toList();
    } catch (e) {
      print('Error fetching today menu for kitchen $kitchenId: $e');
      return [];
    }
  }
}