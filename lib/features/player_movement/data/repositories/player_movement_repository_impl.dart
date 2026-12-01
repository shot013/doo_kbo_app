import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/player_movements.dart';
import '../../domain/repositories/player_movement_repository.dart';
import '../datasources/player_movement_remote_data_source.dart';

class PlayerMovementRepositoryImpl implements PlayerMovementRepository {
  const PlayerMovementRepositoryImpl(this._remoteDataSource, this._networkInfo);

  final PlayerMovementRemoteDataSource _remoteDataSource;
  final NetworkInfo _networkInfo;

  @override
  Future<Result<PlayerMovements>> getPlayerMovements({int? seasonYear}) async {
    if (!await _networkInfo.isConnected) {
      return const Err(NetworkFailure());
    }

    try {
      return Ok(
        await _remoteDataSource.getPlayerMovements(seasonYear: seasonYear),
      );
    } on NotFoundException catch (e) {
      return Err(NotFoundFailure(e.message));
    } on ServerException catch (e) {
      return Err(ServerFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }
}
