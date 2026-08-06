import '../../../../core/error/result.dart';
import '../entities/ethiopian_location.dart';

abstract interface class LocationRepository {
  Future<Result<EthiopianLocation?>> currentProfileLocation();

  Future<Result<void>> saveProfileLocation(EthiopianLocation location);
}
