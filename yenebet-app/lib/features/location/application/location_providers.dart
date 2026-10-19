import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failure.dart';
import '../../auth/application/auth_providers.dart';
import '../data/ethiopia_location_options.dart';
import '../data/datasources/location_remote_datasource.dart';
import '../data/repositories/location_repository_impl.dart';
import '../data/services/device_location_service.dart';
import '../domain/entities/ethiopian_location.dart';
import '../domain/repositories/location_repository.dart';
import 'location_state.dart';

final deviceLocationServiceProvider = Provider<DeviceLocationService>((ref) {
  return DeviceLocationService();
});

final ethiopiaRegionOptionsProvider = FutureProvider<List<EthiopiaRegionOption>>((ref) {
  return loadEthiopiaRegionsFromAsset();
});

final locationRemoteDataSourceProvider = Provider<LocationRemoteDataSource>((ref) {
  return LocationRemoteDataSource(ref.watch(supabaseClientProvider));
});

final locationRepositoryProvider = Provider<LocationRepository>((ref) {
  return LocationRepositoryImpl(ref.watch(locationRemoteDataSourceProvider));
});

final locationControllerProvider = NotifierProvider<LocationController, LocationState>(
  LocationController.new,
);

class LocationController extends Notifier<LocationState> {
  @override
  LocationState build() {
    ref.listen(authControllerProvider, (previous, next) {
      final previousUserId = previous?.valueOrNull?.id;
      final nextUserId = next.valueOrNull?.id;
      if (previousUserId != null && previousUserId != nextUserId) {
        state = _initialState();
      }
    });

    return _initialState();
  }

  LocationState _initialState() {
    return const LocationState();
  }

  Future<void> loadSavedLocation() async {
    if (state.isConfirmed || state.isLoadingSavedLocation) return;

    state = state.copyWith(isLoadingSavedLocation: true, clearFailure: true);
    final result = await ref.read(locationRepositoryProvider).currentProfileLocation();

    result.when(
      success: (location) {
        state = state.copyWith(
          selectedLocation: location ?? state.selectedLocation,
          isConfirmed: location != null,
          isLoadingSavedLocation: false,
          clearFailure: true,
        );
      },
      failure: (_) {
        state = state.copyWith(
          isLoadingSavedLocation: false,
          failureReason: LocationFailureReason.loadFailed,
        );
      },
    );
  }

  Future<void> detectLocation() async {
    state = state.copyWith(isDetecting: true, isManualEntry: false, clearFailure: true);
    final result = await ref.read(deviceLocationServiceProvider).detectCurrentLocation();

    if (result.location == null) {
      state = state.copyWith(
        isDetecting: false,
        isManualEntry: true,
        failureReason: result.failureReason ?? LocationFailureReason.unknown,
      );
      return;
    }

    state = LocationState(selectedLocation: result.location);
  }

  void chooseManualEntry() {
    state = state.copyWith(
      selectedLocation: state.selectedLocation ?? ethiopiaLocationOptions.first,
      isManualEntry: true,
      clearFailure: true,
    );
  }

  void selectManualLocation(EthiopianLocation location) {
    state = state.copyWith(
      selectedLocation: location,
      isConfirmed: false,
      isManualEntry: true,
      clearFailure: true,
    );
  }

  void selectMapCoordinates({
    required double latitude,
    required double longitude,
  }) {
    final baseLocation = state.selectedLocation ?? ethiopiaLocationOptions.first;
    state = state.copyWith(
      selectedLocation: baseLocation.copyWith(
        latitude: latitude,
        longitude: longitude,
      ),
      isConfirmed: false,
      isManualEntry: true,
      clearFailure: true,
    );
  }

  Future<void> confirmLocation() async {
    final selected = state.selectedLocation;
    if (selected == null) return;

    state = state.copyWith(isSaving: true, clearFailure: true);
    final result = await ref.read(locationRepositoryProvider).saveProfileLocation(selected);
    result.when(
      success: (_) {
        state = state.copyWith(
          selectedLocation: selected,
          isConfirmed: true,
          isSaving: false,
          clearFailure: true,
        );
      },
      failure: (failure) {
        state = state.copyWith(
          isSaving: false,
          failureReason: _reasonOf(failure),
        );
      },
    );
  }

  LocationFailureReason _reasonOf(Failure failure) {
    if (failure is ServerFailure || failure is AuthFailure) {
      return LocationFailureReason.saveFailed;
    }
    return LocationFailureReason.unknown;
  }
}
