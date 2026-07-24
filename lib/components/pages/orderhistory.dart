import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tiffynz/services/order_service.dart';
import 'package:tiffynz/models/order.dart';
import 'package:intl/intl.dart';
import 'track_order.dart';

class OrderHistoryPage extends ConsumerStatefulWidget {
  const OrderHistoryPage({super.key});

  @override
  ConsumerState<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends ConsumerState<OrderHistoryPage> {
  final  _supabaseService = OrderService();
  List<Order> _orders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      try {
        final orders = await _supabaseService.getAllOrders(user.id);
        setState(() {
          _orders = orders;
          _isLoading = false;
        });
      } catch (e) {
        setState(() => _isLoading = false);
      }
    } else {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          /// Top stats
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              StatBox(_orders.length.toString(), "Meals", Colors.green),
              StatBox(
                "₹${_orders.fold(0, (sum, o) => sum + int.parse(o.price.replaceAll('₹', '')))}",
                "Spent",
                Colors.orange,
              ),
              StatBox(
                _orders.where((o) => o.isSkipped).length.toString(),
                "Skipped",
                Colors.red,
              ),
            ],
          ),

          const SizedBox(height: 15),

          /// List
          Expanded(
            child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.green))
              : _orders.isEmpty
                ? const Center(child: Text("No order history found"))
                : ListView.builder(
                    itemCount: _orders.length,
                    itemBuilder: (context, index) {
                      final order = _orders[index];
                      return OrderCard(
                        order: order,
                        rated: false,
                      );
                    },
                  ),
          ),

        ],
      ),
    );
  }
}

/// Stat Box
class StatBox extends StatelessWidget {
  final String value;
  final String label;
  final Color color;

  const StatBox(this.value, this.label, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 5),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(10),
          color: Colors.white,
        ),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
            Text(label),
          ],
        ),
      ),
    );
  }
}

/// Order Card
class OrderCard extends StatelessWidget {
  final Order order;
  final bool rated;

  const OrderCard({
    super.key,
    required this.order,
    required this.rated,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Column(
        children: [
          /// Top row
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  "assets/images/specialoffer.png",
                  height: 55,
                  width: 55,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.mealName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      DateFormat('MMM d, h:mm a').format(order.createdAt),
                      style: const TextStyle(color: Colors.grey),
                    ),
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(order.status, style: const TextStyle(fontSize: 10)),
                    ),
                  ],
                ),
              ),
              Text(order.price, style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),

          const SizedBox(height: 10),
          const Divider(),

          /// Rating row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (order.status == "Delivered")
                Row(
                  children: List.generate(
                    5,
                    (i) => const Icon(Icons.star, size: 16, color: Colors.orange),
                  ),
                )
              else
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TrackOrderPage(order: order),
                      ),
                    );
                  },
                  icon: const Icon(Icons.track_changes, size: 16),
                  label: const Text("Track Live"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                ),
              Text(
                order.status == "Delivered"
                    ? (rated ? "Rated" : "Rate your meal")
                    : "In Progress",
                style: TextStyle(
                  color: order.status == "Delivered"
                      ? (rated ? Colors.green : Colors.grey)
                      : Colors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
