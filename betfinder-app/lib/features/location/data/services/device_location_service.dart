import 'dart:math' as math;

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

      // Extremely coarse browser/IP locations are guesses and often land in
      // the wrong country. Moderate coarse readings inside Ethiopia can still
      // be useful as a starting point, then the user can refine manually/map.
      if (position.accuracy > 50000) {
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
          timeLimit: const Duration(seconds: 8),
          forceLocationManager: true, // Force direct GPS if Fused is fuzzy
        ),
      ).timeout(const Duration(seconds: 10));
    } catch (_) {
      try {
        // Fallback to standard settings if Android-specific fails
        return await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.best,
            timeLimit: Duration(seconds: 6),
          ),
        ).timeout(const Duration(seconds: 8));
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
    final coordinateMatch = _matchCoordinates(position, regions);
    final placemarkMatch = _matchPlacemark(placemark, regions);
    final selected = _preferCoordinateMatch(
      position: position,
      coordinateMatch: coordinateMatch,
      placemarkMatch: placemarkMatch,
    ) ?? _nearestKnownLocation(position, regions);
    if (selected == null) {
      throw StateError('Detected coordinates did not match the Ethiopia hierarchy confidently.');
    }
    final geocoderWoreda = _clean(placemark?.subLocality, fallback: selected.woreda);

    return EthiopianLocation(
      country: 'Ethiopia',
      region: selected.region,
      city: selected.region == 'Addis Ababa' ? 'Addis Ababa' : selected.city,
      subcity: selected.subcity,
      woreda: _bestWoreda(selected, geocoderWoreda, regions),
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  EthiopianLocation? _preferCoordinateMatch({
    required Position position,
    required EthiopianLocation? coordinateMatch,
    required EthiopianLocation? placemarkMatch,
  }) {
    if (coordinateMatch == null) return placemarkMatch;

    // Addis reverse-geocoding commonly returns only "Addis Ababa", which makes
    // text matching pick the first subcity. Coordinates are more reliable here.
    if (_isInsideAddisAbaba(position)) return coordinateMatch;

    return placemarkMatch ?? coordinateMatch;
  }

  EthiopianLocation? _nearestKnownLocation(
    Position position,
    List<EthiopiaRegionOption> regions,
  ) {
    _KnownLocationAnchor? nearest;
    var nearestDistanceKm = double.infinity;

    for (final anchor in _knownLocationAnchors) {
      final distanceKm = _distanceKm(
        position.latitude,
        position.longitude,
        anchor.latitude,
        anchor.longitude,
      );
      if (distanceKm < nearestDistanceKm) {
        nearestDistanceKm = distanceKm;
        nearest = anchor;
      }
    }

    if (nearest == null || nearestDistanceKm > 120) return null;
    final location = _locationForAnchor(nearest, regions);
    return location?.copyWith(
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  bool _isInsideAddisAbaba(Position position) {
    return position.latitude >= 8.80 &&
        position.latitude <= 9.15 &&
        position.longitude >= 38.60 &&
        position.longitude <= 39.02;
  }

  EthiopianLocation? _matchCoordinates(
    Position position,
    List<EthiopiaRegionOption> regions,
  ) {
    _KnownLocationAnchor? nearest;
    var nearestDistanceKm = double.infinity;

    for (final anchor in _knownLocationAnchors) {
      final distanceKm = _distanceKm(
        position.latitude,
        position.longitude,
        anchor.latitude,
        anchor.longitude,
      );
      if (distanceKm < nearestDistanceKm) {
        nearestDistanceKm = distanceKm;
        nearest = anchor;
      }
    }

    if (nearest == null || nearestDistanceKm > nearest.maxDistanceKm) {
      return null;
    }

    final location = _locationForAnchor(nearest, regions);
    if (location == null) return null;

    return location.copyWith(
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  EthiopianLocation? _locationForAnchor(
    _KnownLocationAnchor anchor,
    List<EthiopiaRegionOption> regions,
  ) {
    for (final region in regions) {
      if (_normalize(region.name) != _normalize(anchor.region)) continue;

      for (final city in region.cities) {
        final cityName = _normalize(city.name);
        final matchesCity = anchor.cityAliases.any(
          (alias) => cityName == _normalize(alias),
        );
        if (!matchesCity) continue;

        return EthiopianLocation(
          country: 'Ethiopia',
          region: region.name,
          city: region.name == 'Addis Ababa' ? 'Addis Ababa' : city.name,
          subcity: city.name,
          woreda: city.woredas.first,
        );
      }
    }

    return null;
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
      (city) => city.name == selected.subcity,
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

  double _distanceKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _radians(lat2 - lat1);
    final dLon = _radians(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_radians(lat1)) *
            math.cos(_radians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  double _radians(double degrees) => degrees * math.pi / 180;
}

class _KnownLocationAnchor {
  final String region;
  final List<String> cityAliases;
  final double latitude;
  final double longitude;
  final double maxDistanceKm;

  const _KnownLocationAnchor({
    required this.region,
    required this.cityAliases,
    required this.latitude,
    required this.longitude,
    required this.maxDistanceKm,
  });
}

const _knownLocationAnchors = [
  _KnownLocationAnchor(
    region: 'Addis Ababa',
    cityAliases: ['Bole', 'Bole Sub City'],
    latitude: 8.997,
    longitude: 38.787,
    maxDistanceKm: 12,
  ),
  _KnownLocationAnchor(
    region: 'Addis Ababa',
    cityAliases: ['Yeka', 'Yeka Sub City'],
    latitude: 9.035,
    longitude: 38.820,
    maxDistanceKm: 12,
  ),
  _KnownLocationAnchor(
    region: 'Addis Ababa',
    cityAliases: ['Lemi Kura', 'Lemi Kura Sub City'],
    latitude: 9.035,
    longitude: 38.875,
    maxDistanceKm: 12,
  ),
  _KnownLocationAnchor(
    region: 'Addis Ababa',
    cityAliases: ['Kirkos', 'Kirkos Sub City'],
    latitude: 9.010,
    longitude: 38.760,
    maxDistanceKm: 10,
  ),
  _KnownLocationAnchor(
    region: 'Addis Ababa',
    cityAliases: ['Arada', 'Arada Sub City'],
    latitude: 9.036,
    longitude: 38.755,
    maxDistanceKm: 10,
  ),
  _KnownLocationAnchor(
    region: 'Addis Ababa',
    cityAliases: ['Lideta', 'Lideta Sub City'],
    latitude: 9.010,
    longitude: 38.735,
    maxDistanceKm: 10,
  ),
  _KnownLocationAnchor(
    region: 'Addis Ababa',
    cityAliases: ['Addis Ketema', 'Addis Ketema Sub City'],
    latitude: 9.035,
    longitude: 38.725,
    maxDistanceKm: 10,
  ),
  _KnownLocationAnchor(
    region: 'Addis Ababa',
    cityAliases: ['Gullele', 'Gulele', 'Gulele Sub City'],
    latitude: 9.065,
    longitude: 38.730,
    maxDistanceKm: 12,
  ),
  _KnownLocationAnchor(
    region: 'Addis Ababa',
    cityAliases: ['Kolfe Keranio', 'Kolfe Keraniyo', 'Kolfe Keraniyo Sub City'],
    latitude: 9.030,
    longitude: 38.680,
    maxDistanceKm: 13,
  ),
  _KnownLocationAnchor(
    region: 'Addis Ababa',
    cityAliases: ['Nifas Silk-Lafto', 'Nifas Silk Lafto', 'Nifas Silk Lafto Sub City'],
    latitude: 8.950,
    longitude: 38.720,
    maxDistanceKm: 13,
  ),
  _KnownLocationAnchor(
    region: 'Addis Ababa',
    cityAliases: ['Akaky Kaliti', 'Akaki Kality', 'Akaki Kality Sub City'],
    latitude: 8.880,
    longitude: 38.790,
    maxDistanceKm: 13,
  ),
  _KnownLocationAnchor(
    region: 'Amhara',
    cityAliases: ['Bahir Dar'],
    latitude: 11.593,
    longitude: 37.390,
    maxDistanceKm: 35,
  ),
  _KnownLocationAnchor(
    region: 'Amhara',
    cityAliases: ['Gondar'],
    latitude: 12.607,
    longitude: 37.466,
    maxDistanceKm: 35,
  ),
  _KnownLocationAnchor(
    region: 'Oromia',
    cityAliases: ['Adama'],
    latitude: 8.541,
    longitude: 39.269,
    maxDistanceKm: 35,
  ),
  _KnownLocationAnchor(
    region: 'Oromia',
    cityAliases: ['Bishoftu'],
    latitude: 8.752,
    longitude: 38.978,
    maxDistanceKm: 30,
  ),
  _KnownLocationAnchor(
    region: 'Sidama',
    cityAliases: ['Hawassa'],
    latitude: 7.062,
    longitude: 38.477,
    maxDistanceKm: 35,
  ),
  _KnownLocationAnchor(
    region: 'Dire Dawa',
    cityAliases: ['Dire Dawa', 'Dire Dawa urban'],
    latitude: 9.600,
    longitude: 41.866,
    maxDistanceKm: 35,
  ),
  _KnownLocationAnchor(
    region: 'Tigray',
    cityAliases: ['Mekelle'],
    latitude: 13.496,
    longitude: 39.476,
    maxDistanceKm: 35,
  ),
];
