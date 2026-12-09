import '../../../../core/utils/result.dart';

abstract interface class FavoriteTeamRepository {
  Future<Result<String?>> getFavoriteTeamCode();

  Future<Result<void>> setFavoriteTeamCode(String? teamCode);

  /// 시즌 홈 MY팀 권유 카드를 닫았는지 (KAN-153 B8).
  Future<Result<bool>> isPromptDismissed();

  Future<Result<void>> dismissPrompt();
}
