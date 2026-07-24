import 'dart:developer' as developer;
import 'package:tiffynz/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tiffynz/components/pages/address_page.dart';
import 'package:tiffynz/components/widgets/address_selection_dialog.dart';
import 'package:tiffynz/providers/cart_provider.dart';
import 'package:tiffynz/providers/address_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tiffynz/services/profile_services.dart';
import 'package:tiffynz/services/address_service.dart';
import 'package:tiffynz/models/user_profile.dart';
import 'cart.dart';
import 'profile.dart';
import 'notifications.dart';
import 'homepage.dart';
import 'menucalender.dart';
import 'orderhistory.dart';
import 'ondemand.dart';
import 'package:tiffynz/models/saved_address.dart';
import 'package:tiffynz/utils/route_observer.dart';
class LayoutPage extends ConsumerStatefulWidget {
  const LayoutPage({super.key});

  @override
  ConsumerState<LayoutPage> createState() => _LayoutPageState();
}

class _LayoutPageState extends ConsumerState<LayoutPage> with RouteAware{
  final  _supabaseService = ProfileService();
  final _addressService = AddressService();
  int _selectedIndex = 0;
  UserProfile? _userProfile;
  bool _isLoadingProfile = true;

  final List<String> _pageTitles = [
    'Home',
    'Menu Calendar',
    'Order History',
    'On Demand',
  ];
  @override
void didChangeDependencies() {
  super.didChangeDependencies();

  routeObserver.subscribe(
    this,
    ModalRoute.of(context)! as PageRoute,
  );
}
  @override
  void initState() {
    super.initState();
    _loadProfile();
  }
  @override
void didPopNext() {
  // User returned to LayoutPage
  _loadProfile();
  setState(() {});

}
  @override
void dispose() {
  routeObserver.unsubscribe(this);
  super.dispose();
}
  Future<void> _loadProfile() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final profile = await _supabaseService.getUserProfile(user.id);
        // Load saved addresses for the current user into the provider
        try {
          final addresses = await _addressService.getSavedAddresses(user.id);
          if (addresses.isNotEmpty) {
            // populate provider with addresses and select default if any
            ref.read(addressProvider.notifier).setAddresses(addresses);
          }
        } catch (e) {
          // ignore address load errors here
        }
        if (mounted) {
          setState(() {
            _userProfile = profile;
            _isLoadingProfile = false;
          });
        }
      } else {
        setState(() => _isLoadingProfile = false);
      }
    } catch (e, stackTrace) {
      developer.log(
        'Error loading profile',
        error: e,
        stackTrace: stackTrace,
        name: 'LayoutPage',
      );
      if (mounted) setState(() => _isLoadingProfile = false);
    }
  }

  Widget _buildPage() {
    switch (_selectedIndex) {
      case 0:
        return const HomePage();
      case 1:
        return const MenuCalendarPage();
      case 2:
        return const OrderHistoryPage();
      case 3:
        return const Ondemand();
      default:
        return const HomePage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = ref.watch(cartProvider.notifier).itemCount;
    final cartTotal = ref.watch(cartProvider.notifier).totalAmount;
    final addressState = ref.watch(addressProvider);

    // Determine what text to show for address
    String addressText;
    if (_isLoadingProfile) {
      addressText = 'Loading...';
    } else if (addressState.selectedAddress != null) {
      addressText = addressState.currentAddressText;
    } else if (_userProfile != null) {
      addressText = '${_userProfile!.name},';
    } else {
      addressText = 'Select delivery address';
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade100,

      // ── Persistent Header ─────────────────────────────────────────────────
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 12,
        title: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () async {
            if (addressState.addresses.isEmpty) {
              final newAddress = await Navigator.push<SavedAddress?>(
                context,
                MaterialPageRoute(builder: (_) => const AddressPage()),
              );

              if (newAddress != null) {
                ref.read(addressProvider.notifier).selectAddress(newAddress);
              }
              return;
            }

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
          },
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _pageTitles[_selectedIndex],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    Text(
                      addressText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsPage()),
              );
            },
            icon: const Icon(Icons.notifications_outlined, color: Colors.green),
          ),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileSummaryPage()),
              );
            },
            child: CircleAvatar(
              backgroundColor: Colors.green,
              radius: 18,
              child: Text(
                _userProfile != null
                    ? _userProfile!.name[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),

      // ── Persistent Bottom Navigation Bar ──────────────────────────────────
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        elevation: 10,
        showSelectedLabels: true,
        type: BottomNavigationBarType.fixed,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today_outlined),
            activeIcon: Icon(Icons.calendar_today),
            label: 'Calendar',
          ),
          BottomNavigationBarItem(
            icon: Image.asset(
              'assets/images/orderhistoryicon.png',
              height: 20,
              width: 20,
              color: Colors.grey,
            ),
            activeIcon: Image.asset(
              'assets/images/orderhistoryicon.png',
              height: 20,
              width: 20,
              color: Colors.green,
            ),
            label: 'Orders',
          ),
          BottomNavigationBarItem(
            icon: Image.asset(
              'assets/images/ondemand_icon.png',
              height: 20,
              width: 20,
              color: Colors.grey,
            ),
            activeIcon: Image.asset(
              'assets/images/ondemand_icon.png',
              height: 20,
              width: 20,
              color: Colors.green,
            ),
            label: 'On Demand',
          ),
        ],
      ),

      // ── Persistent Floating Cart Button (visible when cart has items) ──────
      floatingActionButton: cartCount > 0
          ? Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromARGB(66, 246, 245, 245),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$cartCount Item${cartCount > 1 ? 's' : ''}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            '₹$cartTotal',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CartPage()),
                        );
                      },
                      child: const Text('View Cart'),
                    ),
                  ],
                ),
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,

      // ── Body: Indexed page ────────────────────────────────────────────────
      body: _buildPage(),
    );
  }
}