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

      // If accuracy is worse than 200m, it's likely using cell-tower 'guessing'
      // instead of exact GPS pinning. We can consider this a failure for 'Exact' pinning.
      if (position.accuracy > 200) {
        // We still try to proceed but we should be aware it's a guess.
        // For a high-quality production app, you might want to retry here.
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

      final regions = await _loadRegions();
      return DeviceLocationResult.success(
        _resolveKnownLocation(
          position: position,
          placemark: placemark,
          regions: regions,
        ),
      );
    } catch (_) {
      return const DeviceLocationResult.failure(LocationFailureReason.unknown);
    }
  }

  Future<Position?> _currentOrLastKnownPosition() async {
    try {
      // Use Android-specific settings to request high-precision 'fine' location.
      // This helps prevent the app from 'guessing' with coarse/cached data.
      return await Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: const Duration(seconds: 25),
          forceLocationManager: true, // Force direct GPS if Fused is fuzzy
        ),
      );
    } catch (_) {
      try {
        // Fallback to standard settings if Android-specific fails
        return await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.best,
            timeLimit: Duration(seconds: 15),
          ),
        );
      } catch (_) {
        return await Geolocator.getLastKnownPosition();
      }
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
    required List<EthiopiaRegionOption> regions,
  }) {
    final selected = _matchPlacemark(placemark, regions);
    if (selected == null) {
      throw StateError('Detected coordinates did not match the Ethiopia hierarchy confidently.');
    }
    final geocoderWoreda = _clean(placemark?.subLocality, fallback: selected.woreda);

    return EthiopianLocation(
      country: 'Ethiopia',
      region: selected.region,
      city: selected.region == 'Addis Ababa' ? 'Addis Ababa' : selected.city,
      subcity: selected.city,
      woreda: _bestWoreda(selected, geocoderWoreda, regions),
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  Future<List<EthiopiaRegionOption>> _loadRegions() async {
    try {
      final regions = await loadEthiopiaRegionsFromAsset();
      if (regions.isNotEmpty) return regions;
    } catch (_) {
      // Fall back to the small built-in list if the asset cannot be loaded.
    }
    return ethiopiaRegions;
  }

  EthiopianLocation? _matchPlacemark(
    Placemark? placemark,
    List<EthiopiaRegionOption> regions,
  ) {
    if (placemark == null) return null;
    final adminText = _normalize([
      placemark.administrativeArea,
      placemark.subAdministrativeArea,
      placemark.locality,
      placemark.subLocality,
    ].whereType<String>().join(' '));
    final streetText = _normalize(placemark.street ?? '');
    final fullText = '$adminText $streetText'.trim();

    if (fullText.isEmpty) return null;

    EthiopianLocation? best;
    var bestScore = 0;

    for (final region in regions) {
      final regionName = _normalize(region.name);
      for (final city in region.cities) {
        final cityName = _normalize(city.name);
        for (final woreda in city.woredas) {
          final woredaName = _normalize(woreda);
          var score = 0;
          if (_containsName(adminText, regionName)) score += 8;
          if (_containsName(adminText, cityName)) score += 12;
          if (_containsName(adminText, woredaName)) score += 16;
          if (_containsName(streetText, cityName)) score += 3;
          if (_containsName(streetText, woredaName)) score += 4;

          if (score > bestScore) {
            bestScore = score;
            best = EthiopianLocation(
              country: 'Ethiopia',
              region: region.name,
              city: city.name,
              subcity: city.name,
              woreda: woreda,
            );
          }
        }
      }
    }

    return bestScore >= 8 ? best : null;
  }

  String _bestWoreda(
    EthiopianLocation selected,
    String geocoderWoreda,
    List<EthiopiaRegionOption> regions,
  ) {
    final region = regions.firstWhere(
      (region) => region.name == selected.region,
      orElse: () => regions.first,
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

  bool _containsName(String haystack, String needle) {
    if (haystack.isEmpty || needle.isEmpty) return false;
    return haystack == needle ||
        haystack.startsWith('$needle ') ||
        haystack.endsWith(' $needle') ||
        haystack.contains(' $needle ');
  }
}
