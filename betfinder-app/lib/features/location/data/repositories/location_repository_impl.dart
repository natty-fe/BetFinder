import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/ethiopian_location.dart';
import '../../domain/repositories/location_repository.dart';
import '../datasources/location_remote_datasource.dart';

class LocationRepositoryImpl implements LocationRepository {
  final LocationRemoteDataSource _remote;

  const LocationRepositoryImpl(this._remote);

  @override
  Future<Result<EthiopianLocation?>> currentProfileLocation() async {
    try {
      return Success(await _remote.currentProfileLocation());
    } on supabase.PostgrestException catch (e) {
      return Error(ServerFailure(e.message));
    } catch (_) {
      return const Error(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> saveProfileLocation(EthiopianLocation location) async {
    try {
      await _remote.saveProfileLocation(location);
      return const Success(null);
    } on supabase.PostgrestException catch (e) {
      return Error(ServerFailure(e.message));
    } on supabase.AuthException catch (e) {
      return Error(AuthFailure(AuthFailureReason.unknown, e.message));
    } catch (_) {
      return const Error(UnknownFailure());
    }
  }
}
