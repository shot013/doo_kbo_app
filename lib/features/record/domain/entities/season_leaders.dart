import 'package:equatable/equatable.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/utils/rate_label.dart';

import 'batter_record.dart';
import 'pitcher_record.dart';

/// 한 부문 1위 선수.
class SeasonLeader extends Equatable {
  const SeasonLeader({
    required this.title,
    required this.value,
    required this.playerName,
    required this.teamCode,
  });

  /// 예: `타율 1위`
  final String title;

  /// 예: `.342`
  final String value;
  final String playerName;
  final String teamCode;

  /// 시즌 1위 목록의 부문 이름 (KAN-179 예상도 offDec). 예: `타율`
  String get category => title.replaceFirst(RegExp(r'\s*1위$'), '');

  /// 예: `김직관 · 삼성`
  String get playerLabel => '$playerName · ${kboTeamVisibleName(teamCode)}';

  @override
  List<Object?> get props => [title, value, playerName, teamCode];
}

/// 비시즌 홈 "시즌 1위" 카드의 네 부문: 타율, 홈런, 평균자책, 승
/// (킥오프 1605672 3장).
///
/// 기록 API는 규정 타석·이닝을 채운 선수만 타율·평균자책 순으로 주므로, 홈런과
/// 승은 받은 목록 안에서 가장 많은 선수다. 동률이면 목록에서 앞선 선수.
class SeasonLeaders extends Equatable {
  const SeasonLeaders(this.leaders);

  factory SeasonLeaders.of({
    required List<BatterRecord> batters,
    required List<PitcherRecord> pitchers,
  }) {
    final leaders = <SeasonLeader>[];
    if (batters.isNotEmpty) {
      final avg = batters.first;
      leaders.add(
        SeasonLeader(
          title: '타율 1위',
          value: trimLeadingZero(avg.avg),
          playerName: avg.playerName,
          teamCode: avg.teamCode,
        ),
      );
      final hr = _most(batters, (b) => b.homeRuns);
      leaders.add(
        SeasonLeader(
          title: '홈런 1위',
          value: '${hr.homeRuns}',
          playerName: hr.playerName,
          teamCode: hr.teamCode,
        ),
      );
    }
    if (pitchers.isNotEmpty) {
      final era = pitchers.first;
      leaders.add(
        SeasonLeader(
          title: '평균자책 1위',
          value: era.era,
          playerName: era.playerName,
          teamCode: era.teamCode,
        ),
      );
      final wins = _most(pitchers, (p) => p.wins);
      leaders.add(
        SeasonLeader(
          title: '승 1위',
          value: '${wins.wins}',
          playerName: wins.playerName,
          teamCode: wins.teamCode,
        ),
      );
    }
    return SeasonLeaders(List.unmodifiable(leaders));
  }

  /// [value]가 가장 큰 첫 항목. 목록이 서버 모델의 하위 타입 리스트여도 되게
  /// `reduce` 대신 직접 돈다.
  static T _most<T>(List<T> items, int Function(T) value) {
    var best = items.first;
    for (final item in items.skip(1)) {
      if (value(item) > value(best)) best = item;
    }
    return best;
  }

  final List<SeasonLeader> leaders;

  bool get isEmpty => leaders.isEmpty;

  @override
  List<Object?> get props => [leaders];
}
