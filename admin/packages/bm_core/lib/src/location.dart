import 'package:bm_api/bm_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

enum LocationFailure { denied, unavailable }

/// The phone's position for 'Near me'. Location permission is requested
/// only here, at the moment the user asks for it (SEARCH-02).
class DeviceLocation {
  const DeviceLocation();

  /// Returns the position, or the reason it is not available.
  ///
  /// [precise] is for pinning a property ('I am at the property'), which
  /// needs GPS. 'Near me' searches a radius in kilometres, so it uses the
  /// quicker network position and leaves the GPS radio off.
  Future<({GeoPoint? point, LocationFailure? failure})> current({bool precise = false}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return (point: null, failure: LocationFailure.unavailable);
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        return (point: null, failure: LocationFailure.denied);
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: precise ? LocationAccuracy.high : LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 12),
        ),
      );
      return (point: (lat: p.latitude, lng: p.longitude), failure: null);
    } on Exception {
      return (point: null, failure: LocationFailure.unavailable);
    }
  }
}

final deviceLocationProvider = Provider<DeviceLocation>((ref) => const DeviceLocation());
