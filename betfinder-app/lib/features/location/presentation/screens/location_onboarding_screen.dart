import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/location_providers.dart';
import '../../data/ethiopia_location_options.dart';
import '../../domain/entities/ethiopian_location.dart';
import '../location_failure_text.dart';

class LocationOnboardingScreen extends ConsumerStatefulWidget {
  const LocationOnboardingScreen({super.key});

  @override
  ConsumerState<LocationOnboardingScreen> createState() => _LocationOnboardingScreenState();
}

class _LocationOnboardingScreenState extends ConsumerState<LocationOnboardingScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(locationControllerProvider.notifier).loadSavedLocation(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(locationControllerProvider);
    final regionOptions = ref.watch(ethiopiaRegionOptionsProvider).valueOrNull ?? ethiopiaRegions;
    final controller = ref.read(locationControllerProvider.notifier);
    final selected = state.selectedLocation ?? ethiopiaLocationOptions.first;
    final errorText = locationFailureText(l10n, state.failureReason);

    ref.listen(locationControllerProvider, (previous, next) {
      if (next.isConfirmed) {
        context.go(AppRoutePaths.home);
      }
    });

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 32, 22, 24),
          children: [
            const _LocationTrail(),
            const SizedBox(height: 18),
            Text(
              l10n.locationOnboardingTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 10),
            Text(
              l10n.locationOnboardingSubtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 26),
            if (state.isLoadingSavedLocation) ...[
              LinearProgressIndicator(color: context.colors.accent),
              const SizedBox(height: 16),
            ],
            _DetectedLocationCard(location: selected),
            if (errorText != null) ...[
              const SizedBox(height: 12),
              _ErrorBanner(message: errorText),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: state.isDetecting || state.isSaving || state.isLoadingSavedLocation
                  ? null
                  : controller.detectLocation,
              icon: state.isDetecting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),
              label: Text(
                state.isDetecting ? l10n.locationDetectingButton : l10n.locationDetectButton,
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: state.isSaving || state.isLoadingSavedLocation
                  ? null
                  : controller.chooseManualEntry,
              icon: const Icon(Icons.edit_location_alt_outlined),
              label: Text(l10n.locationManualButton),
            ),
            if (state.isManualEntry) ...[
              const SizedBox(height: 22),
              _ManualLocationPicker(
                selected: selected,
                regionOptions: regionOptions,
                onChanged: controller.selectManualLocation,
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: state.isSaving || state.isLoadingSavedLocation
                  ? null
                  : controller.confirmLocation,
              child: Text(
                state.isSaving ? l10n.locationSavingButton : l10n.locationConfirmButton,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationTrail extends StatelessWidget {
  const _LocationTrail();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          color: context.colors.primaryPale,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.location_on, color: context.colors.primary, size: 38),
      ),
    );
  }
}

class _DetectedLocationCard extends StatelessWidget {
  final EthiopianLocation location;

  const _DetectedLocationCard({required this.location});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.l),
        border: Border.all(color: context.colors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.locationDetectedLabel,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.colors.inkFaint,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
          ),
          const SizedBox(height: 12),
          _LocationRow(label: l10n.locationCountryLabel, value: location.country),
          _LocationRow(label: l10n.locationRegionLabel, value: location.region),
          _LocationRow(label: l10n.locationCityLabel, value: location.city),
          _LocationRow(label: l10n.locationSubcityLabel, value: location.subcity),
          _LocationRow(label: l10n.locationWoredaLabel, value: location.woreda),
        ],
      ),
    );
  }
}

class _LocationRow extends StatelessWidget {
  final String label;
  final String value;

  const _LocationRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          SizedBox(
            width: 86,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.labelLarge,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _ManualLocationPicker extends StatelessWidget {
  final EthiopianLocation selected;
  final List<EthiopiaRegionOption> regionOptions;
  final ValueChanged<EthiopianLocation> onChanged;

  const _ManualLocationPicker({
    required this.selected,
    required this.regionOptions,
    required this.onChanged,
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
        Text(
          l10n.locationManualTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<EthiopiaRegionOption>(
          initialValue: selectedRegion,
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
          decoration: InputDecoration(labelText: l10n.locationCityLabel),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: selectedWoreda,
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
      (city) => city.name == location.city,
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
      city: city.name,
      subcity: city.name,
      woreda: woreda,
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.colors.dangerPale,
        borderRadius: BorderRadius.circular(AppRadius.s),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: context.colors.danger, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.colors.danger,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
