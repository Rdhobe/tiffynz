import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:tiffynz/models/cluster.dart';
import 'package:tiffynz/models/kitchen.dart';
import 'package:tiffynz/services/cluster_service.dart';
import 'package:tiffynz/services/kitchen_service.dart';
import 'package:tiffynz/services/location_service.dart';

enum MatchOutcomeType {
  directPayment,
  clusterPendingThreshold,
  clusterReadyForPayment,
  clusterSetupFailed,
  noKitchenAvailable,
}

class MatchOutcome {
  final MatchOutcomeType type;
  final Kitchen? kitchen;
  final Clusters? cluster;
  final int? memberCount;

  MatchOutcome({
    required this.type,
    this.kitchen,
    this.cluster,
    this.memberCount,
  });
}

typedef MatchStatusCallback = void Function(String message);

class KitchenMatchingService {
  final LocationService _locationService = LocationService();
  final KitchenService _kitchenService = KitchenService();
  final ClusterService _clusterService = ClusterService();

  static const double kitchenDeliveryRadiusKm = 6.0;

  Future<MatchOutcome> findMatch({
    required LatLng userLocation,
    required String userId,
    String? addressId,
    MatchStatusCallback? onStatus,
  }) async {
    onStatus?.call('Finding nearest kitchen...');

    final kitchens = await _kitchenService.getActiveKitchens();
    if (kitchens.isEmpty) {
      return MatchOutcome(type: MatchOutcomeType.noKitchenAvailable);
    }

    final nearestByRoad = await _findNearestKitchenByRoad(userLocation, kitchens);
    if (nearestByRoad == null) {
      return MatchOutcome(type: MatchOutcomeType.noKitchenAvailable);
    }

    final kitchen = nearestByRoad.kitchen;
    final distanceKm = nearestByRoad.distanceKm;

    if (distanceKm <= kitchenDeliveryRadiusKm) {
      return MatchOutcome(type: MatchOutcomeType.directPayment, kitchen: kitchen);
    }

    onStatus?.call('Finding nearest cluster...');
    Clusters? cluster = await _clusterService.findNearbyCluster(userLocation, kitchen.id);

    if (cluster == null) {
      onStatus?.call('Forming new cluster, please wait...');
      cluster = await _clusterService.createClusterAndReturn(
        kitchenId: kitchen.id,
        userLocation: userLocation,
        addressId: addressId,
      );
    }

    if (cluster == null) {
      return MatchOutcome(type: MatchOutcomeType.clusterSetupFailed, kitchen: kitchen);
    }

    final joined = await _clusterService.joinClusterById(
      clusterId: cluster.id,
      userId: userId,
      addressId: addressId,
    );

    if (!joined) {
      return MatchOutcome(
        type: MatchOutcomeType.clusterSetupFailed,
        kitchen: kitchen,
        cluster: cluster,
      );
    }

    final memberCount = await _clusterService.getMemberCount(cluster.id);
    await _clusterService.markClusterActiveIfThresholdMet(cluster.id);

    final ready = memberCount >= ClusterService.activationThreshold;

    return MatchOutcome(
      type: ready
          ? MatchOutcomeType.clusterReadyForPayment
          : MatchOutcomeType.clusterPendingThreshold,
      kitchen: kitchen,
      cluster: cluster,
      memberCount: memberCount,
    );
  }

  Future<_KitchenDistance?> _findNearestKitchenByRoad(
    LatLng userLocation,
    List<Kitchen> kitchens,
  ) async {
    _KitchenDistance? best;

    for (final kitchen in kitchens) {
      final kitchenLocation = LatLng(kitchen.latitude, kitchen.longitude);

      final roadKm = await _locationService.getRoadDistanceKm(userLocation, kitchenLocation);
      final distanceKm = roadKm ?? _locationService.calculateDistance(userLocation, kitchenLocation);

      if (best == null || distanceKm < best.distanceKm) {
        best = _KitchenDistance(kitchen: kitchen, distanceKm: distanceKm);
      }
    }

    if (best == null) {
      debugPrint('No kitchens with valid coordinates found');
    }
    return best;
  }
}

class _KitchenDistance {
  final Kitchen kitchen;
  final double distanceKm;

  _KitchenDistance({required this.kitchen, required this.distanceKm});
}
