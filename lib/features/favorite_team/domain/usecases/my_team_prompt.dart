import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/favorite_team_repository.dart';

/// 시즌 홈 MY팀 권유 카드를 닫았는지 (KAN-153 B8).
final class GetMyTeamPromptDismissed extends UseCase<bool, NoParams> {
  const GetMyTeamPromptDismissed(this._repository);

  final FavoriteTeamRepository _repository;

  @override
  Future<Result<bool>> call(NoParams params) => _repository.isPromptDismissed();
}

/// 권유 카드를 닫는다. 닫으면 다시 보이지 않는다.
final class DismissMyTeamPrompt extends UseCase<void, NoParams> {
  const DismissMyTeamPrompt(this._repository);

  final FavoriteTeamRepository _repository;

  @override
  Future<Result<void>> call(NoParams params) => _repository.dismissPrompt();
}
