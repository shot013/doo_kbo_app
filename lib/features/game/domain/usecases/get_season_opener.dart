import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../entities/season_opener.dart';
import '../repositories/game_repository.dart';

/// [seasonYear] 정규시즌 개막일과 그날 경기. 일정이 없으면 `Ok(null)`.
final class GetSeasonOpener extends UseCase<SeasonOpener?, int> {
  const GetSeasonOpener(this._repository);

  final GameRepository _repository;

  @override
  Future<Result<SeasonOpener?>> call(int seasonYear) async {
    final result = await _repository.getSeasonOpeningGames(seasonYear);
    return switch (result) {
      Ok(:final value) => Ok(SeasonOpener.fromGames(seasonYear, value)),
      Err(:final failure) => Err(failure),
    };
  }
}
