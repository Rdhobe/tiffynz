import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tiffynz/components/widgets/address_selection_dialog.dart';
import 'package:tiffynz/providers/address_provider.dart';
import 'package:tiffynz/providers/cart_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tiffynz/models/cart_item.dart';
import 'package:tiffynz/models/saved_address.dart';
import 'package:tiffynz/models/user_stats.dart';
import 'package:tiffynz/services/razorpay_service.dart';
import 'package:tiffynz/services/wallet_service.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:tiffynz/services/catalog_service.dart';
import 'package:tiffynz/services/location_service.dart';
import 'addmore.dart';
import 'coupons.dart';
import "package:tiffynz/services/order_service.dart";
import 'package:tiffynz/components/pages/ordersucess.dart';

class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key});

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage> {
  final  _supabaseService = OrderService();
  final CatalogService _catalogService = CatalogService();
  final WalletService _walletService = WalletService();
  final LocationService _locationService = LocationService();
  late RazorpayService razorpayService;
  int vegQty = 1;
  String selectedPayment = "cod";
  int paneerQty = 1;
  String? selectedCoupon;
  double discount = 0;
  UserStats? _walletStats;
  bool _isPlacingOrder = false;
  @override
  void initState() {
    super.initState();
    _loadWalletBalance();

    razorpayService = RazorpayService(
      onSuccess: () async {
        final user = Supabase.instance.client.auth.currentUser;
        if (user == null) return;

        final cartItems = ref.read(cartProvider);
        final address = ref.read(addressProvider).selectedAddress;
        final totalAmount = ref.read(cartProvider.notifier).totalAmount + 40;
        final orderId = await _createCartOrder(
          user: user,
          cartItems: cartItems,
          address: address,
          totalAmount: totalAmount,
        );

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Payment Successful"),
            backgroundColor: Colors.green,
          ),
        );

        await _finishOrder(orderId, totalAmount);
      },

      onError: (message) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      },

      onExternalWallet: (wallet) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("External Wallet: $wallet")));
      },
    );
  }

  @override
  void dispose() {
    razorpayService.dispose();
    super.dispose();
  }

  Future<void> _loadWalletBalance() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    final stats = await _walletService.getWalletBalance(user.id);
    if (!mounted) return;

    setState(() {
      _walletStats = stats;
    });
  }

  Future<String> _createCartOrder({
    required User user,
    required List<CartItem> cartItems,
    required SavedAddress? address,
    required int totalAmount,
    String? orderId,
  }) async {
    final kitchenId = await _nearestKitchenId(address);

    return _supabaseService.createOrder(
      uid: user.id,
      mealName: cartItems.map((e) => e.name).join(", "),
      description: cartItems.map((e) => "${e.quantity} x ${e.name}").join(", "),
      location: address?.fullAddress ?? "Address not available",
      timeSlot: "ASAP",
      price: totalAmount.toString(),
      kitchenId: kitchenId,
      orderId: orderId,
    );
  }

  Future<void> _finishOrder(String orderId, int totalAmount) async {
    ref.read(cartProvider.notifier).clearCart();
    await _loadWalletBalance();

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => OrderSuccessPage(
          orderId: orderId,
          amount: totalAmount,
        ),
      ),
    );
  }
  Future<void> _placeorder() async {
    if (_isPlacingOrder) return;

    setState(() {
      _isPlacingOrder = true;
    });

    try {
      final user = Supabase.instance.client.auth.currentUser;

      if (user == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Please login first")));
        return;
      }

      final cartItems = ref.read(cartProvider);
      final address = ref.read(addressProvider).selectedAddress;

      if (cartItems.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Cart is empty")));
        return;
      }

      if (address == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please select a delivery address")),
        );
        return;
      }

      final totalAmount = ref.read(cartProvider.notifier).totalAmount + 40;

      if (selectedPayment == "cod") {
        final orderId = await _createCartOrder(
          user: user,
          cartItems: cartItems,
          address: address,
          totalAmount: totalAmount,
        );
        await _finishOrder(orderId, totalAmount);
        return;
      }

      if (selectedPayment == "wallet") {
        final walletStats = await _walletService.getWalletBalance(user.id);

        if (walletStats.walletBalance < totalAmount) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Insufficient wallet balance. Available: \u20B9${walletStats.walletBalance.toStringAsFixed(0)}",
              ),
            ),
          );
          setState(() {
            _walletStats = walletStats;
          });
          return;
        }

        final orderId = "ORD-${DateTime.now().microsecondsSinceEpoch}";
        final debited = await _walletService.deductFromWallet(
          user.id,
          totalAmount.toDouble(),
          "Order Payment",
          orderId: orderId,
        );

        if (!debited) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Unable to use wallet balance")),
          );
          await _loadWalletBalance();
          return;
        }

        final createdOrderId = await _createCartOrder(
          user: user,
          cartItems: cartItems,
          address: address,
          totalAmount: totalAmount,
          orderId: orderId,
        );
        await _finishOrder(createdOrderId, totalAmount);
        return;
      }

      razorpayService.startPayment(
        amount: totalAmount,
        name: "Tiffynz",
        description: "Food Order",
        contact: user.phone,
        email: user.email,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) {
        setState(() {
          _isPlacingOrder = false;
        });
      }
    }
  }

