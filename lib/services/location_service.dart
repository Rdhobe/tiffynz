// services/location_service.dart
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/kitchen.dart';
import 'package:flutter/foundation.dart';

class LocationService {
  // Provide your Maps API key at build time using --dart-define=MAPS_API_KEY=YOUR_KEY
  static const String _googleMapsApiKey = String.fromEnvironment('MAPS_API_KEY', defaultValue: '');

  /// Returns driving distance in kilometers between two points using
  /// Google Directions API. If API key is not provided, returns null.
  Future<double?> getRoadDistanceKm(LatLng origin, LatLng destination) async {
    if (_googleMapsApiKey.isEmpty) return null;

    final url = Uri.https('maps.googleapis.com', '/maps/api/directions/json', {
      'origin': '${origin.latitude},${origin.longitude}',
      'destination': '${destination.latitude},${destination.longitude}',
      'mode': 'driving',
      'key': _googleMapsApiKey,
    });

    try {
      final resp = await http.get(url).timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return null;

      final data = json.decode(resp.body) as Map<String, dynamic>;
      if (data['status'] != 'OK') return null;

      final routes = data['routes'] as List<dynamic>?;
      if (routes == null || routes.isEmpty) return null;

      int totalMeters = 0;
      final legs = (routes.first['legs'] as List<dynamic>?);
      if (legs == null) return null;
      for (final leg in legs) {
        totalMeters += (leg['distance']?['value'] as int?) ?? 0;
      }

      return totalMeters / 1000.0;
    } catch (e) {
      debugPrint('Error fetching directions: $e');
      return null;
    }
  }

  /// Find nearest kitchen by driving distance within [radiusKm].
  /// Falls back to straight-line distance if Directions API not available.
  Future<Kitchen?> getNearestKitchenByRoad(
    LatLng userLocation,
    List<Kitchen> kitchens, {
    double radiusKm = 6.0,
  }) async {
    Kitchen? best;
    double bestDistance = double.infinity;

    for (var kitchen in kitchens) {
      if (!_hasCoordinates(kitchen.latitude, kitchen.longitude)) continue;

      final kitchenLocation = LatLng(kitchen.latitude, kitchen.longitude);

      double? roadDist = await getRoadDistanceKm(userLocation, kitchenLocation);
      double distanceKm = roadDist ?? calculateDistance(userLocation, kitchenLocation);

      if (distanceKm <= radiusKm && distanceKm < bestDistance) {
        bestDistance = distanceKm;
        best = kitchen;
      }
    }

    return best;
  }
  // Calculate distance between two coordinates in km
  double calculateDistance(LatLng point1, LatLng point2) {
    return Geolocator.distanceBetween(
          point1.latitude,
          point1.longitude,
          point2.latitude,
          point2.longitude,
        ) /
        1000;
  }

  Future<LatLng> getCurrentLatLng({void Function(String message)? onStatus}) async {
    final position = await getCurrentLocation(onStatus: onStatus);

    return LatLng(position.latitude, position.longitude);
  }

  List<Kitchen> getNearbyKitchens(
    LatLng userLocation,
    List<Kitchen> kitchens, {
    double radiusKm = 6.0,
  }) {
    final nearbyKitchens = <Kitchen>[];

    for (var kitchen in kitchens) {
      if (!_hasCoordinates(kitchen.latitude, kitchen.longitude)) continue;

      final kitchenLocation = LatLng(kitchen.latitude, kitchen.longitude);
      final distance = calculateDistance(userLocation, kitchenLocation);

      if (distance <= radiusKm) {
        nearbyKitchens.add(kitchen);
      }
    }

    nearbyKitchens.sort(
      (a, b) => calculateDistance(userLocation, LatLng(a.latitude, a.longitude))
          .compareTo(
            calculateDistance(userLocation, LatLng(b.latitude, b.longitude)),
          ),
    );

    return nearbyKitchens;
  }

