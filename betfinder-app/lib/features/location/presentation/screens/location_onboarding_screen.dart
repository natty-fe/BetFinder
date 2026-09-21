import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_panel.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/location_providers.dart';
import '../../data/ethiopia_location_options.dart';
import '../../domain/entities/ethiopian_location.dart';
import '../location_failure_text.dart';
import '../widgets/location_picker.dart';

class LocationOnboardingScreen extends ConsumerStatefulWidget {
  const LocationOnboardingScreen({super.key});

  @override
  ConsumerState<LocationOnboardingScreen> createState() => _LocationOnboardingScreenState();
}

class _LocationOnboardingScreenState extends ConsumerState<LocationOnboardingScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_loadLocation);
  }

  Future<void> _loadLocation() async {
    final controller = ref.read(locationControllerProvider.notifier);
    await controller.loadSavedLocation();
    final state = ref.read(locationControllerProvider);
    if (!state.isConfirmed && !state.isManualEntry) {
      await controller.detectLocation();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(locationControllerProvider);
    final regionOptions = ref.watch(ethiopiaRegionOptionsProvider).valueOrNull ?? ethiopiaRegions;
    final controller = ref.read(locationControllerProvider.notifier);
    final selected = state.selectedLocation;
    final manualSelected = selected ?? ethiopiaLocationOptions.first;
    final errorText = locationFailureText(l10n, state.failureReason);

    ref.listen(locationControllerProvider, (previous, next) {
      if (next.isConfirmed) {
        context.go(AppRoutePaths.home);
      }
    });

    return Scaffold(
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(22, 8, 22, 16),
        child: Align(
          heightFactor: 1,
          child: _LocationFooterStatus(
            isDetecting: state.isDetecting,
            isLoadingSavedLocation: state.isLoadingSavedLocation,
            hasLocation: selected != null,
            isManualEntry: state.isManualEntry,
          ),
        ),
      ),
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
            if (selected != null || state.isManualEntry)
              _DetectedLocationCard(
                location: manualSelected,
                isDetecting: state.isDetecting,
                isManual: state.isManualEntry,
              ),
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
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: state.isSaving || state.isLoadingSavedLocation
                  ? null
                  : () {
                      controller.chooseManualEntry();
                      context.push(AppRoutePaths.locationMap);
                    },
              icon: const Icon(Icons.map_outlined),
              label: const Text('Pick on map'),
            ),
            if (state.isManualEntry) ...[
              const SizedBox(height: 22),
              ManualLocationPicker(
                selected: manualSelected,
                regionOptions: regionOptions,
                onChanged: controller.selectManualLocation,
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: selected == null || state.isSaving || state.isLoadingSavedLocation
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
  final bool isDetecting;
  final bool isManual;

  const _DetectedLocationCard({
    required this.location,
    required this.isDetecting,
    required this.isManual,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return GlassPanel(
      padding: const EdgeInsets.all(16),
      radius: AppRadius.l,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isManual ? l10n.locationManualTitle : l10n.locationDetectedLabel,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.colors.inkFaint,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
          ),
          if (isDetecting) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(color: context.colors.accent),
          ],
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

class _LocationFooterStatus extends StatelessWidget {
  final bool isDetecting;
  final bool isLoadingSavedLocation;
  final bool hasLocation;
  final bool isManualEntry;

  const _LocationFooterStatus({
    required this.isDetecting,
    required this.isLoadingSavedLocation,
    required this.hasLocation,
    required this.isManualEntry,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isBusy = isDetecting || isLoadingSavedLocation;
    final message = isBusy
        ? l10n.locationDetectingButton
        : hasLocation
            ? (isManualEntry ? 'Manual location selected' : 'Location detected')
            : l10n.locationPendingText;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: Container(
        key: ValueKey(message),
        constraints: const BoxConstraints(maxWidth: 520),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: context.colors.surface.withValues(alpha: 0.58),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: context.colors.line.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isBusy) ...[
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: context.colors.accent,
                ),
              ),
            ] else ...[
              Icon(
                hasLocation ? Icons.check_circle_outline : Icons.info_outline,
                size: 15,
                color: hasLocation ? context.colors.accent : context.colors.inkFaint,
              ),
            ],
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.colors.inkSoft,
                      fontWeight: FontWeight.w700,
                    ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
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

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.all(12),
      radius: AppRadius.s,
      color: context.colors.dangerPale.withValues(alpha: 0.78),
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
