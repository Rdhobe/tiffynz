import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:tiffynz/models/cluster.dart';
import 'package:tiffynz/models/cluster_member.dart';
import 'package:tiffynz/services/base_service.dart';
import 'package:tiffynz/services/location_service.dart';

class ClusterService extends BaseService {
  final LocationService _locationService = LocationService();

  static const double clusterJoinRadiusMeters = 200.0;
  static const int activationThreshold = 10;

  // ---------------------------------------------------------------------
  // Simple API: kitchenId + addressId, returns bool.
  // Used by the on-demand page where the user already tapped a specific
  // kitchen and just wants to join/create a cluster for it, without the
  // full nearest-kitchen/200m-matching flow running underneath.
  // ---------------------------------------------------------------------

  /// Join (or request to join) a cluster for [kitchenId]. If an existing
  /// cluster for this kitchen is within [clusterJoinRadiusMeters] of the
  /// resolved address (when coordinates are available), that cluster is
  /// used; otherwise this creates a brand-new cluster for the kitchen.
  /// Always returns true/false for simple success/failure UI handling.
  Future<bool> joinCluster({
    required String kitchenId,
    String? addressId,
    LatLng? userLocation,
  }) async {
    try {
      final currentUserId = supabase.auth.currentUser?.id;
      if (currentUserId == null) return false;

      Clusters? cluster;
      if (userLocation != null) {
        cluster = await findNearbyCluster(userLocation, kitchenId);
      } else {
        // No location given — just attach to the most recently created
        // forming cluster for this kitchen, if any.
        cluster = await _latestFormingCluster(kitchenId);
      }

      // No cluster to join — fall back to creating one so the request
      // isn't silently dropped.
      cluster ??= await _createClusterInternal(
        kitchenId: kitchenId,
        userLocation: userLocation,
        addressId: addressId,
      );

      if (cluster == null) return false;

      return await joinClusterById(
        clusterId: cluster.id,
        userId: currentUserId,
        addressId: addressId,
      );
    } catch (e) {
      debugPrint('Cluster join failed: $e');
      return false;
    }
  }

  /// Create a brand-new cluster for [kitchenId]. If [userLocation] is
  /// omitted, the cluster is created without a center point (e.g. 0,0
  /// placeholder is avoided — caller should supply location when possible
  /// so future 200m matching works correctly).
  Future<bool> createCluster({
    required String kitchenId,
    LatLng? userLocation,
    String? addressId,
  }) async {
    final cluster = await _createClusterInternal(
      kitchenId: kitchenId,
      userLocation: userLocation,
      addressId: addressId,
    );
    return cluster != null;
  }

  Future<Clusters?> _latestFormingCluster(String kitchenId) async {
    try {
      final response = await supabase
          .from('clusters')
          .select()
          .eq('kitchen_id', kitchenId)
          .eq('status', 'forming')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response == null) return null;
      return Clusters.fromMap(response);
    } catch (e) {
      debugPrint('Error fetching latest forming cluster: $e');
      return null;
    }
  }

  // ---------------------------------------------------------------------
  // Location-aware API: used by KitchenMatchingService for the
  // subscription flow, where we already know the user's lat/lng and need
  // the actual Cluster object back (not just bool) to check member counts.
  // ---------------------------------------------------------------------

  /// Find an existing cluster within [clusterJoinRadiusMeters] of the
  /// user's location, linked to the given kitchen. Straight-line distance
  /// is used here since 200m is a tight local radius.
  Future<Clusters?> findNearbyCluster(
    LatLng userLocation,
    String kitchenId,
  ) async {
    try {
      final response = await supabase
          .from('clusters')
          .select()
          .eq('kitchen_id', kitchenId);

      final clusters = (response as List).map((e) => Clusters.fromMap(e)).toList();

      for (final cluster in clusters) {
        final distanceMeters = _locationService.calculateDistance(
              userLocation,
              LatLng(cluster.latitude, cluster.longitude),
            ) *
            1000;

        if (distanceMeters <= clusterJoinRadiusMeters) {
          return cluster;
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error finding nearby cluster: $e');
      return null;
    }
  }

  /// Create a new cluster centered on the user's current location, linked
  /// to [kitchenId], and return the created [Cluster] object.
  Future<Clusters?> createClusterAndReturn({
    required String kitchenId,
    required LatLng userLocation,
    String? addressId,
  }) {
    return _createClusterInternal(
      kitchenId: kitchenId,
      userLocation: userLocation,
      addressId: addressId,
    );
  }

  Future<Clusters?> _createClusterInternal({
    required String kitchenId,
    LatLng? userLocation,
    String? addressId,
  }) async {
    try {
      final id = generateId();
      final cluster = Clusters(
        id: id,
        kitchenId: kitchenId,
        latitude: userLocation?.latitude ?? 0,
        longitude: userLocation?.longitude ?? 0,
        addressId: addressId,
        status: 'forming',
        createdAt: DateTime.now(),
      );

      await supabase.from('clusters').insert(cluster.toMap());
      return cluster;
    } catch (e) {
      debugPrint('Cluster create failed: $e');
      return null;
    }
  }

  /// Add a specific user as a member of [clusterId]. Safe to call again
  /// for the same user (upsert on cluster_id+user_id) so re-entering the
  /// flow doesn't create duplicate rows. Returns bool for simple callers;
  /// use [getMemberCount] separately if you need the resulting count.
  Future<bool> joinClusterById({
    required String clusterId,
    required String userId,
    String? addressId,
  }) async {
    try {
      final payload = ClusterMember(
        id: generateId(),
        clusterId: clusterId,
        userId: userId,
        addressId: addressId,
        status: 'applied',
        createdAt: DateTime.now(),
      ).toMap();

      // Requires a unique constraint on (cluster_id, user_id) in Supabase
      // for onConflict to work — add one if it's not already there.
      await supabase
          .from('cluster_members')
          .upsert(payload, onConflict: 'cluster_id,user_id');
      return true;
    } catch (e) {
      debugPrint('Cluster join failed: $e');
      return false;
    }
  }

  /// Count members currently in a cluster.
  Future<int> getMemberCount(String clusterId) async {
    try {
      final response = await supabase
          .from('cluster_members')
          .select('id')
          .eq('cluster_id', clusterId);
      return (response as List).length;
    } catch (e) {
      debugPrint('Error counting cluster members: $e');
      return 0;
    }
  }

  /// True once the cluster has reached the activation threshold.
  Future<bool> isClusterActive(String clusterId) async {
    final count = await getMemberCount(clusterId);
    return count >= activationThreshold;
  }

  /// Mark a member's status as paid (call after successful Razorpay payment).
  Future<bool> markMemberPaid(String clusterId, String userId) async {
    try {
      await supabase
          .from('cluster_members')
          .update({'status': 'paid'})
          .eq('cluster_id', clusterId)
          .eq('user_id', userId);
      return true;
    } catch (e) {
      debugPrint('Error marking member paid: $e');
      return false;
    }
  }

  /// Optionally flip the cluster row itself to 'active' once threshold is
  /// met, so list views can filter on status instead of counting each time.
  Future<void> markClusterActiveIfThresholdMet(String clusterId) async {
    final active = await isClusterActive(clusterId);
    if (active) {
      try {
        await supabase
            .from('clusters')
            .update({'status': 'active'})
            .eq('id', clusterId);
      } catch (e) {
        debugPrint('Error updating cluster status: $e');
      }
    }
  }
}
