import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/player_movements.dart';
import '../repositories/player_movement_repository.dart';

final class GetPlayerMovements extends UseCase<PlayerMovements, NoParams> {
  const GetPlayerMovements(this._repository);

  final PlayerMovementRepository _repository;

  @override
  Future<Result<PlayerMovements>> call(NoParams params) {
    return _repository.getPlayerMovements();
  }
}
