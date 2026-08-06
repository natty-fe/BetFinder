import '../../../l10n/app_localizations.dart';
import '../application/location_state.dart';

String? locationFailureText(AppLocalizations l10n, LocationFailureReason? reason) {
  return switch (reason) {
    LocationFailureReason.permissionDenied => l10n.locationErrorPermissionDenied,
    LocationFailureReason.permissionPermanentlyDenied =>
      l10n.locationErrorPermissionPermanentlyDenied,
    LocationFailureReason.serviceDisabled => l10n.locationErrorServiceDisabled,
    LocationFailureReason.outsideEthiopia => l10n.locationErrorOutsideEthiopia,
    LocationFailureReason.saveFailed => l10n.locationErrorSaveFailed,
    LocationFailureReason.loadFailed => l10n.locationErrorLoadFailed,
    LocationFailureReason.unknown => l10n.locationErrorUnknown,
    null => null,
  };
}
