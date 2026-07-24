import 'package:flutter/material.dart';
import 'package:tiffynz/services/menu_service.dart';
import 'package:tiffynz/models/menu.dart';
import 'cart.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tiffynz/providers/cart_provider.dart';
import 'package:tiffynz/models/cart_item.dart';

class MenuCalendarPage extends ConsumerStatefulWidget {
  const MenuCalendarPage({super.key});

  @override
  ConsumerState<MenuCalendarPage> createState() => _MenuCalendarPageState();
}

class _MenuCalendarPageState extends ConsumerState<MenuCalendarPage> {
  final  _supabaseService = MenuService();
  DateTime _currentWeekStart = DateTime.now().subtract(Duration(days: DateTime.now().weekday - 1));
  List<Menu> _weeklyMenus = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadWeeklyMenu();
  }

  Future<void> _loadWeeklyMenu() async {
  if (!mounted) return;

  setState(() => _isLoading = true);

  final start = DateTime(
    _currentWeekStart.year,
    _currentWeekStart.month,
    _currentWeekStart.day,
  );

  final end = start.add(const Duration(days: 6));

  try {
    final menus =
        await _supabaseService.getMenuForDateRange(start, end);

    if (!mounted) return;

    setState(() {
      _weeklyMenus = menus;
      _isLoading = false;
    });
  } catch (e) {
    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });

    debugPrint('Error loading weekly menu: $e');
  }
}

  void _nextWeek() {
    if (!mounted) return;
    setState(() {
      _currentWeekStart = _currentWeekStart.add(const Duration(days: 7));
    });
    _loadWeeklyMenu();
  }

  void _prevWeek() {
    if (!mounted) return;
    setState(() {
      _currentWeekStart = _currentWeekStart.subtract(const Duration(days: 7));
    });
    _loadWeeklyMenu();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: _prevWeek,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new, size: 14),
                    ),
                  ),

                  Text(
                    "Week of ${DateFormat('MMM d').format(_currentWeekStart)}",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  GestureDetector(
                    onTap: _nextWeek,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.arrow_forward_ios, size: 14),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (i) {
                  final dayDate = _currentWeekStart.add(Duration(days: i));
                  final dayName = DateFormat('E').format(dayDate);
                  final isSunday = dayDate.weekday == DateTime.sunday;
                  final menuForDay = _weeklyMenus.firstWhere(
                    (m) => m.scheduledDate.day == dayDate.day &&
                           m.scheduledDate.month == dayDate.month &&
                           m.scheduledDate.year == dayDate.year,
                    orElse: () => Menu(
                      title: "", menutype: "", items: [], price: 0, addons: [],
                      isVeg: true, isSpecial: false, scheduledDate: dayDate,kitchenId: "",
                      createdAt: DateTime.now(), updatedAt: DateTime.now()
                    )
                  );
                  final hasMenu = menuForDay.title.isNotEmpty;
                  final isSpecial = menuForDay.isSpecial;

                  return Container(
                    width: 44,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isSunday ? Colors.red.shade50 : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: dayDate.day == DateTime.now().day &&
                               dayDate.month == DateTime.now().month &&
                               dayDate.year == DateTime.now().year
                            ? Colors.green
                            : Colors.grey.shade300,
                        width: dayDate.day == DateTime.now().day ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          dayName,
                          style: TextStyle(
                            fontSize: 10,
                            color: isSunday ? Colors.red : Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          dayDate.day.toString(),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isSunday ? Colors.red : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (isSunday)
                          const Text("✕", style: TextStyle(color: Colors.red, fontSize: 14))
                        else if (!hasMenu)
                          Icon(Icons.circle, size: 8, color: Colors.grey.shade300)
                        else
                          Icon(Icons.circle, size: 8, color: isSpecial ? Colors.orange : Colors.green),
                      ],
                    ),
                  );
                }),
              ),

              const SizedBox(height: 20),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Legend",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: const [
                              Icon(Icons.circle, color: Colors.green, size: 10),
                              SizedBox(width: 6),
                              Text("Available"),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Row(
                            children: const [
                              Icon(Icons.circle, color: Colors.orange, size: 10),
                              SizedBox(width: 6),
                              Text("Special"),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Icon(Icons.circle, color: Colors.grey.shade400, size: 10),
                              const SizedBox(width: 6),
                              const Text("Not Published"),
                            ],
                          ),
                        ),
                        const Expanded(
                          child: Row(
                            children: [
                              Text("✕", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                              SizedBox(width: 6),
                              Text("Skipped"),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          const Text(
            "Today's Menu",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.green))
              : _weeklyMenus.isEmpty
                ? const Center(child: Text("No menu published for this week"))
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 6, bottom: 120),
                    itemCount: _weeklyMenus.length,
                    itemBuilder: (context, index) {
                      final menu = _weeklyMenus[index];
                      return MenuItem(menu: menu);
                    },
                  ),
          )
        ],
      ),
    );
  }
}

class MenuItem extends ConsumerWidget {
  final Menu menu;

  const MenuItem({
    super.key,
    required this.menu,
  });

  void showMealDetailsBottomSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return MealDetailsBottomSheet(menu: menu);
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateStr = DateFormat('EEE, d MMM').format(menu.scheduledDate);

    return GestureDetector(
      onTap: () => showMealDetailsBottomSheet(context, ref),
      child: Container(
        height: 84,
        margin: const EdgeInsets.only(bottom: 18),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: Colors.green.shade300),
        ),
        child: Row(
          children: [
            Transform.translate(
              offset: const Offset(-8, 0),
              child: Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 8)],
                ),
                child: ClipOval(
                  child: Image.asset(
                    "assets/images/paneer_butter.png",
                    height: 100,
                    width: 100,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 2, right: 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            menu.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        if (menu.isSpecial)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.orange,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              "Special",
                              style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "$dateStr . ${menu.menutype}",
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MealDetailsBottomSheet extends ConsumerWidget {
  final Menu menu;

  const MealDetailsBottomSheet({
    super.key,
    required this.menu,
  });

  Widget buildIncluded(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          const Icon(Icons.check, color: Colors.green, size: 18),
          const SizedBox(width: 10),
          Text(text),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: const EdgeInsets.all(18),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Meal Details",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.green.shade300),
            ),
            child: Row(
              children: [
                ClipOval(
                  child: Image.asset(
                    "assets/images/paneer_butter.png",
                    height: 90,
                    width: 90,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        menu.title,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        DateFormat('EEE, d MMM').format(menu.scheduledDate),
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: menu.isSpecial ? Colors.orange.shade100 : Colors.green.shade100,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          menu.menutype,
                          style: TextStyle(
                            color: menu.isSpecial ? Colors.orange : Colors.green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            "What's Included",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          ...menu.items.map((item) => buildIncluded(item)),
          if (menu.addons.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text("Add-ons", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ...menu.addons.map((addon) => buildIncluded(addon)),
          ],
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    ref.read(cartProvider.notifier).addItem(CartItem.fromMenu(menu));
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("${menu.title} added to cart")),
                    );
                  },
                  child: const Text("Add to Cart"),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  onPressed: () {
                    ref.read(cartProvider.notifier).addItem(CartItem.fromMenu(menu));
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const CartPage()),
                    );
                  },
                  child: const Text("Order Now", style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}