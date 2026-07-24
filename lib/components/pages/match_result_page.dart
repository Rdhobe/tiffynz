import 'package:flutter/material.dart';
import 'package:tiffynz/models/subscription_plan.dart';
import 'package:tiffynz/services/kitchen_matching_service.dart';
import 'package:tiffynz/services/cluster_service.dart';

class MatchResultPage extends StatefulWidget {
  final MatchOutcome outcome;
  final SubscriptionPlan plan;
  final String lunchTime;
  final String dinnerTime;
  final String userId;
  final VoidCallback onProceedToPayment;

  const MatchResultPage({
    super.key,
    required this.outcome,
    required this.plan,
    required this.lunchTime,
    required this.dinnerTime,
    required this.userId,
    required this.onProceedToPayment,
  });

  @override
  State<MatchResultPage> createState() => _MatchResultPageState();
}

class _MatchResultPageState extends State<MatchResultPage> {
  final _clusterService = ClusterService();
  late MatchOutcome _outcome;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _outcome = widget.outcome;
  }

  Future<void> _refreshClusterStatus() async {
    final cluster = _outcome.cluster;
    if (cluster == null) return;

    setState(() => _refreshing = true);
    try {
      final count = await _clusterService.getMemberCount(cluster.id);
      await _clusterService.markClusterActiveIfThresholdMet(cluster.id);
      final ready = count >= ClusterService.activationThreshold;

      setState(() {
        _outcome = MatchOutcome(
          type: ready
              ? MatchOutcomeType.clusterReadyForPayment
              : MatchOutcomeType.clusterPendingThreshold,
          kitchen: _outcome.kitchen,
          cluster: cluster,
          memberCount: count,
        );
      });
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPendingThreshold = _outcome.type == MatchOutcomeType.clusterPendingThreshold;
    final isNoKitchen = _outcome.type == MatchOutcomeType.noKitchenAvailable;
    final isClusterSetupFailed = _outcome.type == MatchOutcomeType.clusterSetupFailed;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Subscription'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isNoKitchen) ..._buildNoKitchenState()
              else if (isClusterSetupFailed) ..._buildClusterSetupFailedState()
              else if (isPendingThreshold) ..._buildPendingState()
              else ..._buildReadyState(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildNoKitchenState() {
    return [
      Icon(Icons.location_off, size: 56, color: Colors.grey.shade400),
      const SizedBox(height: 16),
      const Text(
        'No kitchens available in your area right now',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      Text(
        'Please check back later or try a different address.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
      ),
    ];
  }

  List<Widget> _buildClusterSetupFailedState() {
    return [
      Icon(Icons.groups_outlined, size: 56, color: Colors.orange.shade400),
      const SizedBox(height: 16),
      const Text(
        'We found a kitchen, but could not set up your delivery group',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      Text(
        'Please try again in a moment or choose a different address.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
      ),
    ];
  }
  List<Widget> _buildPendingState() {
    final count = _outcome.memberCount ?? 0;
    final remaining = ClusterService.activationThreshold - count;

    return [
      Icon(Icons.groups_outlined, size: 56, color: Colors.orange.shade400),
      const SizedBox(height: 16),
      const Text(
        "You're outside our direct delivery zone",
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      Text(
        "We've added you to a local delivery group. "
        "$count of ${ClusterService.activationThreshold} neighbors joined — "
        "need $remaining more before delivery activates.",
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
      ),
      const SizedBox(height: 24),
      SizedBox(
        width: double.infinity,
        height: 48,
        child: OutlinedButton.icon(
          onPressed: _refreshing ? null : _refreshClusterStatus,
          icon: _refreshing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh),
          label: Text(_refreshing ? 'Checking...' : 'Refresh status'),
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          // Already applied (joinCluster ran during matching) — this just
          // confirms / re-affirms intent, no payment yet.
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Applied — we will notify you', style: TextStyle(fontSize: 15)),
        ),
      ),
    ];
  }

  List<Widget> _buildReadyState() {
    final kitchen = _outcome.kitchen;
    return [
      Icon(Icons.check_circle, size: 56, color: Colors.green.shade400),
      const SizedBox(height: 16),
      Text(
        _outcome.type == MatchOutcomeType.directPayment
            ? "You're within our delivery zone!"
            : 'Your delivery group is ready!',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      if (kitchen != null)
        Text(
          'Delivering from ${kitchen.name}',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
      const SizedBox(height: 8),
      Text(
        '${widget.plan.title} • Lunch ${widget.lunchTime} • Dinner ${widget.dinnerTime}',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: Colors.green.shade700),
      ),
      const SizedBox(height: 24),
      SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: widget.onProceedToPayment,
          child: Text('Pay ${widget.plan.price}', style: const TextStyle(fontSize: 15)),
        ),
      ),
    ];
  }
}
