import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:tiffynz/components/widgets/address_selection_dialog.dart';
import 'package:tiffynz/models/cart_item.dart';
import 'package:tiffynz/models/extra_item.dart';
import 'package:tiffynz/models/kitchen.dart';
import 'package:tiffynz/models/saved_address.dart';
import 'package:tiffynz/providers/address_provider.dart';
import 'package:tiffynz/providers/cart_provider.dart';
import 'package:tiffynz/services/location_service.dart';
import 'package:tiffynz/services/catalog_service.dart';
import 'cart.dart';
import 'kitchen_menu.dart';
import 'package:tiffynz/services/cluster_service.dart';

class Ondemand extends ConsumerStatefulWidget {
  const Ondemand({super.key});

  @override
  ConsumerState<Ondemand> createState() => _OndemandState();
}

class _OndemandState extends ConsumerState<Ondemand> {
  final CatalogService _supabaseService = CatalogService();
  final LocationService _locationService = LocationService();
  final ClusterService _clusterService = ClusterService();

  List<ExtraItemModel> _items = [];
  List<Kitchen> _kitchens = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final items = await _supabaseService.getExtraItems();
      final kitchens = await _supabaseService.getKitchens();
      if (!mounted) return;

      setState(() {
        _items = items;
        _kitchens = kitchens;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load on-demand items';
        _isLoading = false;
      });
    }
  }

  Future<void> _addToCartAsync(ExtraItemModel item) async {
    final address = ref.read(addressProvider).selectedAddress;
    if (!await _isDeliverable(address)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Not deliverable to your address. Try changing address.',
          ),
        ),
      );
      return;
    }

    ref.read(cartProvider.notifier).addItem(CartItem.fromExtraItem(item));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${item.name} added to cart')));
  }

  void _addToCart(ExtraItemModel item) => _addToCartAsync(item);

  LatLng? _latLngForAddress(SavedAddress? address) {
    if (address == null || !address.hasCoordinates) return null;
    return LatLng(address.latitude, address.longitude);
  }

  List<Kitchen> _nearbyKitchens(SavedAddress? address) {
    final position = _latLngForAddress(address);
    if (position == null) return [];
    return _locationService.getNearbyKitchens(position, _kitchens);
  }

  Future<bool> _isDeliverable(SavedAddress? address) async {
    final position = _latLngForAddress(address);
    if (position == null) return false;
    return await _locationService.isDeliveryAvailableByRoad(
      position,
      _kitchens,
    );
  }

  Future<void> _changeAddress() async {
    final selected = await showDialog<SavedAddress>(
      context: context,
      builder: (dialogContext) => AddressSelectionDialog(
        onAddressSelected: (address) => Navigator.pop(dialogContext, address),
      ),
    );

    if (selected != null) {
      ref.read(addressProvider.notifier).selectAddress(selected);
    }
  }

  Future<void> _onKitchenTap(Kitchen kitchen, LatLng? addressPosition) async {
    if (addressPosition == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a delivery address first')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    double? roadKm;
    try {
      roadKm = await _locationService.getRoadDistanceKm(
        addressPosition,
        LatLng(kitchen.latitude, kitchen.longitude),
      );
    } catch (_) {
      roadKm = null;
    }

    final straightKm = _locationService.calculateDistance(
      addressPosition,
      LatLng(kitchen.latitude, kitchen.longitude),
    );

    if (!mounted) return;
    Navigator.pop(context);

    final distanceKm = roadKm ?? straightKm;

    if (distanceKm <= 6.0) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => KitchenMenuPage(kitchen: kitchen)),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(
            '${kitchen.name} is ${distanceKm.toStringAsFixed(1)} km away',
          ),
          content: const Text(
            'This kitchen is beyond the 6 km delivery radius. Would you like to join an existing cluster or create a new one?',
          ),
          actions: [
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) =>
                      const Center(child: CircularProgressIndicator()),
                );
                final success = await _clusterService.joinCluster(
  kitchenId: kitchen.id,
  addressId: ref.read(addressProvider).selectedAddress?.id,
);
                if (!mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Join request sent'
                          : 'Failed to send join request',
                    ),
                  ),
                );
              },
              child: const Text('Join Cluster'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              onPressed: () async {
                Navigator.pop(ctx);
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) =>
                      const Center(child: CircularProgressIndicator()),
                );
                final success = await _clusterService.createCluster(
                  kitchenId: kitchen.id,
                  addressId: ref.read(addressProvider).selectedAddress?.id,
                );
                if (!mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      success ? 'Cluster created' : 'Failed to create cluster',
                    ),
                  ),
                );
              },
              child: const Text('Create Cluster'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartItemCount = ref.watch(cartProvider.notifier).itemCount;
    final cartTotal = ref.watch(cartProvider.notifier).totalAmount;
    final addressState = ref.watch(addressProvider);
    final selectedAddress = addressState.selectedAddress;
    final nearbyKitchens = _nearbyKitchens(selectedAddress);
    final nearestKitchen = nearbyKitchens.isNotEmpty
        ? nearbyKitchens.first
        : null;
    final addressPosition = _latLngForAddress(selectedAddress);
    final isDeliverable = selectedAddress != null && nearestKitchen != null;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      bottomNavigationBar: cartItemCount > 0
          ? SafeArea(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Color.fromRGBO(0, 0, 0, 0.08),
                      blurRadius: 12,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CartPage()),
                  ),
                  child: Text(
                    'View Cart ($cartItemCount)  •  ₹$cartTotal',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            )
          : null,
      body: RefreshIndicator(
        color: Colors.green,
        onRefresh: _loadItems,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 210,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                ),
                clipBehavior: Clip.antiAlias,
                child: _OnDemandMap(
                  address: selectedAddress,
                  addressPosition: addressPosition,
                  kitchens: nearbyKitchens,
                  onChangeAddress: _changeAddress,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: const Text(
                        'Kitchens',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 100,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: _kitchens.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final kitchen = _kitchens[index];
                          final distanceKm = addressPosition == null
                              ? null
                              : _locationService.calculateDistance(
                                  addressPosition,
                                  LatLng(kitchen.latitude, kitchen.longitude),
                                );
                          return GestureDetector(
                            onTap: () =>
                                _onKitchenTap(kitchen, addressPosition),
                            child: Container(
                              width: 220,
                              padding: const EdgeInsets.all(12),
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    kitchen.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    kitchen.address,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  const Spacer(),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.location_on,
                                        size: 14,
                                        color: Colors.grey.shade600,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        distanceKm == null
                                            ? '-- km'
                                            : '${distanceKm.toStringAsFixed(1)} km',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                      const Spacer(),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.green,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 6,
                                            horizontal: 10,
                                          ),
                                        ),
                                        onPressed: () => _onKitchenTap(
                                          kitchen,
                                          addressPosition,
                                        ),
                                        child: const Text(
                                          'View',
                                          style: TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(18),
                        topRight: Radius.circular(18),
                      ),
                      child: Image.asset(
                        'assets/images/Rectangle_39.png',
                        height: 120,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'On Demand Kitchen',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.star,
                                size: 16,
                                color: Colors.orange,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                nearestKitchen?.rating.toStringAsFixed(1) ??
                                    '4.5',
                              ),
                              const SizedBox(width: 12),
                              Icon(
                                Icons.location_on,
                                size: 16,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                nearestKitchen == null ||
                                        addressPosition == null
                                    ? '-- km'
                                    : '${_locationService.calculateDistance(addressPosition, LatLng(nearestKitchen.latitude, nearestKitchen.longitude)).toStringAsFixed(1)} km',
                              ),
                              const SizedBox(width: 12),
                              const Icon(
                                Icons.access_time,
                                size: 16,
                                color: Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              const Text('25-30 min'),
                            ],
                          ),
                          const SizedBox(height: 18),
                          _buildContent(
                            hasAddress: selectedAddress != null,
                            isDeliverable: isDeliverable,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent({
    required bool hasAddress,
    required bool isDeliverable,
  }) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator(color: Colors.green)),
      );
    }

    if (_error != null) {
      return _StateMessage(icon: Icons.error_outline, title: _error!, actionLabel: 'Retry', onAction: _loadItems);
    }

    if (!hasAddress) {
      return _StateMessage(icon: Icons.location_off_outlined, title: 'Select a delivery address to continue', actionLabel: 'Change Address', onAction: _changeAddress);
    }

    if (!isDeliverable) {
      return _StateMessage(icon: Icons.delivery_dining_outlined, title: 'Not deliverable to your address. Try changing address.', actionLabel: 'Change Address', onAction: _changeAddress);
    }

    if (_items.isEmpty) {
      return const _StateMessage(icon: Icons.restaurant_menu, title: 'No on-demand items available');
    }

    return Column(
      children: _items.map((item) {
        final cartId = 'extra_${item.id}';
        final cartItems = ref.watch(cartProvider);
        final cartIndex = cartItems.indexWhere(
          (cartItem) => cartItem.id == cartId,
        );
        final quantity = cartIndex == -1 ? 0 : cartItems[cartIndex].quantity;

        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _OnDemandItemCard(
            item: item,
            quantity: quantity,
            onAdd: () => _addToCart(item),
            onRemove: () {
              if (cartIndex == -1) return;
              ref
                  .read(cartProvider.notifier)
                  .updateQuantity(cartId, quantity - 1);
            },
          ),
        );
      }).toList(),
    );
  }
}

