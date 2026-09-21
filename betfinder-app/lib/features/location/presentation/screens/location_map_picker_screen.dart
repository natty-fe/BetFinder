import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_panel.dart';
import '../../application/location_providers.dart';

class LocationMapPickerScreen extends ConsumerStatefulWidget {
  const LocationMapPickerScreen({super.key});

  @override
  ConsumerState<LocationMapPickerScreen> createState() => _LocationMapPickerScreenState();
}

class _LocationMapPickerScreenState extends ConsumerState<LocationMapPickerScreen> {
  static const _addisAbaba = LatLng(9.03, 38.74);
  late LatLng _selected;
  late final TextEditingController _latitudeController;
  late final TextEditingController _longitudeController;

  @override
  void initState() {
    super.initState();
    final current = ref.read(locationControllerProvider).selectedLocation;
    _selected = current?.latitude == null || current?.longitude == null
        ? _addisAbaba
        : LatLng(current!.latitude!, current.longitude!);
    _latitudeController = TextEditingController(text: _selected.latitude.toStringAsFixed(5));
    _longitudeController = TextEditingController(text: _selected.longitude.toStringAsFixed(5));
  }

  @override
  void dispose() {
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isInsideEthiopia = _isInsideEthiopia(_selected);
    final selectedLabel =
        '${_selected.latitude.toStringAsFixed(5)}, ${_selected.longitude.toStringAsFixed(5)}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick location on map'),
      ),
      body: kIsWeb ? _buildWebCoordinatePicker(context, isInsideEthiopia, selectedLabel) : Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(target: _selected, zoom: 13),
            myLocationButtonEnabled: true,
            myLocationEnabled: true,
            zoomControlsEnabled: false,
            markers: {
              Marker(
                markerId: const MarkerId('selected-location'),
                position: _selected,
                draggable: true,
                onDragEnd: (position) => setState(() => _selected = position),
              ),
            },
            onTap: (position) => setState(() => _selected = position),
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
                  Text('Selected coordinates', style: Theme.of(context).textTheme.labelLarge),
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
                      onPressed: () {
                        if (!isInsideEthiopia) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Choose a location inside Ethiopia.')),
                          );
                          return;
                        }
                        ref.read(locationControllerProvider.notifier).selectMapCoordinates(
                              latitude: _selected.latitude,
                              longitude: _selected.longitude,
                            );
                        context.pop();
                      },
                      icon: const Icon(Icons.check),
                      label: const Text('Use this map location'),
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

  Widget _buildWebCoordinatePicker(
    BuildContext context,
    bool isInsideEthiopia,
    String selectedLabel,
  ) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: GlassPanel(
            padding: const EdgeInsets.all(18),
            radius: AppRadius.l,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Map picker', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  'Google Maps needs a web API key before the live map can load. Enter coordinates manually for now.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.inkSoft),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _latitudeController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  decoration: const InputDecoration(
                    labelText: 'Latitude',
                    prefixIcon: Icon(Icons.north_outlined),
                  ),
                  onChanged: (_) => _syncCoordinatesFromFields(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _longitudeController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  decoration: const InputDecoration(
                    labelText: 'Longitude',
                    prefixIcon: Icon(Icons.east_outlined),
                  ),
                  onChanged: (_) => _syncCoordinatesFromFields(),
                ),
                const SizedBox(height: 12),
                Text(
                  isInsideEthiopia ? selectedLabel : '$selectedLabel - outside Ethiopia',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: isInsideEthiopia ? context.colors.inkSoft : context.colors.danger,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: isInsideEthiopia ? _useSelectedLocation : null,
                    icon: const Icon(Icons.check),
                    label: const Text('Use this location'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _syncCoordinatesFromFields() {
    final latitude = double.tryParse(_latitudeController.text.trim());
    final longitude = double.tryParse(_longitudeController.text.trim());
    if (latitude == null || longitude == null) {
      setState(() {});
      return;
    }
    setState(() => _selected = LatLng(latitude, longitude));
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
