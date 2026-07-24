import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tiffynz/services/catalog_service.dart';
import 'package:tiffynz/models/extra_item.dart';
import 'package:tiffynz/models/cart_item.dart';
import 'package:tiffynz/providers/cart_provider.dart';
import 'cart.dart';

class AddMorePage extends ConsumerStatefulWidget {
  const AddMorePage({super.key});

  @override
  ConsumerState<AddMorePage> createState() => _AddMorePageState();
}

class _AddMorePageState extends ConsumerState<AddMorePage> {
  final catalogService = CatalogService();
  List<ExtraItemModel> _extraItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadExtraItems();
  }

  Future<void> _loadExtraItems() async {
    try {
      final items = await catalogService.getExtraItems();
      setState(() {
        _extraItems = items;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading extra items: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartItemCount = ref.watch(cartProvider.notifier).itemCount;
    final cartTotal = ref.watch(cartProvider.notifier).totalAmount;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Add Extra Items"),
        backgroundColor: Colors.white,
        elevation: 0,
      ),

      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                   Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CartPage()),
                  );
                },
                child: Text("View Cart ($cartItemCount)"),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                onPressed: () {
                   Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CartPage()),
                  );
                },
                child: Text("Order Now (₹$cartTotal)"),
              ),
            ),
          ],
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFFDF4E3),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Order closes soon",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          "Last chance to add items",
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade300,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      "1h 30m",
                      style: TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),

            Expanded(
              child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Colors.green))
                : _extraItems.isEmpty
                  ? const Center(child: Text("No extra items available"))
                  : ListView.builder(
                      itemCount: _extraItems.length,
                      itemBuilder: (context, index) {
                        final item = _extraItems[index];
                        return ExtraItem(
                          item: item,
                          onAdd: () {
                            ref.read(cartProvider.notifier).addItem(CartItem.fromExtraItem(item));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("${item.name} added to cart")),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class ExtraItem extends StatelessWidget {
  final ExtraItemModel item;
  final VoidCallback onAdd;

  const ExtraItem({
    super.key,
    required this.item,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 86,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: Colors.green.shade300),
      ),
      child: Row(
        children: [
          Transform.translate(
            offset: const Offset(-6, 0),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)],
              ),
              child: ClipOval(
                child: Image.asset(
                  item.image,
                  height: 68,
                  width: 68,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 2, right: 14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    item.subtitle,
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    "₹${item.price}",
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: GestureDetector(
              onTap: onAdd,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(7),
                  child: Icon(Icons.add, color: Colors.white, size: 20),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
