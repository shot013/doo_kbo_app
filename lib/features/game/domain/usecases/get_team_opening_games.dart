import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/game.dart';
import '../repositories/game_repository.dart';

class GetTeamOpeningGamesParams {
  const GetTeamOpeningGamesParams({
    required this.teamCode,
    required this.seasonYear,
  });

  final String teamCode;
  final int seasonYear;
}

/// MY팀 개막 일정 카드에 보일 경기 수 (킥오프 6651931 3장 "첫 5경기").
const teamOpeningGameCount = 5;

/// [GetTeamOpeningGamesParams.teamCode]의 다음 시즌 정규시즌 첫 5경기 (KAN-174).
/// 수집된 만큼만 돌려준다.
final class GetTeamOpeningGames
    extends UseCase<List<Game>, GetTeamOpeningGamesParams> {
  const GetTeamOpeningGames(this._repository);

  final GameRepository _repository;

  @override
  Future<Result<List<Game>>> call(GetTeamOpeningGamesParams params) {
    return _repository.getTeamSeasonOpeningGames(
      teamCode: params.teamCode,
      seasonYear: params.seasonYear,
      limit: teamOpeningGameCount,
    );
  }
}
