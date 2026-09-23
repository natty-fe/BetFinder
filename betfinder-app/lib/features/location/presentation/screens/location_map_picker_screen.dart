import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_panel.dart';
import '../../../../l10n/hardcoded_localizations.dart';
import '../../application/location_providers.dart';

class LocationMapPickerScreen extends ConsumerStatefulWidget {
  const LocationMapPickerScreen({super.key});

  @override
  ConsumerState<LocationMapPickerScreen> createState() => _LocationMapPickerScreenState();
}

class _LocationMapPickerScreenState extends ConsumerState<LocationMapPickerScreen> {
  static const _addisAbaba = LatLng(9.03, 38.74);
  final MapController _mapController = MapController();
  late LatLng _selected;

  @override
  void initState() {
    super.initState();
    final current = ref.read(locationControllerProvider).selectedLocation;
    _selected = current?.latitude == null || current?.longitude == null
        ? _addisAbaba
        : LatLng(current!.latitude!, current.longitude!);
  }

  @override
  Widget build(BuildContext context) {
    final isInsideEthiopia = _isInsideEthiopia(_selected);
    final selectedLabel =
        '${_selected.latitude.toStringAsFixed(5)}, ${_selected.longitude.toStringAsFixed(5)}';

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tx('Pick location on map')),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selected,
              initialZoom: 13,
              minZoom: 6,
              maxZoom: 18,
              onTap: (_, position) => setState(() => _selected = position),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.betfinder',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _selected,
                    width: 58,
                    height: 58,
                    child: Icon(Icons.location_pin, color: context.colors.primary, size: 52),
                  ),
                ],
              ),
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(context.tx('OpenStreetMap contributors')),
                ],
              ),
            ],
          ),
          Positioned(
            right: 16,
            top: 16,
            child: SafeArea(
              child: FloatingActionButton.small(
                heroTag: 'centerSelectedLocation',
                tooltip: context.tx('Center selected location'),
                onPressed: () => _mapController.move(_selected, 15),
                child: const Icon(Icons.my_location),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16 + MediaQuery.paddingOf(context).bottom,
            child: GlassPanel(
              padding: const EdgeInsets.all(14),
              radius: AppRadius.l,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tx('Selected coordinates'), style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 4),
                  Text(
                    isInsideEthiopia ? selectedLabel : '$selectedLabel - outside Ethiopia',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: isInsideEthiopia ? context.colors.inkSoft : context.colors.danger,
                          fontWeight: isInsideEthiopia ? null : FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: isInsideEthiopia ? _useSelectedLocation : null,
                      icon: const Icon(Icons.check),
                      label: Text(context.tx('Use this map location')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _useSelectedLocation() {
    ref.read(locationControllerProvider.notifier).selectMapCoordinates(
          latitude: _selected.latitude,
          longitude: _selected.longitude,
        );
    context.pop();
  }

  bool _isInsideEthiopia(LatLng position) {
    return position.latitude >= 3 &&
        position.latitude <= 15 &&
        position.longitude >= 33 &&
        position.longitude <= 48;
  }
}
