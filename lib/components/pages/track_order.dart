import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:tiffynz/models/kitchen.dart';
import 'package:tiffynz/models/order.dart';
import 'package:tiffynz/models/saved_address.dart';
import 'package:tiffynz/providers/address_provider.dart';
import 'package:tiffynz/services/location_service.dart';
import 'package:tiffynz/services/order_service.dart';
import 'package:tiffynz/services/catalog_service.dart';

class TrackOrderPage extends StatefulWidget {
  final Order order;
  const TrackOrderPage({super.key, required this.order});

  static final LocationService _locationService = LocationService();
  static final _supabaseService = OrderService();
  static final _catalogService = CatalogService();

  @override
  State<TrackOrderPage> createState() => _TrackOrderPageState();
}

class _TrackOrderPageState extends State<TrackOrderPage> {
  bool get _isPreparing => widget.order.status == "Preparing";
  bool get _isOnTheWay => widget.order.status == "On The Way";
  bool get _isDelivered => widget.order.status == "Delivered";

  String get _statusMessage {
    if (widget.order.isSkipped) return "This order was skipped";
    if (_isDelivered) return "Your meal has been delivered";
    if (_isOnTheWay) return "Delivery partner is on the way";
    return "Your meal is being prepared";
  }

  String get _etaText {
    if (widget.order.isSkipped) return "Skipped";
    if (_isDelivered) {
      return "Delivered ${DateFormat('h:mm a').format(widget.order.updatedAt)}";
    }
    if (widget.order.timeSlot.trim().isNotEmpty) return widget.order.timeSlot;

    final etaStart = widget.order.createdAt.add(const Duration(minutes: 45));
    final etaEnd = widget.order.createdAt.add(const Duration(minutes: 60));
    return "${DateFormat('h:mm a').format(etaStart)} - ${DateFormat('h:mm a').format(etaEnd)}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Track Your Meal"),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildLiveMap(),

            const SizedBox(height: 24),

