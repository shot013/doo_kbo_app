import '../../../game/domain/entities/game.dart';

/// 시즌 홈 오늘의 경기를 MY팀 경기와 나머지로 나눈 것 (KAN-153 B3, B4).
class TodayGames {
  const TodayGames._({
    required this.myTeamCode,
    required this.myGames,
    required this.otherGames,
  });

  /// MY팀이 없으면 펼치기 없이 전부 보이도록 모든 경기를 [myGames]에 둔다.
  factory TodayGames.split(List<Game> games, String? myTeamCode) {
    if (myTeamCode == null) {
      return TodayGames._(myTeamCode: null, myGames: games, otherGames: []);
    }
    return TodayGames._(
      myTeamCode: myTeamCode,
      myGames: [
        for (final game in games)
          if (game.involves(myTeamCode)) game,
      ],
      otherGames: [
        for (final game in games)
          if (!game.involves(myTeamCode)) game,
      ],
    );
  }

  final String? myTeamCode;

  /// MY팀이 있으면 MY팀 경기(더블헤더면 두 장), 없으면 오늘 모든 경기.
  final List<Game> myGames;

  /// MY팀이 있을 때 펼치기 줄 아래의 다른 경기. MY팀이 없으면 비어 있다.
  final List<Game> otherGames;

  bool get hasMyTeam => myTeamCode != null;

  /// 다음 경기를 보일지: MY팀이 있고 오늘 볼 MY팀 경기가 없다(경기 없음,
  /// 또는 모두 취소·연기).
  bool get needsNextGame =>
      hasMyTeam && myGames.every((game) => game.isCancelledOrPostponed);
}

/// MY팀 경기 카드의 큰 직관 버튼 글자 (KAN-153 B5, 디자인 05 ③). 끝나기 전에는
/// 체크 전후 모두 `오늘 직관해요`, 끝난 뒤에는 경기 요약 화면과 같은 글자.
String attendButtonLabel(Game game, {required bool attended}) {
  if (!game.isFinished) return '오늘 직관해요';
  return attended ? '직관한 경기예요' : '이 경기 직관했어요';
}
