import '../../../game/domain/entities/game_result.dart';

/// 최근 경기 결과를 MY팀 경기부터 (KAN-153 B7). 나머지 순서는 서버 순서
/// 그대로다. MY팀이 없으면 바꾸지 않는다.
List<GameResult> myTeamResultsFirst(
  List<GameResult> results,
  String? myTeamCode,
) {
  if (myTeamCode == null) return results;
  bool involves(GameResult game) =>
      game.homeTeamCode == myTeamCode || game.awayTeamCode == myTeamCode;
  return [...results.where(involves), ...results.where((g) => !involves(g))];
}