  bool _hasCoordinates(double latitude, double longitude) {
    return latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180 &&
        !(latitude == 0 && longitude == 0);
  }

  Stream<Position> getLocationStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    );
  }

  // Check if delivery is available (any kitchen within radius)
  Future<bool> isDeliveryAvailable(
    LatLng userLocation,
    List<Kitchen> kitchens,
  ) async {
    final nearby = getNearbyKitchens(userLocation, kitchens);
    return nearby.isNotEmpty;
  }

  /// Check delivery availability using driving distance (Directions API).
  /// Falls back to straight-line check when API not available.
  Future<bool> isDeliveryAvailableByRoad(
    LatLng userLocation,
    List<Kitchen> kitchens, {
    double radiusKm = 6.0,
  }) async {
    try {
      final nearest = await getNearestKitchenByRoad(userLocation, kitchens, radiusKm: radiusKm);
      return nearest != null;
    } catch (e) {
      debugPrint('Error checking delivery by road: $e');
      final nearby = getNearbyKitchens(userLocation, kitchens, radiusKm: radiusKm);
      return nearby.isNotEmpty;
    }
  }

  // Get current device location. If location services are off, this opens
  // the system location-settings screen so the user can turn it on, then
  // waits briefly to see if it gets enabled before giving up. If permission
  // is permanently denied, it opens the app settings screen instead, since
  // the system permission dialog won't show again at that point.
  // [onStatus], if given, is called with a human-readable status message
  // while waiting for the user to enable location — useful for driving a
  // loading screen so it doesn't look frozen during the up-to-30s wait.
  Future<Position> getCurrentLocation({
    void Function(String message)? onStatus,
  }) async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      onStatus?.call('Please enable location to continue...');
      await Geolocator.openLocationSettings();

      // openLocationSettings() just launches the settings screen — it
      // doesn't wait for the user's action — so poll briefly after it
      // returns control to us.
      onStatus?.call('Waiting for location to be enabled...');
      serviceEnabled = await _waitForLocationServiceEnabled();

      if (!serviceEnabled) {
        throw LocationServiceDisabledException();
      }

      onStatus?.call('Location enabled, continuing...');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      // Permission is permanently denied — the system prompt won't show
      // again, so send the user to app settings instead.
      onStatus?.call('Opening app settings...');
      await Geolocator.openAppSettings();
      throw Exception(
        'Location permissions are permanently denied. Please enable them from app settings.',
      );
    }

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    ).timeout(const Duration(seconds: 15));
  }

  /// Polls briefly after returning from the system location-settings
  /// screen, since there's no callback for "user toggled location on/off
  /// and came back to the app". Stops as soon as it's enabled, or after
  /// [timeout] elapses (whichever is first).
  Future<bool> _waitForLocationServiceEnabled({
    Duration timeout = const Duration(seconds: 30),
    Duration interval = const Duration(milliseconds: 500),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      if (await Geolocator.isLocationServiceEnabled()) return true;
      await Future.delayed(interval);
    }
    return await Geolocator.isLocationServiceEnabled();
  }

  // Get address from coordinates
  Future<String> getAddressFromCoordinates(LatLng position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        final addressParts = [
          place.name,
          place.street,
          place.subLocality,
          place.locality,
          place.administrativeArea,
          place.postalCode,
        ].where((part) => part != null && part.isNotEmpty);

        return addressParts.join(', ');
      }
    } catch (e) {
      debugPrint('Error getting address: $e');
    }
    return 'Address not found';
  }

  Future<bool> hasLocationAccess() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) return false;

    LocationPermission permission = await Geolocator.checkPermission();

    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  // Get coordinates from address string
  Future<LatLng?> getCoordinatesFromAddress(String address) async {
    try {
      List<Location> locations = await locationFromAddress(address);
      if (locations.isNotEmpty) {
        final location = locations.first;
        return LatLng(location.latitude, location.longitude);
      }
    } catch (e) {
      debugPrint('Error getting coordinates: $e');
    }
    return null;
  }
}