            /// Order Info
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Estimated Arrival",
                            style: TextStyle(color: Colors.grey),
                          ),
                          Text(
                            _etaText,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Order ${widget.order.id}",
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.timer_outlined,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _buildOrderSummary(),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 12),
                  _buildStep(
                    title: "Order Placed",
                    time: DateFormat('h:mm a').format(widget.order.createdAt),
                    isCompleted: true,
                    isActive: _isPreparing && !widget.order.isSkipped,
                    isLast: false,
                  ),
                  _buildStep(
                    title: "Preparing your meal",
                    time: _isPreparing ? "Now" : "",
                    isCompleted: !widget.order.isSkipped,
                    isActive: _isPreparing && !widget.order.isSkipped,
                    isLast: false,
                  ),
                  _buildStep(
                    title: "Out for delivery",
                    time: _isOnTheWay ? "Now" : "",
                    isCompleted: _isOnTheWay || _isDelivered,
                    isActive: _isOnTheWay,
                    isLast: false,
                  ),
                  _buildStep(
                    title: "Arrived at location",
                    time: _isDelivered
                        ? DateFormat('h:mm a').format(widget.order.updatedAt)
                        : "Pending",
                    isCompleted: _isDelivered,
                    isActive: _isDelivered,
                    isLast: true,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            if (_isOnTheWay) _buildDeliveryPartner(),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveMap() {
    return Consumer(
      builder: (context, ref, _) {
        final addressState = ref.watch(addressProvider);
        final address = addressState.selectedAddress;

        return Container(
          height: 220,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.green.shade200),
          ),
          clipBehavior: Clip.antiAlias,
          child: address == null
              ? const _TrackMapFallback(
                  statusMessage: "No delivery address found",
                )
              : !address.hasCoordinates
              ? const _TrackMapFallback(
                  statusMessage: "Delivery address has no map location",
                )
              : FutureBuilder<List<Kitchen>>(
                  future: TrackOrderPage._catalogService.getKitchens(),
                  builder: (context, snapshot) {
                    final kitchens = snapshot.data ?? [];
                    final userPosition = LatLng(
                      address.latitude,
                      address.longitude,
                    );
                    final nearby = TrackOrderPage._locationService
                        .getNearbyKitchens(userPosition, kitchens);
                    final kitchen = nearby.isNotEmpty ? nearby.first : null;

                    return _TrackGoogleMap(
                      address: address,
                      kitchen: kitchen,
                      statusMessage: _statusMessage,
                      isSkipped: widget.order.isSkipped,
                    );
                  },
                ),
        );
      },
    );
  }

  Widget _buildOrderSummary() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.order.mealName,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          if (widget.order.description.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              widget.order.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _summaryMeta(Icons.location_on, widget.order.location),
              _summaryMeta(Icons.access_time, widget.order.timeSlot),
              _summaryMeta(Icons.payments_outlined, widget.order.price),
              _summaryMeta(Icons.info_outline, widget.order.status),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryMeta(IconData icon, String text) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.of(context).size.width * 0.4;
        final maxTextWidth = (available - 24).clamp(60.0, available);

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: Colors.grey.shade700),
            const SizedBox(width: 4),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxTextWidth),
              child: Text(
                text,
                softWrap: true,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDeliveryPartner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 25,
            backgroundColor: Colors.green,
            child: Icon(Icons.person, color: Colors.white),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Delivery Partner",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  "Assigned for your order",
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.call, color: Colors.green),
            style: IconButton.styleFrom(backgroundColor: Colors.green.shade50),
          ),
        ],
      ),
    );
  }

  Widget _buildStep({
    required String title,
    required String time,
    required bool isCompleted,
    bool isActive = false,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        children: [
          Column(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: isCompleted ? Colors.green : Colors.grey.shade300,
                  shape: BoxShape.circle,
                  border: isActive
                      ? Border.all(color: Colors.green.shade100, width: 4)
                      : null,
                ),
                child: isCompleted && !isActive
                    ? const Icon(Icons.check, size: 12, color: Colors.white)
                    : null,
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: isCompleted ? Colors.green : Colors.grey.shade300,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: isCompleted
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isCompleted ? Colors.black : Colors.grey,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    time.isEmpty ? "Pending" : time,
                    style: TextStyle(
                      color: isCompleted ? Colors.green : Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackGoogleMap extends StatelessWidget {
  final SavedAddress address;
  final Kitchen? kitchen;
  final String statusMessage;
  final bool isSkipped;

  const _TrackGoogleMap({
    required this.address,
    required this.kitchen,
    required this.statusMessage,
    required this.isSkipped,
  });

  @override
  Widget build(BuildContext context) {
    final deliveryPosition = LatLng(address.latitude, address.longitude);
    final kitchenPosition = kitchen == null
        ? null
        : LatLng(kitchen!.latitude, kitchen!.longitude);

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: kitchenPosition ?? deliveryPosition,
            zoom: kitchenPosition == null ? 14 : 13,
          ),
          markers: {
            Marker(
              markerId: const MarkerId('delivery-address'),
              position: deliveryPosition,
              infoWindow: InfoWindow(
                title: address.label,
                snippet: address.fullAddress,
              ),
            ),
            if (kitchenPosition != null)
              Marker(
                markerId: MarkerId('kitchen-${kitchen!.id}'),
                position: kitchenPosition,
                infoWindow: InfoWindow(
                  title: kitchen!.name,
                  snippet: kitchen!.address,
                ),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueGreen,
                ),
              ),
          },
          polylines: {
            if (kitchenPosition != null)
              Polyline(
                polylineId: const PolylineId('kitchen-to-address'),
                points: [kitchenPosition, deliveryPosition],
                color: Colors.green,
                width: 4,
              ),
          },
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          mapToolbarEnabled: false,
        ),
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(color: Colors.black12, blurRadius: 8),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  isSkipped ? Icons.block : Icons.delivery_dining,
                  color: isSkipped ? Colors.grey : Colors.green,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    statusMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSkipped ? Colors.grey : Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TrackMapFallback extends StatelessWidget {
  final String statusMessage;

  const _TrackMapFallback({required this.statusMessage});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Icon(Icons.map_outlined, size: 64, color: Colors.green.shade200),
        Positioned(
          bottom: 16,
          child: Text(
            statusMessage,
            style: const TextStyle(
              color: Colors.green,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
