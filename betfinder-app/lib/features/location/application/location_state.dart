import '../domain/entities/ethiopian_location.dart';

enum LocationFailureReason {
  permissionDenied,
  permissionPermanentlyDenied,
  serviceDisabled,
  outsideEthiopia,
  saveFailed,
  loadFailed,
  unknown,
}

class LocationState {
  final EthiopianLocation? selectedLocation;
  final bool isConfirmed;
  final bool isLoadingSavedLocation;
  final bool isDetecting;
  final bool isSaving;
  final bool isManualEntry;
  final LocationFailureReason? failureReason;

  const LocationState({
    this.selectedLocation,
    this.isConfirmed = false,
    this.isLoadingSavedLocation = false,
    this.isDetecting = false,
    this.isSaving = false,
    this.isManualEntry = false,
    this.failureReason,
  });

  LocationState copyWith({
    EthiopianLocation? selectedLocation,
    bool? isConfirmed,
    bool? isLoadingSavedLocation,
    bool? isDetecting,
    bool? isSaving,
    bool? isManualEntry,
    LocationFailureReason? failureReason,
    bool clearFailure = false,
  }) {
    return LocationState(
      selectedLocation: selectedLocation ?? this.selectedLocation,
      isConfirmed: isConfirmed ?? this.isConfirmed,
      isLoadingSavedLocation: isLoadingSavedLocation ?? this.isLoadingSavedLocation,
      isDetecting: isDetecting ?? this.isDetecting,
      isSaving: isSaving ?? this.isSaving,
      isManualEntry: isManualEntry ?? this.isManualEntry,
      failureReason: clearFailure ? null : failureReason ?? this.failureReason,
    );
  }
}
