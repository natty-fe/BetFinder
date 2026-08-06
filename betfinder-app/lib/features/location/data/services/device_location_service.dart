import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../../application/location_state.dart';
import '../ethiopia_location_options.dart';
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
        _resolveKnownLocation(
          position: position,
          placemark: placemark,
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

  EthiopianLocation _resolveKnownLocation({
    required Position position,
    required Placemark? placemark,
  }) {
    final textMatch = _matchPlacemark(placemark);
    final coordinateMatch = _nearestKnownCity(position);
    final selected = textMatch ?? coordinateMatch ?? ethiopiaLocationOptions.first;
    final geocoderWoreda = _clean(placemark?.subLocality, fallback: selected.woreda);

    return EthiopianLocation(
      country: 'Ethiopia',
      region: selected.region,
      city: selected.city,
      subcity: selected.subcity,
      woreda: _bestWoreda(selected, geocoderWoreda),
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  EthiopianLocation? _matchPlacemark(Placemark? placemark) {
    if (placemark == null) return null;
    final haystack = [
      placemark.administrativeArea,
      placemark.subAdministrativeArea,
      placemark.locality,
      placemark.subLocality,
      placemark.street,
    ].whereType<String>().map(_normalize).join(' ');

    if (haystack.trim().isEmpty) return null;

    for (final location in ethiopiaLocationOptions) {
      final city = _normalize(location.city);
      final woreda = _normalize(location.woreda);
      if (haystack.contains(city) || haystack.contains(woreda)) {
        return location;
      }
    }
    return null;
  }

  EthiopianLocation? _nearestKnownCity(Position position) {
    _CityCoordinate? nearest;
    var nearestKm = double.infinity;

    for (final candidate in _cityCoordinates) {
      final km = Geolocator.distanceBetween(
            position.latitude,
            position.longitude,
            candidate.latitude,
            candidate.longitude,
          ) /
          1000;
      if (km < nearestKm) {
        nearestKm = km;
        nearest = candidate;
      }
    }

    if (nearest == null || nearestKm > 95) return null;

    final region = ethiopiaRegions.firstWhere(
      (region) => region.name == nearest!.region,
      orElse: () => ethiopiaRegions.first,
    );
    final city = region.cities.firstWhere(
      (city) => city.name == nearest!.city,
      orElse: () => region.cities.first,
    );

    return EthiopianLocation(
      country: 'Ethiopia',
      region: region.name,
      city: city.name,
      subcity: city.name,
      woreda: city.woredas.first,
    );
  }

  String _bestWoreda(EthiopianLocation selected, String geocoderWoreda) {
    final region = ethiopiaRegions.firstWhere(
      (region) => region.name == selected.region,
      orElse: () => ethiopiaRegions.first,
    );
    final city = region.cities.firstWhere(
      (city) => city.name == selected.city,
      orElse: () => region.cities.first,
    );
    final normalizedGeocoderWoreda = _normalize(geocoderWoreda);
    for (final woreda in city.woredas) {
      if (_normalize(woreda) == normalizedGeocoderWoreda) return woreda;
    }
    return selected.woreda;
  }

  String _normalize(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ');
  }
}

class _CityCoordinate {
  final String region;
  final String city;
  final double latitude;
  final double longitude;

  const _CityCoordinate({
    required this.region,
    required this.city,
    required this.latitude,
    required this.longitude,
  });
}

const _cityCoordinates = [
  _CityCoordinate(region: 'Addis Ababa', city: 'Addis Ababa', latitude: 9.03, longitude: 38.74),
  _CityCoordinate(region: 'Afar', city: 'Semera', latitude: 11.79, longitude: 41.01),
  _CityCoordinate(region: 'Afar', city: 'Asayita', latitude: 11.57, longitude: 41.44),
  _CityCoordinate(region: 'Afar', city: 'Awash', latitude: 8.98, longitude: 40.17),
  _CityCoordinate(region: 'Amhara', city: 'Bahir Dar', latitude: 11.59, longitude: 37.39),
  _CityCoordinate(region: 'Amhara', city: 'Gondar', latitude: 12.60, longitude: 37.47),
  _CityCoordinate(region: 'Amhara', city: 'Dessie', latitude: 11.13, longitude: 39.63),
  _CityCoordinate(region: 'Amhara', city: 'Debre Birhan', latitude: 9.68, longitude: 39.53),
  _CityCoordinate(region: 'Amhara', city: 'Debre Markos', latitude: 10.34, longitude: 37.72),
  _CityCoordinate(region: 'Benishangul-Gumuz', city: 'Assosa', latitude: 10.07, longitude: 34.53),
  _CityCoordinate(region: 'Benishangul-Gumuz', city: 'Gilgel Beles', latitude: 11.18, longitude: 36.32),
  _CityCoordinate(region: 'Benishangul-Gumuz', city: 'Metekel', latitude: 11.00, longitude: 36.50),
  _CityCoordinate(region: 'Central Ethiopia', city: 'Wolkite', latitude: 8.29, longitude: 37.78),
  _CityCoordinate(region: 'Central Ethiopia', city: 'Hosaena', latitude: 7.55, longitude: 37.85),
  _CityCoordinate(region: 'Central Ethiopia', city: 'Butajira', latitude: 8.12, longitude: 38.37),
  _CityCoordinate(region: 'Central Ethiopia', city: 'Sodo', latitude: 6.86, longitude: 37.76),
  _CityCoordinate(region: 'Dire Dawa', city: 'Dire Dawa', latitude: 9.60, longitude: 41.86),
  _CityCoordinate(region: 'Gambella', city: 'Gambella', latitude: 8.25, longitude: 34.59),
  _CityCoordinate(region: 'Gambella', city: 'Itang', latitude: 8.20, longitude: 34.27),
  _CityCoordinate(region: 'Gambella', city: 'Agnuak', latitude: 7.78, longitude: 34.60),
  _CityCoordinate(region: 'Harari', city: 'Harar', latitude: 9.31, longitude: 42.13),
  _CityCoordinate(region: 'Oromia', city: 'Adama', latitude: 8.54, longitude: 39.27),
  _CityCoordinate(region: 'Oromia', city: 'Jimma', latitude: 7.67, longitude: 36.83),
  _CityCoordinate(region: 'Oromia', city: 'Bishoftu', latitude: 8.75, longitude: 38.99),
  _CityCoordinate(region: 'Oromia', city: 'Shashamane', latitude: 7.20, longitude: 38.60),
  _CityCoordinate(region: 'Oromia', city: 'Nekemte', latitude: 9.09, longitude: 36.55),
  _CityCoordinate(region: 'Oromia', city: 'Ambo', latitude: 8.98, longitude: 37.86),
  _CityCoordinate(region: 'Oromia', city: 'Bale Robe', latitude: 7.12, longitude: 40.00),
  _CityCoordinate(region: 'Sidama', city: 'Hawassa', latitude: 7.05, longitude: 38.48),
  _CityCoordinate(region: 'Sidama', city: 'Yirgalem', latitude: 6.75, longitude: 38.42),
  _CityCoordinate(region: 'Sidama', city: 'Aleta Wondo', latitude: 6.60, longitude: 38.42),
  _CityCoordinate(region: 'Somali', city: 'Jigjiga', latitude: 9.35, longitude: 42.80),
  _CityCoordinate(region: 'Somali', city: 'Degehabur', latitude: 8.22, longitude: 43.57),
  _CityCoordinate(region: 'Somali', city: 'Gode', latitude: 5.95, longitude: 43.45),
  _CityCoordinate(region: 'Somali', city: 'Kebri Dehar', latitude: 6.74, longitude: 44.28),
  _CityCoordinate(region: 'South Ethiopia', city: 'Arba Minch', latitude: 6.03, longitude: 37.55),
  _CityCoordinate(region: 'South Ethiopia', city: 'Jinka', latitude: 5.79, longitude: 36.57),
  _CityCoordinate(region: 'South Ethiopia', city: 'Dilla', latitude: 6.41, longitude: 38.31),
  _CityCoordinate(region: 'South Ethiopia', city: 'Sawla', latitude: 6.29, longitude: 36.88),
  _CityCoordinate(region: 'South West Ethiopia Peoples', city: 'Bonga', latitude: 7.27, longitude: 36.24),
  _CityCoordinate(region: 'South West Ethiopia Peoples', city: 'Mizan Aman', latitude: 6.99, longitude: 35.58),
  _CityCoordinate(region: 'South West Ethiopia Peoples', city: 'Tepi', latitude: 7.20, longitude: 35.45),
  _CityCoordinate(region: 'Tigray', city: 'Mekelle', latitude: 13.50, longitude: 39.48),
  _CityCoordinate(region: 'Tigray', city: 'Adigrat', latitude: 14.28, longitude: 39.46),
  _CityCoordinate(region: 'Tigray', city: 'Axum', latitude: 14.12, longitude: 38.72),
  _CityCoordinate(region: 'Tigray', city: 'Shire', latitude: 14.10, longitude: 38.28),
];
