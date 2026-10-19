import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../data/ethiopia_location_options.dart';
import '../../domain/entities/ethiopian_location.dart';

class ManualLocationPicker extends StatelessWidget {
  final EthiopianLocation selected;
  final List<EthiopiaRegionOption> regionOptions;
  final ValueChanged<EthiopianLocation> onChanged;
  final bool showTitle;

  const ManualLocationPicker({
    super.key,
    required this.selected,
    required this.regionOptions,
    required this.onChanged,
    this.showTitle = true,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final selectedRegion = _regionFor(selected);
    final selectedCity = _cityFor(selectedRegion, selected);
    final selectedWoreda = selectedCity.woredas.contains(selected.woreda)
        ? selected.woreda
        : selectedCity.woredas.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTitle) ...[
          Text(
            l10n.locationManualTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
        ],
        DropdownButtonFormField<EthiopiaRegionOption>(
          initialValue: selectedRegion,
          isExpanded: true,
          items: regionOptions.map((region) {
            return DropdownMenuItem(
              value: region,
              child: Text(region.name, overflow: TextOverflow.ellipsis),
            );
          }).toList(),
          onChanged: (region) {
            if (region == null) return;
            final city = region.cities.first;
            onChanged(_locationFrom(region, city, city.woredas.first));
          },
          decoration: InputDecoration(labelText: l10n.locationRegionLabel),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<EthiopiaCityOption>(
          initialValue: selectedCity,
          isExpanded: true,
          items: selectedRegion.cities.map((city) {
            return DropdownMenuItem(
              value: city,
              child: Text(city.name, overflow: TextOverflow.ellipsis),
            );
          }).toList(),
          onChanged: (city) {
            if (city == null) return;
            onChanged(_locationFrom(selectedRegion, city, city.woredas.first));
          },
          decoration: InputDecoration(
            labelText: selectedRegion.name == 'Addis Ababa' ? 'Subcity' : l10n.locationCityLabel,
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: selectedWoreda,
          isExpanded: true,
          items: selectedCity.woredas.map((woreda) {
            return DropdownMenuItem(
              value: woreda,
              child: Text(woreda, overflow: TextOverflow.ellipsis),
            );
          }).toList(),
          onChanged: (woreda) {
            if (woreda == null) return;
            onChanged(_locationFrom(selectedRegion, selectedCity, woreda));
          },
          decoration: InputDecoration(labelText: l10n.locationWoredaLabel),
        ),
      ],
    );
  }

  EthiopiaRegionOption _regionFor(EthiopianLocation location) {
    return regionOptions.firstWhere(
      (region) => region.name == location.region,
      orElse: () => regionOptions.first,
    );
  }

  EthiopiaCityOption _cityFor(EthiopiaRegionOption region, EthiopianLocation location) {
    return region.cities.firstWhere(
      (city) => city.name == location.subcity,
      orElse: () => region.cities.first,
    );
  }

  EthiopianLocation _locationFrom(
    EthiopiaRegionOption region,
    EthiopiaCityOption city,
    String woreda,
  ) {
    return EthiopianLocation(
      country: 'Ethiopia',
      region: region.name,
      city: region.name == 'Addis Ababa' ? 'Addis Ababa' : city.name,
      subcity: city.name,
      woreda: woreda,
    );
  }
}
