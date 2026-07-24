import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:tiffynz/models/user_stats.dart';
import 'package:tiffynz/services/subscription_service.dart';
import 'package:tiffynz/services/auth_service.dart';
import 'package:tiffynz/services/stats_service.dart';
import 'package:tiffynz/services/kitchen_matching_service.dart';
import 'package:tiffynz/services/cluster_service.dart';
import 'package:tiffynz/models/subscription_plan.dart';
import 'package:tiffynz/services/razorpay_service.dart';
import 'package:tiffynz/components/widgets/matching_loading_screen.dart';
import 'package:tiffynz/components/widgets/address_selection_dialog.dart';
import 'package:tiffynz/components/pages/address_page.dart';
import 'package:tiffynz/models/saved_address.dart';
import 'package:tiffynz/providers/address_provider.dart';
import 'package:tiffynz/components/pages/match_result_page.dart';

class ChoosePlanPage extends ConsumerStatefulWidget {
  const ChoosePlanPage({super.key});

  @override
  ConsumerState<ChoosePlanPage> createState() => _ChoosePlanPageState();
}

class _ChoosePlanPageState extends ConsumerState<ChoosePlanPage> {
  final _subscriptionService = SubscriptionService();
  final _statsService = StatsService();
  final _authService = AuthService();
  final _matchingService = KitchenMatchingService();

  List<SubscriptionPlan> _allPlans = [];
  bool _isLoading = true;
  SubscriptionPlan? _selectedPlan;
  RazorpayService? _razorpayService;
  UserStats? userStats;

  // Time selection variables
  String? _selectedLunchTime;
  String? _selectedDinnerTime;
  bool _isTimeSelectionValid = false;

  // Matching flow state
  bool _isMatching = false;
  String _matchingStatusMessage = 'Finding nearest kitchen...';
  MatchOutcome? _pendingOutcome; // outcome held while user is on result page

  // Available time slots
  final List<String> _timeSlots = [
    '11:00 AM', '11:30 AM', '12:00 PM', '12:30 PM',
    '1:00 PM', '1:30 PM', '2:00 PM',
    '6:00 PM', '6:30 PM', '7:00 PM', '7:30 PM',
    '8:00 PM', '8:30 PM', '9:00 PM'
  ];

  @override
  void initState() {
    super.initState();
    _loadPlans();
    _initRazorpay();
  }

