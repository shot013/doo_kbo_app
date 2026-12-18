import '../../../../core/utils/result.dart';
import '../entities/game.dart';
import '../entities/game_preview.dart';
import '../entities/game_result.dart';
import '../entities/game_stat.dart';

abstract interface class GameRepository {
  Future<Result<List<Game>>> getGames({int? seasonYear, String? gameDate});

  Future<Result<List<GameStat>>> getGameStats(String gameId);

  Future<Result<List<GameResult>>> getRecentGameResults({String? date});

  Future<Result<GamePreview>> getGamePreview(String gameId);

  Future<Result<List<Game>>> getSeasonOpeningGames(int seasonYear);

  Future<Result<List<Game>>> getScheduledTeamGames(String teamCode);

  Future<Result<List<Game>>> getTeamSeasonOpeningGames({
    required String teamCode,
    required int seasonYear,
    required int limit,
  });
}