// --- Helper widgets used by Ondemand page ---

class _OnDemandMap extends StatelessWidget {
  final SavedAddress? address;
  final LatLng? addressPosition;
  final List<Kitchen> kitchens;
  final VoidCallback onChangeAddress;

  const _OnDemandMap({
    required this.address,
    required this.addressPosition,
    required this.kitchens,
    required this.onChangeAddress,
  });

  @override
  Widget build(BuildContext context) {
    if (addressPosition == null) {
      return Stack(children: [
        Container(color: Colors.grey.shade200, child: const Center(child: Icon(Icons.map, size: 48, color: Colors.grey))),
        Positioned(
          right: 12,
          bottom: 12,
          child: ElevatedButton(onPressed: onChangeAddress, child: const Text('Select Address')),
        ),
      ]);
    }

    final markers = kitchens.map((k) => Marker(markerId: MarkerId(k.id), position: LatLng(k.latitude, k.longitude), infoWindow: InfoWindow(title: k.name))).toSet();

    return GoogleMap(
      initialCameraPosition: CameraPosition(target: addressPosition!, zoom: 13),
      myLocationEnabled: false,
      markers: markers,
      onMapCreated: (_) {},
    );
  }
}

class _StateMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _StateMessage({required this.icon, required this.title, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Colors.grey.shade600),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
          ]
        ],
      ),
    );
  }
}

class _OnDemandItemCard extends StatelessWidget {
  final ExtraItemModel item;
  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const _OnDemandItemCard({required this.item, required this.quantity, required this.onAdd, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)]),
      child: Row(children: [
        Image.asset(item.image, height: 56, width: 56, fit: BoxFit.cover),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(item.subtitle, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ]),
        ),
        Column(children: [
          Text('₹${item.price}', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(children: [
            IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: onRemove),
            Text('$quantity'),
            IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: onAdd),
          ])
        ])
      ]),
    );
  }
}
