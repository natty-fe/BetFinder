import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../../application/location_state.dart';
import '../../domain/entities/ethiopian_location.dart';

class DeviceLocationResult {
  final EthiopianLocation? location;
  final LocationFailureReason? failureReason;

  const DeviceLocationResult.success(this.location) : failureReason = null;
  const DeviceLocationResult.failure(this.failureReason) : location = null;
}

class DeviceLocationService {
  Future<DeviceLocationResult> detectCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return const DeviceLocationResult.failure(LocationFailureReason.serviceDisabled);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      return const DeviceLocationResult.failure(LocationFailureReason.permissionDenied);
    }

    if (permission == LocationPermission.deniedForever) {
      return const DeviceLocationResult.failure(
        LocationFailureReason.permissionPermanentlyDenied,
      );
    }

    try {
      final position = await _currentOrLastKnownPosition();
      if (position == null) {
        return const DeviceLocationResult.failure(LocationFailureReason.unknown);
      }

      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      ).timeout(const Duration(seconds: 8), onTimeout: () => const <Placemark>[]);
      final placemark = placemarks.isNotEmpty ? placemarks.first : null;
      final country = placemark?.country ?? '';

      if (country.isNotEmpty && !_isEthiopia(country)) {
        return const DeviceLocationResult.failure(LocationFailureReason.outsideEthiopia);
      }

      if (country.isEmpty && !_looksInsideEthiopia(position)) {
        return const DeviceLocationResult.failure(LocationFailureReason.outsideEthiopia);
      }

      return DeviceLocationResult.success(
        EthiopianLocation(
          country: 'Ethiopia',
          region: _clean(placemark?.administrativeArea, fallback: 'Addis Ababa'),
          city: _clean(placemark?.locality, fallback: 'Addis Ababa'),
          subcity: _clean(placemark?.subAdministrativeArea, fallback: 'Bole'),
          woreda: _clean(placemark?.subLocality, fallback: 'Unknown'),
          latitude: position.latitude,
          longitude: position.longitude,
        ),
      );
    } catch (_) {
      return const DeviceLocationResult.failure(LocationFailureReason.unknown);
    }
  }

  Future<Position?> _currentOrLastKnownPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
    } catch (_) {
      return Geolocator.getLastKnownPosition();
    }
  }

  bool _isEthiopia(String country) {
    return country.trim().toLowerCase() == 'ethiopia';
  }

  bool _looksInsideEthiopia(Position position) {
    return position.latitude >= 3 &&
        position.latitude <= 15 &&
        position.longitude >= 33 &&
        position.longitude <= 48;
  }

  String _clean(String? value, {required String fallback}) {
    final cleaned = value?.trim();
    if (cleaned == null || cleaned.isEmpty) return fallback;
    return cleaned;
  }
}
