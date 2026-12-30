import 'dart:math' as math;
import 'package:geolocator/geolocator.dart';

class UserCoordinates {
  const UserCoordinates({
    required this.latitude,
    required this.longitude,
    this.label = 'Current location',
  });

  final double latitude;
  final double longitude;
  final String label;

  String get formatted =>
      '${latitude.toStringAsFixed(3)}, ${longitude.toStringAsFixed(3)}';
}

class LocationResult {
  const LocationResult({
    this.coordinates,
    this.errorMessage,
  });

  final UserCoordinates? coordinates;
  final String? errorMessage;

  bool get isSuccess => coordinates != null;
}

abstract class LocationService {
  Future<LocationResult> getCurrentLocation();

  /// Computes great-circle distance in kilometers using the Haversine formula.
  static double distanceKmBetween({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) {
    const earthRadiusKm = 6371.0;
    final dLat = _toRadians(endLat - startLat);
    final dLng = _toRadians(endLng - startLng);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(startLat)) *
            math.cos(_toRadians(endLat)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _toRadians(double degrees) => degrees * (math.pi / 180.0);
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<LocationResult> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationResult(
          errorMessage: 'Turn on device GPS/Location Services to sort nearby.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult(
          errorMessage:
              'Location permission denied. Allow access to rank nearest shops.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(
          errorMessage:
              'Location permission is permanently denied. Enable it in Android Settings.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );

      return LocationResult(
        coordinates: UserCoordinates(
          latitude: position.latitude,
          longitude: position.longitude,
        ),
      );
    } catch (_) {
      return const LocationResult(
        errorMessage: 'Could not determine your GPS location. Please retry.',
      );
    }
  }
}
