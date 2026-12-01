import '../../../../core/utils/result.dart';
import '../entities/player_movements.dart';

abstract interface class PlayerMovementRepository {
  Future<Result<PlayerMovements>> getPlayerMovements({int? seasonYear});
}