  void _initRazorpay() {
    _razorpayService = RazorpayService(
      onSuccess: () {
        _saveSubscriptionWithTime();
      },
      onError: (error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment Failed: $error'),
            backgroundColor: Colors.red,
          ),
        );
      },
      onExternalWallet: (walletName) {
        debugPrint('External wallet: $walletName');
      },
    );
  }

  Future<void> _saveSubscriptionWithTime() async {
    try {
      final uid = await _authService.getCurrentUserId();
      userStats = await _statsService.getUserStats(uid);

      // If this booking went through a cluster (rather than direct
      // in-radius delivery), mark this user's cluster_members row as paid.
      final cluster = _pendingOutcome?.cluster;
      if (cluster != null) {
        await ClusterService().markMemberPaid(cluster.id, uid);
      }

      Map<String, dynamic> updates = {
        'plan_type': _selectedPlan?.title,
        'subscription_plan_id': _selectedPlan?.id,
        'lunch_time': _selectedLunchTime,
        'dinner_time': _selectedDinnerTime,
        'subscription_status': 'active',
        'subscription_start_date': DateTime.now().toIso8601String(),
      };

      await _statsService.updateUserStats(uid, updates);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Subscription activated successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving subscription: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _loadPlans() async {
    try {
      final plans = await _subscriptionService.getSubscriptionPlans();
      setState(() {
        _allPlans = plans;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading plans: $e');
      setState(() => _isLoading = false);
    }
  }

  void _validateTimeSelection() {
    setState(() {
      _isTimeSelectionValid =
          _selectedPlan != null &&
          _selectedLunchTime != null &&
          _selectedDinnerTime != null;
    });
  }

  bool _hasValidAddress(SavedAddress? address) {
    return address != null && address.hasCoordinates;
  }

  Future<void> _changeAddress() async {
    final addressState = ref.read(addressProvider);

    if (addressState.addresses.isEmpty) {
      final newAddress = await Navigator.push<SavedAddress?>(
        context,
        MaterialPageRoute(builder: (_) => const AddressPage()),
      );

      if (!mounted) return;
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

    if (!mounted) return;
    if (selected != null) {
      ref.read(addressProvider.notifier).selectAddress(selected);
    }
  }

  /// Entry point for the new flow: select plan -> select meal time ->
  /// find nearest kitchen / cluster -> Apply or Payment.
  Future<void> _startMatchingFlow() async {
    if (_selectedPlan == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a plan to continue'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final selectedAddress = ref.read(addressProvider).selectedAddress;
    if (selectedAddress == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a delivery address to continue'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (!selectedAddress.hasCoordinates) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selected address does not have a map location'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_selectedLunchTime == null || _selectedDinnerTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both lunch and dinner times'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isMatching = true;
      _matchingStatusMessage = 'Finding nearest kitchen...';
    });

    try {
      final uid = await _authService.getCurrentUserId();

      void updateStatus(String message) {
        if (!mounted) return;
        setState(() => _matchingStatusMessage = message);
      }

      final LatLng userLocation = LatLng(
        selectedAddress.latitude,
        selectedAddress.longitude,
      );

      final outcome = await _matchingService.findMatch(
        userLocation: userLocation,
        userId: uid,
        addressId: selectedAddress.id,
        onStatus: updateStatus,
      );

      if (!mounted) return;
      setState(() => _isMatching = false);
      _pendingOutcome = outcome;

      final shouldPay = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => MatchResultPage(
            outcome: outcome,
            plan: _selectedPlan!,
            lunchTime: _selectedLunchTime!,
            dinnerTime: _selectedDinnerTime!,
            userId: uid,
            onProceedToPayment: () {
              Navigator.pop(context, true);
            },
          ),
        ),
      );

      if (shouldPay == true) {
        _proceedToPayment();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isMatching = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not start matching: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _proceedToPayment() {
    if (_selectedPlan == null) return;

    final amount = _selectedPlan!.price.round();

    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid plan amount'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    _razorpayService?.startPayment(
      amount: amount,
      name: _selectedPlan!.title,
      description: 'Subscription for ${_selectedPlan!.period}',
      contact: '',
      email: '',
    );
  }

  @override
  void dispose() {
    _razorpayService?.dispose();
    super.dispose();
  }

  String _getPeriodDisplay(String period) {
    switch (period.toLowerCase()) {
      case '1 month':
        return 'Monthly Plan';
      case '3 months':
        return 'Quarterly Plan';
      case '6 months':
        return 'Half-Yearly Plan';
      case '12 months':
        return 'Yearly Plan';
      default:
        return period;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isMatching) {
      return MatchingLoadingScreen(message: _matchingStatusMessage);
    }

    final addressState = ref.watch(addressProvider);
    final selectedAddress = addressState.selectedAddress;
    final canContinue = _isTimeSelectionValid && _hasValidAddress(selectedAddress);

    String continueHint = '';
    if (selectedAddress == null) {
      continueHint = 'Please select a delivery address to continue';
    } else if (!selectedAddress.hasCoordinates) {
      continueHint = 'Selected address does not have a map location';
    } else if (_selectedLunchTime == null || _selectedDinnerTime == null) {
      continueHint = 'Please select both meal times to continue';
    } else if (_selectedPlan == null) {
      continueHint = 'Please select a plan to continue';
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Choose Your Plan"),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.green))
          : _allPlans.isEmpty
              ? const Center(child: Text("No plans available"))
              : SingleChildScrollView(
                  child: Column(
                    children: [
                      // Header
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        color: Colors.white,
                        child: Column(
                          children: [
                            const Text(
                              'Select Your Subscription',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Choose the plan that works best for you',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Plans List
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: _allPlans.length,
                        itemBuilder: (context, index) {
                          final plan = _allPlans[index];
                          final isSelected = _selectedPlan?.id == plan.id;

                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedPlan = plan;
                              });
                              _validateTimeSelection();
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.green
                                      : (plan.isPopular ? Colors.orange : Colors.grey.shade300),
                                  width: isSelected ? 2 : (plan.isPopular ? 1.5 : 1),
                                ),
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isSelected ? Colors.green.shade50 : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Header Row
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 20,
                                                height: 20,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: isSelected ? Colors.green : Colors.grey,
                                                    width: 2,
                                                  ),
                                                ),
                                                child: isSelected
                                                    ? Center(
                                                        child: Container(
                                                          width: 12,
                                                          height: 12,
                                                          decoration: const BoxDecoration(
                                                            shape: BoxShape.circle,
                                                            color: Colors.green,
                                                          ),
                                                        ),
                                                      )
                                                    : null,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      plan.title,
                                                      style: const TextStyle(
                                                        fontSize: 16,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      _getPeriodDisplay(plan.period),
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: Colors.grey.shade600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        // Price
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              plan.priceLabel,
                                              style: const TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.green,
                                              ),
                                            ),
                                            if (plan.period.toLowerCase().contains('month'))
                                              Text(
                                                'per ${plan.period.toLowerCase()}',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.grey.shade500,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),

                                    // Popular Badge
                                    if (plan.isPopular)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 12),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.orange.shade100,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.star, size: 12, color: Colors.orange),
                                              SizedBox(width: 4),
                                              Text(
                                                'Most Popular',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w500,
                                                  color: Colors.orange,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),

                                    const SizedBox(height: 12),

                                    // Features
                                    const Divider(),
                                    const SizedBox(height: 8),
                                    ...plan.features.map((feature) => Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.check_circle,
                                            size: 14,
                                            color: isSelected ? Colors.green : Colors.green.shade600,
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
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                      // Address and Time Selection Section
                      if (_selectedPlan != null) ...[
                        const SizedBox(height: 16),
                        _buildAddressSelector(selectedAddress),
                        const SizedBox(height: 16),
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.shade200,
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Select Meal Times',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Choose your preferred lunch and dinner times',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Lunch Time
                              _buildTimeSelector(
                                label: 'Lunch Expected Time',
                                icon: Icons.lunch_dining,
                                selectedTime: _selectedLunchTime,
                                onTimeSelected: (time) {
                                  setState(() {
                                    _selectedLunchTime = time;
                                  });
                                  _validateTimeSelection();
                                },
                                // Fixed: original had an operator-precedence
                                // bug (&& binds tighter than ||, so PM slots
                                // were leaking into "lunch"). This now
                                // correctly means "AM, OR (PM and hour<5)".
                                availableTimes: _timeSlots.where((t) {
                                  final isAm = t.contains('AM');
                                  final isEarlyPm = t.contains('PM') &&
                                      int.parse(t.split(':')[0]) < 5;
                                  return isAm || isEarlyPm;
                                }).toList(),
                              ),

                              const SizedBox(height: 16),

                              // Dinner Time
                              _buildTimeSelector(
                                label: 'Dinner Expected Time',
                                icon: Icons.dinner_dining,
                                selectedTime: _selectedDinnerTime,
                                onTimeSelected: (time) {
                                  setState(() {
                                    _selectedDinnerTime = time;
                                  });
                                  _validateTimeSelection();
                                },
                                availableTimes: _timeSlots.where((t) =>
                                  t.contains('PM') &&
                                  int.parse(t.split(':')[0]) >= 5
                                ).toList(),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),

                      // Bottom Section with Continue Button
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.shade200,
                              blurRadius: 10,
                              offset: const Offset(0, -2),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            if (_selectedPlan != null)
                              Container(
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.green.shade200),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _selectedPlan!.title,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            _getPeriodDisplay(_selectedPlan!.period),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                          if (_selectedLunchTime != null && _selectedDinnerTime != null) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              'Lunch: $_selectedLunchTime • Dinner: $_selectedDinnerTime',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.green.shade700,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Text(
                                      _selectedPlan!.priceLabel,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            // Note
                            Container(
                              padding: const EdgeInsets.all(10),
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade100,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.info_outline, size: 16, color: Colors.orange),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      "Flexible plans. Skip meals anytime & get instant refund credits.",
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Continue Button — now triggers the matching flow
                            // instead of jumping straight to payment.
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: canContinue ? _startMatchingFlow : null,
                                child: const Text(
                                  "Continue",
                                  style: TextStyle(fontSize: 16),
                                ),
                              ),
                            ),
                            if (!canContinue && _selectedPlan != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  continueHint,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.orange.shade700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildAddressSelector(SavedAddress? selectedAddress) {
    final hasAddress = selectedAddress != null;
    final hasCoordinates = _hasValidAddress(selectedAddress);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Choose Address',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'We will use this address for kitchen matching and clusters',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _changeAddress,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: hasCoordinates ? Colors.green.shade50 : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: hasCoordinates ? Colors.green.shade200 : Colors.orange.shade200,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    hasAddress ? Icons.location_on_outlined : Icons.add_location_alt_outlined,
                    color: hasCoordinates ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasAddress ? selectedAddress!.label : 'Select delivery address',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hasAddress
                              ? selectedAddress!.fullAddress
                              : 'Choose a saved address or add a new one',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        if (hasAddress && !hasCoordinates) ...[
                          const SizedBox(height: 4),
                          Text(
                            'This address needs a map location before continuing',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.orange.shade800,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildTimeSelector({
    required String label,
    required IconData icon,
    required String? selectedTime,
    required Function(String) onTimeSelected,
    required List<String> availableTimes,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: Colors.green.shade700),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: availableTimes.map((time) {
            final isSelected = selectedTime == time;
            return ChoiceChip(
              label: Text(
                time,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey.shade700,
                ),
              ),
              selected: isSelected,
              onSelected: (_) => onTimeSelected(time),
              selectedColor: Colors.green,
              backgroundColor: Colors.grey.shade100,
              labelStyle: const TextStyle(fontSize: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected ? Colors.green : Colors.transparent,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}


