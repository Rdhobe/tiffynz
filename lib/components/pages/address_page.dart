import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tiffynz/models/saved_address.dart';
import 'package:tiffynz/services/location_service.dart';
import 'package:tiffynz/services/address_service.dart';
import 'package:tiffynz/providers/address_provider.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AddressPage - Three Stage Address Management
// Stage 1: List of saved addresses
// Stage 2: Map location picker (when adding new address)
// Stage 3: Address details form
// ─────────────────────────────────────────────────────────────────────────────

class AddressPage extends ConsumerStatefulWidget {
  const AddressPage({super.key});

  @override
  ConsumerState<AddressPage> createState() => _AddressPageState();
}

class _AddressPageState extends ConsumerState<AddressPage>
    with TickerProviderStateMixin {
  // ── Services ──────────────────────────────────────────────────────────────
  final LocationService _locationService = LocationService();
  final  _supabaseService = AddressService();

  // ── Stage Management ─────────────────────────────────────────────────────
  // Stage 0: Address List
  // Stage 1: Map Location Picker
  // Stage 2: Address Details Form
  int _currentStage = 0;

  // ── Map Stage (Stage 1) ───────────────────────────────────────────────────
  final Completer<GoogleMapController> _mapController = Completer();
  LatLng _selectedLatLng = const LatLng(19.0760, 72.8777);
  bool _isMapMoving = false;
  bool _isLoadingLocation = false;

  // ── Address detection ─────────────────────────────────────────────────────
  String _detectedAddress = 'Move map to select location';
  String _detectedStreet = '';
  String _detectedArea = '';
  String _detectedCity = '';
  String _detectedState = '';
  String _detectedPostalCode = '';

  // ── Form Stage (Stage 2) ──────────────────────────────────────────────────
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _flatController = TextEditingController();
  final _buildingController = TextEditingController();
  final _landmarkController = TextEditingController();
  final _instructionsController = TextEditingController();
  String _selectedAddressType = 'Home';
  bool _isSaving = false;

  // ── Animation for map pin ─────────────────────────────────────────────────
  late AnimationController _pinBounceController;
  late Animation<double> _pinBounceAnimation;

  // ─────────────────────────────────────────────────────────────────────────
  // Lifecycle
  // ─────────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();

    _pinBounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _pinBounceAnimation = Tween<double>(begin: 0, end: -14).animate(
      CurvedAnimation(parent: _pinBounceController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _pinBounceController.dispose();
    _nameController.dispose();
    _mobileController.dispose();
    _flatController.dispose();
    _buildingController.dispose();
    _landmarkController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Stage Navigation
  // ─────────────────────────────────────────────────────────────────────────

  void _goToStage(int stage) {
    setState(() => _currentStage = stage);
  }

  void _startAddAddress() {
    // Reset form data
    _nameController.clear();
    _mobileController.clear();
    _flatController.clear();
    _buildingController.clear();
    _landmarkController.clear();
    _instructionsController.clear();
    _selectedAddressType = 'Home';
    _detectedAddress = 'Move map to select location';
    _detectedStreet = '';
    _detectedArea = '';
    _detectedCity = '';
    _detectedState = '';
    _detectedPostalCode = '';
    _selectedLatLng = const LatLng(19.0760, 72.8777);
    
    // Go to map picker stage
    _goToStage(1);
    
    // Initialize location after stage transition
    WidgetsBinding.instance.addPostFrameCallback((_) => _initLocation());
  }

  void _confirmLocation() {
    if (_detectedAddress.isNotEmpty && _detectedAddress != 'Move map to select location') {
      _goToStage(2);
    } else {
      _showSnackBar('Please select a location by moving the map');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Location Helpers (Stage 1)
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _initLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      final latLng = await _locationService.getCurrentLatLng();
      setState(() => _selectedLatLng = latLng);
      final controller = await _mapController.future;
      await controller.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: latLng, zoom: 16),
        ),
      );
      await _reverseGeocode(latLng);
    } catch (e) {
      _showSnackBar('Could not fetch location. Drag the map to set manually.');
    } finally {
      setState(() => _isLoadingLocation = false);
    }
  }

  Future<void> _reverseGeocode(LatLng latLng) async {
    try {
      final address = await _locationService.getAddressFromCoordinates(latLng);
      final parts = address.split(', ');
      setState(() {
        _detectedAddress = address;
        _detectedStreet = parts.length > 1 ? parts[1] : '';
        _detectedArea = parts.length > 2 ? parts[2] : '';
        _detectedCity = parts.length > 3 ? parts[3] : '';
        _detectedState = parts.length > 4 ? parts[4] : '';
        _detectedPostalCode = parts.length > 5 ? parts[5] : '';
      });
    } catch (_) {
      setState(() => _detectedAddress = 'Address not found for this location');
    }
  }

  void _onCameraMove(CameraPosition position) {
    _selectedLatLng = position.target;
    if (!_isMapMoving) {
      setState(() => _isMapMoving = true);
      _pinBounceController.forward();
    }
  }

  Future<void> _onCameraIdle() async {
    setState(() => _isMapMoving = false);
    _pinBounceController.reverse();
    await _reverseGeocode(_selectedLatLng);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Save Logic (Stage 2)
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _saveAddress() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);

    try {
      final userId = Supabase.instance.client.auth.currentUser!.id;

      final address = SavedAddress(
        id: '',
        userId: userId,
        label: _selectedAddressType,
        name: _nameController.text.trim(),
        mobileNumber: _mobileController.text.trim(),
        fullAddress: _detectedAddress,
        street: _detectedStreet,
        area: _detectedArea,
        city: _detectedCity,
        state: _detectedState,
        postalCode: _detectedPostalCode,
        flatNo: _flatController.text.trim(),
        buildingName: _buildingController.text.trim(),
        landmark: _landmarkController.text.trim(),
        deliveryInstructions: _instructionsController.text.trim(),
        latitude: _selectedLatLng.latitude,
        longitude: _selectedLatLng.longitude,
        isDefault: false,
      );

      final savedAddress = await _supabaseService.saveAddress(userId, address);
      ref.read(addressProvider.notifier).addAddress(savedAddress);

      if (mounted) {
        _goToStage(0); // Return to address list
        _showSnackBar('Address saved successfully!');
      }
    } catch (e) {
      _showSnackBar('Failed to save address. Please try again.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // ── Set as default ───────────────────────────────────────────────────────
  Future<void> _setDefaultAddress(SavedAddress address) async {
    try {
      await _supabaseService.setDefaultAddress(address.userId, address.id);
      ref.read(addressProvider.notifier).setDefaultAddress(address.id);
      _showSnackBar('Default address updated');
    } catch (e) {
      _showSnackBar('Failed to set default address');
    }
  }

  // ── Delete address ───────────────────────────────────────────────────────
  Future<void> _deleteAddress(SavedAddress address) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Address'),
        content: const Text('Are you sure you want to delete this address?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      try {
        await _supabaseService.deleteAddress(address.userId, address.id);
        ref.read(addressProvider.notifier).deleteAddress(address.id);
        _showSnackBar('Address deleted');
      } catch (e) {
        _showSnackBar('Failed to delete address');
      }
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Utility
  // ─────────────────────────────────────────────────────────────────────────

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Build Methods
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: _currentStage == 0
          ? _buildAddressListStage()
          : _currentStage == 1
              ? _buildMapPickerStage()
              : _buildAddressFormStage(),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // STAGE 0: Address List
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildAddressListStage() {
    final addressState = ref.watch(addressProvider);
    final addresses = addressState.addresses;
    
    return Column(
      children: [
        // App Bar
        Container(
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16,
            right: 16,
            bottom: 8,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(width: 12),
              const Text(
                'My Addresses',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ],
          ),
        ),
        
        // Address List
        Expanded(
          child: addresses.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: addresses.length,
                  itemBuilder: (context, index) {
                    final address = addresses[index];
                    return _buildAddressCard(address);
                  },
                ),
        ),
        
        // Add New Address Button
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _startAddAddress,
                icon: const Icon(Icons.add_rounded, size: 22),
                label: const Text(
                  'Add New Address',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.location_off_outlined,
              size: 48,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'No saved addresses',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the button below to add your first address',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressCard(SavedAddress address) {
    final isDefault = address.isDefault;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () {
            // Select this address and return
            Navigator.pop(context, address);
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getTypeColor(address.label).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _getTypeIcon(address.label),
                            size: 14,
                            color: _getTypeColor(address.label),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            address.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _getTypeColor(address.label),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (isDefault)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Default',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.green,
                          ),
                        ),
                      ),
                    PopupMenuButton(
                      icon: const Icon(Icons.more_vert, size: 20),
                      onSelected: (value) {
                        if (value == 'default') {
                          _setDefaultAddress(address);
                        } else if (value == 'delete') {
                          _deleteAddress(address);
                        }
                      },
                      itemBuilder: (context) => [
                        if (!isDefault)
                          const PopupMenuItem(
                            value: 'default',
                            child: Text('Set as Default'),
                          ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete', style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  address.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  address.mobileNumber,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _getFormattedAddress(address),
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade700,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getFormattedAddress(SavedAddress address) {
    final parts = [
      address.flatNo,
      address.buildingName,
      address.area,
      address.city,
      address.postalCode,
    ].where((p) => p.isNotEmpty);
    return parts.join(', ');
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'Home':
        return Colors.blue;
      case 'Work':
        return Colors.orange;
      default:
        return Colors.purple;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'Home':
        return Icons.home_rounded;
      case 'Work':
        return Icons.work_rounded;
      default:
        return Icons.location_on_rounded;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // STAGE 1: Map Location Picker
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildMapPickerStage() {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1A1A2E)),
          onPressed: () => _goToStage(0),
        ),
        title: const Text(
          'Select Location',
          style: TextStyle(
            color: Color(0xFF1A1A2E),
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: false,
        actions: [
          TextButton(
            onPressed: _confirmLocation,
            child: const Text(
              'Confirm',
              style: TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Map
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _selectedLatLng,
                    zoom: 16,
                  ),
                  onMapCreated: (controller) => _mapController.complete(controller),
                  onCameraMove: _onCameraMove,
                  onCameraIdle: _onCameraIdle,
                  myLocationEnabled: false,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                  compassEnabled: false,
                ),
                
                // Center pin animation
                IgnorePointer(
                  ignoring: true,
                  child: AnimatedBuilder(
                    animation: _pinBounceAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, _pinBounceAnimation.value - 28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.green.withOpacity(0.4),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.location_on, color: Colors.white, size: 24),
                            ),
                            Container(
                              width: 2,
                              height: 10,
                              color: Colors.green,
                            ),
                            Container(
                              width: 10,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                
                // Loading overlay
                if (_isLoadingLocation)
                  Positioned.fill(
                    child: Container(
                      color: Colors.white.withValues(alpha: 0.7),
                      child: const Center(
                        child: CircularProgressIndicator(
                          color: Colors.green,
                          strokeWidth: 2.5,
                        ),
                      ),
                    ),
                  ),
                
                // Current location button
                Positioned(
                  bottom: 20,
                  right: 16,
                  child: GestureDetector(
                    onTap: _initLocation,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.my_location_rounded,
                        color: Colors.green,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Address info card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.place_rounded, color: Colors.green, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Selected Location',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF888888),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _detectedAddress,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF1A1A2E),
                          height: 1.4,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (_isMapMoving) ...[
                        const SizedBox(height: 6),
                        const Text(
                          'Move map to update location...',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.green,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // STAGE 2: Address Details Form
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildAddressFormStage() {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1A1A2E)),
          onPressed: () => _goToStage(1),
        ),
        title: const Text(
          'Address Details',
          style: TextStyle(
            color: Color(0xFF1A1A2E),
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      body: Form(
        key: _formKey,
        child: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildAddressTypeSelector(),
                const SizedBox(height: 20),
                _buildContactFields(),
                const SizedBox(height: 20),
                _buildAddressDetailFields(),
                const SizedBox(height: 20),
                _buildInstructionsField(),
                const SizedBox(height: 100),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildSaveButton(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddressTypeSelector() {
    const types = [
      _AddressTypeItem(label: 'Home', icon: Icons.home_rounded),
      _AddressTypeItem(label: 'Work', icon: Icons.work_rounded),
      _AddressTypeItem(label: 'Other', icon: Icons.location_on_rounded),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Save As',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF888888),
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: types.map((t) => Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: t.label != 'Other' ? 10 : 0),
              child: _AddressTypeChip(
                item: t,
                isSelected: _selectedAddressType == t.label,
                onTap: () => setState(() => _selectedAddressType = t.label),
              ),
            ),
          )).toList(),
        ),
      ],
    );
  }

  Widget _buildContactFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Contact Details',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF888888),
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 10),
        _TiffynzTextField(
          controller: _nameController,
          label: 'Full Name',
          hint: 'Enter your full name',
          icon: Icons.person_rounded,
          textCapitalization: TextCapitalization.words,
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
        ),
        const SizedBox(height: 12),
        _TiffynzTextField(
          controller: _mobileController,
          label: 'Mobile Number',
          hint: '10-digit mobile number',
          icon: Icons.phone_rounded,
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: 10,
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Mobile number is required';
            if (v.trim().length < 10) return 'Enter a valid 10-digit number';
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildAddressDetailFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Address Details',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF888888),
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 10),
        _TiffynzTextField(
          controller: _flatController,
          label: 'Flat / House Number',
          hint: 'e.g. B-204, Flat 5',
          icon: Icons.door_front_door_rounded,
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Flat / House number is required' : null,
        ),
        const SizedBox(height: 12),
        _TiffynzTextField(
          controller: _buildingController,
          label: 'Building / Society Name',
          hint: 'e.g. Sunrise Heights',
          icon: Icons.apartment_rounded,
        ),
        const SizedBox(height: 12),
        _TiffynzTextField(
          controller: _landmarkController,
          label: 'Landmark (optional)',
          hint: 'e.g. Near City Mall',
          icon: Icons.flag_rounded,
        ),
      ],
    );
  }

  Widget _buildInstructionsField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Delivery Instructions',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF888888),
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 10),
        _TiffynzTextField(
          controller: _instructionsController,
          label: 'Instructions for delivery partner',
          hint: 'e.g. Ring the doorbell twice',
          icon: Icons.delivery_dining_rounded,
          maxLines: 3,
        ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed: _isSaving ? null : _saveAddress,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              disabledBackgroundColor: Colors.green.withValues(alpha: 0.6),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _isSaving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : const Text(
                    'Save Address',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper Widgets
// ─────────────────────────────────────────────────────────────────────────────

class _AddressTypeItem {
  final String label;
  final IconData icon;
  const _AddressTypeItem({required this.label, required this.icon});
}

class _AddressTypeChip extends StatelessWidget {
  final _AddressTypeItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _AddressTypeChip({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.green : const Color(0xFFE0E0E0),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(item.icon, color: isSelected ? Colors.green : const Color(0xFF888888), size: 20),
            const SizedBox(height: 4),
            Text(
              item.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.green : const Color(0xFF888888),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TiffynzTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final int maxLines;
  final int? maxLength;
  final TextCapitalization textCapitalization;

  const _TiffynzTextField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.validator,
    this.maxLines = 1,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLines: maxLines,
      maxLength: maxLength,
      textCapitalization: textCapitalization,
      validator: validator,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: Color(0xFF1A1A2E),
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: Colors.green, size: 20),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF888888),
        ),
        hintStyle: TextStyle(fontSize: 14, color: Colors.grey.shade400),
        filled: true,
        fillColor: Colors.white,
        counterText: '',
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE0E0E0))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE0E0E0))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.green, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE53935))),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE53935), width: 1.5)),
      ),
    );
  }
}
