import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tiffynz/services/catalog_service.dart';
import 'package:tiffynz/services/menu_service.dart';
import 'package:tiffynz/services/order_service.dart';
import 'package:tiffynz/models/specialoffer.dart';
import 'package:tiffynz/models/order.dart';
import 'package:tiffynz/models/menu.dart';
import 'addmore.dart';
import 'menucalender.dart';
import 'track_order.dart';
import 'package:tiffynz/services/stats_service.dart';
import 'package:tiffynz/components/pages/chooseplan.dart';
import 'package:tiffynz/models/subscription_plan.dart';
import 'package:tiffynz/models/user_stats.dart';
import 'package:tiffynz/services/subscription_service.dart';
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final  _subscriptionService = SubscriptionService();
  final _catalogService = CatalogService();
  final _menuService = MenuService();
  final _statsService = StatsService();
  final _orderService = OrderService();
  List<SpecialOffer> _specialOffers = [];
  List<Order> _todayOrders = [];
  List<Order> _weeklyMeals = [];
  List<Menu> _weeklyMenus = [];
  late SubscriptionPlan _Plan;
  bool _isLoading = true;
  int _selectedTodayOrderIndex = 0;
  String? plantype = "";
  UserStats? _userStats;
  DateTime get _currentWeekStart {
    final now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
  }

  @override
  void initState() {
    super.initState();
    _loadPlans();
    _loadData();
  }
  
  Future<void> _loadPlans() async {
    try {
      final plans = await _subscriptionService.getSubscriptionPlans();
      setState(() {
        _Plan = plans[0];
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading plans: $e');
      setState(() => _isLoading = false);
    }
  }
  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final userstats = await _statsService.getUserStats(user!.id);
      plantype = userstats?.planType.toString();
      if (user != null) {
        final results = await Future.wait([
          _catalogService.getSpecialOffers(),
          _orderService.getTodayMeals(user.id),
          _orderService.getWeeklyMeals(user.id),
          _menuService.getTodayMenu(),
        ]);

        setState(() {
          _specialOffers = results[0] as List<SpecialOffer>;
          _todayOrders = results[1] as List<Order>;
          _weeklyMeals = results[2] as List<Order>;
          _weeklyMenus = results[3] as List<Menu>;
          _userStats = userstats;
          if (_selectedTodayOrderIndex >= _todayOrders.length) {
            _selectedTodayOrderIndex = 0;
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading homepage data: $e');
      setState(() => _isLoading = false);
    }
  }

  bool _isSameDate(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  Menu? _menuForDate(DateTime date) {
    for (final menu in _weeklyMenus) {
      if (_isSameDate(menu.scheduledDate, date)) {
        return menu;
      }
    }
    return null;
  }


  bool _hasActiveSubscription() {
    final planType = _userStats?.planType?.trim().toLowerCase() ?? '';
    final status = _userStats?.subscriptionStatus?.trim().toLowerCase() ?? '';

    return planType.isNotEmpty &&
        planType != 'n/a' &&
        planType != 'none' &&
        (status.isEmpty || status == 'active');
  }

  DateTime? _timeToday(String? timeText) {
    if (timeText == null || timeText.trim().isEmpty) return null;

    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*([AaPp][Mm])$')
        .firstMatch(timeText.trim());
    if (match == null) return null;

    var hour = int.tryParse(match.group(1) ?? '') ?? 0;
    final minute = int.tryParse(match.group(2) ?? '') ?? 0;
    final period = (match.group(3) ?? '').toUpperCase();

    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;

    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  ({String mealType, String time})? _upcomingSubscriptionMeal() {
    if (!_hasActiveSubscription()) return null;

    final options = <({String mealType, String time, DateTime dateTime})>[];
    final lunchTime = _timeToday(_userStats?.lunchTime);
    final dinnerTime = _timeToday(_userStats?.dinnerTime);

    if (lunchTime != null && _userStats?.lunchTime != null) {
      options.add((
        mealType: 'Lunch',
        time: _userStats!.lunchTime!,
        dateTime: lunchTime,
      ));
    }
    if (dinnerTime != null && _userStats?.dinnerTime != null) {
      options.add((
        mealType: 'Dinner',
        time: _userStats!.dinnerTime!,
        dateTime: dinnerTime,
      ));
    }

    if (options.isEmpty) return null;

    final now = DateTime.now();
    options.sort((a, b) => a.dateTime.compareTo(b.dateTime));

    for (final option in options) {
      if (option.dateTime.isAfter(now)) {
        return (mealType: option.mealType, time: option.time);
      }
    }

    return (mealType: options.first.mealType, time: options.first.time);
  }

  Menu? _menuForMealType(String mealType) {
    final normalizedMeal = mealType.toLowerCase();

    for (final menu in _weeklyMenus) {
      if (_isSameDate(menu.scheduledDate, DateTime.now()) &&
          menu.menutype.toLowerCase().contains(normalizedMeal)) {
        return menu;
      }
    }

    return null;
  }

  Future<void> _skipUpcomingSubscriptionMeal(String mealType, Menu? menu) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    Order? matchingOrder;
    for (final order in _todayOrders) {
      final orderText = '${order.mealName} ${order.description}'.toLowerCase();
      final matchesMealType = orderText.contains(mealType.toLowerCase());
      final matchesMenu = menu != null &&
          (order.mealName.toLowerCase().contains(menu.title.toLowerCase()) ||
              order.description.toLowerCase().contains(menu.title.toLowerCase()));

      if (!order.isSkipped &&
          order.status != 'Delivered' &&
          (matchesMealType || matchesMenu)) {
        matchingOrder = order;
        break;
      }
    }

    if (matchingOrder != null) {
      await _orderService.skipTodayMeal(user.id, matchingOrder.id);
    } else {
      await _statsService.incrementMealsSkipped(user.id);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$mealType skipped for today')),
    );
    _loadData();
  }

  bool _isUpcomingMealSkipped(String mealType, Menu? menu) {
    for (final order in _todayOrders) {
      final orderText = '${order.mealName} ${order.description}'.toLowerCase();
      final matchesMealType = orderText.contains(mealType.toLowerCase());
      final matchesMenu = menu != null &&
          (order.mealName.toLowerCase().contains(menu.title.toLowerCase()) ||
              order.description.toLowerCase().contains(menu.title.toLowerCase()));

      if ((matchesMealType || matchesMenu) && order.isSkipped) {
        return true;
      }
    }
    return false;
  }

  Widget _buildSubscriptionTimingCard() {
    final upcomingMeal = _upcomingSubscriptionMeal();
    if (upcomingMeal == null) return const SizedBox.shrink();

    final menu = _menuForMealType(upcomingMeal.mealType);
    final title = menu?.title ?? '${upcomingMeal.mealType} meal';
    final description = menu == null || menu.items.isEmpty
        ? 'Scheduled subscription meal'
        : menu.items.join(', ');
    final isSkipped = _isUpcomingMealSkipped(upcomingMeal.mealType, menu);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isSkipped ? Colors.grey.shade200 : Colors.green.shade50,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isSkipped ? Colors.grey : Colors.green, width: 1.5),
      ),
      child: Opacity(
        opacity: isSkipped ? 0.6 : 1.0,
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color.fromARGB(66, 249, 246, 246),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: const ClipOval(
                    child: Image(
                      image: AssetImage('assets/images/paneer_butter.png'),
                      height: 90,
                      width: 90,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              upcomingMeal.mealType,
                              style: TextStyle(
                                color: Colors.green.shade700,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          _orderMeta(Icons.access_time, upcomingMeal.time),
                          _orderMeta(Icons.event_available, 'Subscription'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (!isSkipped) ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey.shade200,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () => _skipUpcomingSubscriptionMeal(
                        upcomingMeal.mealType,
                        menu,
                      ),
                      child: const Text(
                        'Skip Today',
                        style: TextStyle(color: Colors.black87),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AddMorePage(),
                          ),
                        );
                      },
                      child: const Text(
                        '+ Add Extras',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  "Today's meal skipped",
                  style: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget buildStep(bool active) {
    return Container(
      height: 22,
      width: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? Colors.green : Colors.white,
        border: Border.all(color: Colors.green, width: 2),
      ),
      child: active
          ? const Center(
              child: CircleAvatar(radius: 4, backgroundColor: Colors.white),
            )
          : null,
    );
  }



  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Colors.green)),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 15),
              if(_Plan.title.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromARGB(31, 250, 248, 248),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _Plan.title,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              Text(
                                "${_Plan.price}",
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text('Upgrade your subscription anytime.',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ..._Plan.features.map((feature) => Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.check_circle,
                                            size: 14,
                                            color:  Colors.green.shade600,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              feature,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    )),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const ChoosePlanPage(),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              minimumSize: const Size(110, 38),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            child: const Text(
                              "Upgrade Plan",
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 6),

              /// Special Offer Section
              if (_specialOffers.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(
                        color: Color.fromARGB(31, 250, 248, 248),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _specialOffers[0].title,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _specialOffers[0].subtitle,
                              style: TextStyle(
                                color: Colors.green.shade600,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _specialOffers[0].description,
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton(
                              onPressed: () {},
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                minimumSize: const Size(110, 38),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                              child: const Text(
                                "Order Now",
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Image.network(
                        _specialOffers[0].imageUrl,
                        height: 140,
                        width: 140,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            Image.asset(
                              "assets/images/specialoffer.png",
                              height: 140,
                              width: 140,
                              fit: BoxFit.contain,
                            ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 15),

              /// Today's Meal Section
              if (_todayOrders.isNotEmpty) _buildTodayOrdersSection(context),

              const SizedBox(height: 10),
              // Row(
              //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
              //   children: [
              //     const Text(
              //       "This Week",
              //       style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              //     ),
              //     Text(
              //       "${DateFormat('MMM d').format(_currentWeekStart)} - ${DateFormat('MMM d').format(_currentWeekStart.add(const Duration(days: 6)))}",
              //       style: TextStyle(
              //         color: Colors.grey.shade600,
              //         fontSize: 12,
              //         fontWeight: FontWeight.w500,
              //       ),
              //     ),
              //   ],
              // ),

              // const SizedBox(height: 14),

              // Row(
              //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
              //   children: List.generate(7, (i) {
              //     final now = DateTime.now();
              //     final dayDate = _currentWeekStart.add(Duration(days: i));

              //     final isSelected = _isSameDate(dayDate, now);
              //     final isSunday = dayDate.weekday == DateTime.sunday;
              //     final menu = _menuForDate(dayDate);
              //     final hasMenu = menu != null;

              //     bool isDelivered = _weeklyMeals.any(
              //       (m) =>
              //           _isSameDate(m.createdAt, dayDate) &&
              //           m.status == "Delivered",
              //     );

              //     return Container(
              //       width: 40,
              //       padding: const EdgeInsets.symmetric(vertical: 10),
              //       decoration: BoxDecoration(
              //         color: isSelected
              //             ? Colors.green
              //             : isSunday
              //             ? Colors.red.shade50
              //             : Colors.green.shade50,
              //         borderRadius: BorderRadius.circular(12),
              //         border: Border.all(
              //           color: isSelected
              //               ? Colors.green
              //               : isSunday
              //               ? Colors.red.shade100
              //               : Colors.green.shade200,
              //         ),
              //       ),
              //       child: Column(
              //         children: [
              //           Text(
              //             DateFormat('E').format(dayDate),
              //             style: TextStyle(
              //               fontSize: 11,
              //               color: isSelected
              //                   ? Colors.white70
              //                   : isSunday
              //                   ? Colors.red
              //                   : Colors.black54,
              //             ),
              //           ),
              //           const SizedBox(height: 6),
              //           Text(
              //             dayDate.day.toString(),
              //             style: TextStyle(
              //               fontSize: 20,
              //               fontWeight: FontWeight.bold,
              //               color: isSelected
              //                   ? Colors.white
              //                   : isSunday
              //                   ? Colors.red
              //                   : Colors.black87,
              //             ),
              //           ),
              //           const SizedBox(height: 4),
              //           if (isSunday)
              //             Icon(
              //               Icons.close,
              //               size: 14,
              //               color: isSelected ? Colors.white : Colors.red,
              //             )
              //           else if (isDelivered)
              //             Icon(
              //               Icons.check,
              //               size: 14,
              //               color: isSelected ? Colors.white : Colors.green,
              //             )
              //           else if (hasMenu)
              //             Icon(
              //               Icons.circle,
              //               size: 9,
              //               color: menu.isSpecial
              //                   ? Colors.orange
              //                   : isSelected
              //                   ? Colors.white
              //                   : Colors.green,
              //             )
              //           else
              //             Icon(
              //               Icons.circle,
              //               size: 8,
              //               color: isSelected
              //                   ? Colors.white54
              //                   : Colors.grey.shade300,
              //             ),
              //         ],
              //       ),
              //     );
              //   }),
              // ),

              // const SizedBox(height: 20),

              // Row(
              //   children: [
              //     _legendDot(Colors.green, "Menu"),
              //     const SizedBox(width: 16),
              //     _legendDot(Colors.orange, "Special"),
              //     const SizedBox(width: 16),
              //     _legendDot(Colors.red, "Closed"),
              //   ],
              // ),

              // const SizedBox(height: 18),

              if (_hasActiveSubscription()) ...[
                _buildSubscriptionTimingCard(),
                const SizedBox(height: 12),
              ],

              const Text(
                "Today's Menu",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 12),

              if (_weeklyMenus.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.shade200,
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.restaurant_menu,
                          size: 40,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "No menu published for today",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              "We're updating the menu. Check back soon for fresh meals and new offers.",
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                ..._weeklyMenus.map((menu) => MenuItem(menu: menu)),

              const SizedBox(height: 15),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTodayOrdersSection(BuildContext context) {
    final activeOrders = _todayOrders
        .where((order) => !order.isSkipped && order.status != "Delivered")
        .toList();
    final visibleOrders = activeOrders.isEmpty ? _todayOrders : activeOrders;
    final selectedIndex = _selectedTodayOrderIndex >= visibleOrders.length
        ? 0
        : _selectedTodayOrderIndex;
    final hasMultipleOrders = visibleOrders.length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Today's Orders",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            if (hasMultipleOrders)
              Text(
                "${selectedIndex + 1}/${visibleOrders.length}",
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (hasMultipleOrders)
          Column(
            children: [
              SizedBox(
                height: 315,
                child: PageView.builder(
                  itemCount: visibleOrders.length,
                  onPageChanged: (index) {
                    setState(() {
                      _selectedTodayOrderIndex = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _buildTodayOrderCard(
                        context,
                        visibleOrders[index],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(visibleOrders.length, (index) {
                  final isActive = index == selectedIndex;
                  return Container(
                    height: 8,
                    width: isActive ? 18 : 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: isActive ? Colors.green : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  );
                }),
              ),
            ],
          )
        else
          _buildTodayOrderCard(context, visibleOrders.first),
      ],
    );
  }

  Widget _buildTodayOrderCard(BuildContext context, Order order) {
    final isPreparing = order.status == "Preparing";
    final isOnTheWay = order.status == "On The Way";
    final isDelivered = order.status == "Delivered";

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: order.isSkipped ? Colors.grey.shade200 : Colors.green.shade50,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: order.isSkipped ? Colors.grey : Colors.green,
          width: 1.5,
        ),
      ),
      child: Opacity(
        opacity: order.isSkipped ? 0.6 : 1.0,
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color.fromARGB(66, 249, 246, 246),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: const ClipOval(
                    child: Image(
                      image: AssetImage("assets/images/paneer_butter.png"),
                      height: 90,
                      width: 90,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              order.mealName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (!order.isSkipped && !isDelivered)
                            OutlinedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        TrackOrderPage(order: order),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.green,
                                side: BorderSide(color: Colors.green.shade300),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 0,
                                ),
                                minimumSize: const Size(0, 30),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text(
                                "Track",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        order.description,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: [
                          _orderMeta(Icons.location_on, order.location),
                          _orderMeta(Icons.access_time, order.timeSlot),
                          _orderMeta(Icons.receipt_long, order.price),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            if (!order.isSkipped) ...[
              Row(
                children: [
                  Expanded(
                    child: Divider(color: Colors.green.shade300, thickness: 2),
                  ),
                  buildStep(isPreparing || isOnTheWay || isDelivered),
                  Expanded(
                    child: Divider(
                      color: isOnTheWay || isDelivered
                          ? Colors.green.shade300
                          : Colors.grey.shade300,
                      thickness: 2,
                    ),
                  ),
                  buildStep(isOnTheWay || isDelivered),
                  Expanded(
                    child: Divider(
                      color: isDelivered
                          ? Colors.green.shade300
                          : Colors.grey.shade300,
                      thickness: 2,
                    ),
                  ),
                  buildStep(isDelivered),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: const [
                  Expanded(
                    child: Text(
                      "Preparing",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      "On The Way",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      "Delivered",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              // Row(
              //   children: [
              //     Expanded(
              //       child: ElevatedButton(
              //         style: ElevatedButton.styleFrom(
              //           backgroundColor: Colors.grey.shade200,
              //           elevation: 0,
              //           shape: RoundedRectangleBorder(
              //             borderRadius: BorderRadius.circular(8),
              //           ),
              //         ),
              //         onPressed: () async {
              //           final user = Supabase.instance.client.auth.currentUser;
              //           if (user != null) {
              //             await _orderService.skipTodayMeal(user.id, order.id);
              //             _loadData();
              //           }
              //         },
              //         child: const Text(
              //           "Skip Today",
              //           style: TextStyle(color: Colors.black87),
              //         ),
              //       ),
              //     ),
              //     const SizedBox(width: 10),
                  // Expanded(
                  //   child: ElevatedButton(
                  //     style: ElevatedButton.styleFrom(
                  //       backgroundColor: Colors.green,
                  //       shape: RoundedRectangleBorder(
                  //         borderRadius: BorderRadius.circular(8),
                  //       ),
                  //     ),
                  //     onPressed: () {
                  //       Navigator.push(
                  //         context,
                  //         MaterialPageRoute(
                  //           builder: (context) => const AddMorePage(),
                  //         ),
                  //       );
                  //     },
                  //     child: const Text(
                  //       "+ Add Extras",
                  //       style: TextStyle(color: Colors.white),
                  //     ),
                  //   ),
                  // ),
            //     ],
            //   ),
            // ] else ...[
            //   const Padding(
            //     padding: EdgeInsets.symmetric(vertical: 10),
            //     child: Text(
            //       "Today's meal skipped",
            //       style: TextStyle(
            //         color: Colors.grey,
            //         fontWeight: FontWeight.bold,
            //       ),
            //     ),
            //   ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _orderMeta(IconData icon, String text) {
    final maxWidth = MediaQuery.of(context).size.width * 0.6;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: Colors.grey.shade700),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              softWrap: true,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 9, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
        ),
      ],
    );
  }
}