Future<void> _changeAddress() async {
  final addressState = ref.read(addressProvider);
  
  final selected = await showDialog<SavedAddress>(
    context: context,
    builder: (dialogContext) => AddressSelectionDialog(
      onAddressSelected: (address) {
        Navigator.pop(dialogContext, address);
      },
    ),
  );

  if (selected != null) {
    ref.read(addressProvider.notifier).selectAddress(selected);
  }
}

  Future<String?> _nearestKitchenId(SavedAddress? address) async {
    if (address == null || !address.hasCoordinates) return null;
    final pos = LatLng(address.latitude, address.longitude);
    try {
      final kitchens = await _catalogService.getKitchens();
      final kitchen = await _locationService.getNearestKitchenByRoad(pos, kitchens);
      return kitchen?.id;
    } catch (_) {
      return null;
    }
  }


  Widget item({required CartItem cartItem}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 6)],
            ),
            child: ClipOval(
              child: Image.asset(
                "assets/images/paneer_butter.png", // Use fallback
                height: 72,
                width: 72,
                fit: BoxFit.cover,
              ),
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cartItem.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  "₹${cartItem.price}",
                  style: const TextStyle(
                    color: Colors.green,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          Container(
            decoration: BoxDecoration(
              color: Colors.green,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () {
                    ref
                        .read(cartProvider.notifier)
                        .updateQuantity(cartItem.id, cartItem.quantity - 1);
                  },
                  icon: const Icon(Icons.remove, color: Colors.white),
                ),

                Text(
                  cartItem.quantity.toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                ),

                IconButton(
                  onPressed: () {
                    ref
                        .read(cartProvider.notifier)
                        .updateQuantity(cartItem.id, cartItem.quantity + 1);
                  },
                  icon: const Icon(Icons.add, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final addressState = ref.watch(addressProvider);
    final selectedAddress = addressState.selectedAddress;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Your Cart"),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: GestureDetector(
              onTap: () {
                ref.read(cartProvider.notifier).clearCart();
              },
              child: const Text(
                "Clear Cart",
                style: TextStyle(color: Colors.red),
              ),
            ),
          ),
        ],
      ),

      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(12),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          onPressed: _isPlacingOrder ? null : _placeorder,
          child: Text(
            _isPlacingOrder
                ? "Placing order..."
                : "\u20B9${ref.watch(cartProvider.notifier).totalAmount + 40}   Proceed to Payment",
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// Address
            card(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.green,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              Icons.location_on_outlined,
              color: Colors.white,
            ),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selectedAddress?.label ?? "Delivery Address",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  addressState.currentAddressText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // edit button
          IconButton(
            onPressed: _changeAddress,
            icon: Icon(Icons.edit, color: Colors.green),
          ),
        ],
      ),
    ),
            const SizedBox(height: 10),
            card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Item from Tasty Bites",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),

                  const SizedBox(height: 18),

                  ref.watch(cartProvider).isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20.0),
                            child: Text("Your cart is empty"),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: ref.watch(cartProvider).length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            final cartItem = ref.watch(cartProvider)[index];
                            return item(cartItem: cartItem);
                          },
                        ),

                  const SizedBox(height: 24),

                  Divider(color: Colors.grey.shade300, thickness: 1),

                  const SizedBox(height: 18),

                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AddMorePage(),
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Colors.grey.shade400,
                          style: BorderStyle.solid,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Text(
                          "+ Add more from tasty bites",
                          style: TextStyle(
                            color: Colors.green,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  style: BorderStyle.values[1],
                  color: Colors.green.shade200,
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.local_offer_outlined, color: Colors.green),
                  const SizedBox(width: 10),
                  const Text("Add items worth ₹50 more for free delivery"),
                ],
              ),
            ),
            SizedBox(height: 10),

            card(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Apply Coupon"),
                  GestureDetector(
                    onTap: () async {
                      final couponCode = await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CouponsPage()),
                      );

                      if (couponCode != null) {
                        setState(() {
                          selectedCoupon = couponCode;
                        });
                      }
                    },
                    child: const Text(
                      "View Offers",
                      style: TextStyle(color: Colors.green),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            /// Bill Summary
            card(
              child: Column(
                children: [
                  row(
                    "Item Total",
                    "₹${ref.watch(cartProvider.notifier).totalAmount}",
                  ),
                  const row("Delivery Fee", "₹40"),
                  const Divider(),
                  row(
                    "Total",
                    "₹${ref.watch(cartProvider.notifier).totalAmount + 40}",
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            /// Payment
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Payment Method",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 14),

                  paymentTile(
                    title: "Cash on Delivery",
                    icon: Icons.payments_outlined,
                    value: "cod",
                  ),

                  const SizedBox(height: 10),

                  paymentTile(
                    title: "Tiffynz Wallet",
                    subtitle:
                        "\u20B9${(_walletStats?.walletBalance ?? 0).toStringAsFixed(0)} available",
                    icon: Icons.account_balance_wallet_outlined,
                    value: "wallet",
                  ),

                  const SizedBox(height: 10),

                  paymentTile(
                    title: "UPI",
                    icon: Icons.qr_code_2_outlined,
                    value: "upi",
                  ),

                  const SizedBox(height: 10),

                  paymentTile(
                    title: "Credit / Debit Card",
                    icon: Icons.credit_card_outlined,
                    value: "card",
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            /// Instructions
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Special Instructions",
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),

                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: const TextField(
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: "Add delivery notes...",
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  Widget paymentTile({
    required String title,
    required IconData icon,
    required String value,
    String? subtitle,
  }) {
    final isSelected = selectedPayment == value;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedPayment = value;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? Colors.green : Colors.grey.shade300,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? Colors.green : Colors.black54,
            ),

            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: isSelected ? Colors.green.shade700 : Colors.black87,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: isSelected ? Colors.green.shade600 : Colors.black54,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            if (isSelected)
              const Icon(Icons.check_circle, color: Colors.green, size: 20),
          ],
        ),
      ),
    );
  }
}

/// reusable row
class row extends StatelessWidget {
  final String l, r;
  const row(this.l, this.r, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(l), Text(r)],
      ),
    );
  }
}
