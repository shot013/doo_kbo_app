import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/game.dart';
import '../repositories/game_repository.dart';

class GetNextGameParams {
  const GetNextGameParams({required this.teamCode, required this.today});

  final String teamCode;

  /// `YYYY-MM-DD`. 이 날짜 뒤의 경기만 다음 경기로 본다.
  final String today;
}

/// [GetNextGameParams.teamCode]의 오늘 뒤 첫 경기 (KAN-153 B3). 일정이 없으면
/// `Ok(null)`.
final class GetNextGame extends UseCase<Game?, GetNextGameParams> {
  const GetNextGame(this._repository);

  final GameRepository _repository;

  @override
  Future<Result<Game?>> call(GetNextGameParams params) async {
    final result = await _repository.getScheduledTeamGames(params.teamCode);
    return switch (result) {
      Ok(:final value) => Ok(nextGameAfter(value, params.today)),
      Err(:final failure) => Err(failure),
    };
  }
}

/// [games] 중 [today]보다 뒤 날짜의 가장 이른 경기. 오늘 경기와 시작 시각이
/// 지났는데 예정으로 남은 경기는 뺀다.
Game? nextGameAfter(List<Game> games, String today) {
  Game? next;
  for (final game in games) {
    if (game.gameDate.compareTo(today) <= 0) continue;
    if (next == null || game.scheduledAt.isBefore(next.scheduledAt)) {
      next = game;
    }
  }
  return next;
}
