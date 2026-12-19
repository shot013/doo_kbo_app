import 'package:equatable/equatable.dart';

import '../../../../core/utils/rate_label.dart';
import '../../../../core/utils/team_name.dart';

class TeamSummary extends Equatable {
  const TeamSummary({
    required this.teamCode,
    required this.teamName,
    required this.rank,
    required this.wins,
    required this.losses,
    required this.draws,
    required this.winRate,
    required this.gamesBehind,
    required this.battingAverage,
    required this.era,
    required this.runsScored,
    required this.runsAllowed,
    required this.recentForm,
  });

  final String teamCode;
  final String teamName;
  final int rank;
  final int wins;
  final int losses;
  final int draws;
  final String winRate;
  final String gamesBehind;
  final String battingAverage;
  final String era;
  final int runsScored;
  final int runsAllowed;

  /// 최근 5경기 결과. 오래된 경기부터 순서대로 'W'/'L'/'D'.
  final List<String> recentForm;

  String get teamVisibleName => shortTeamName(teamName);

  /// 예: `74승 67패 3무`
  String get recordText => '$wins승 $losses패 $draws무';

  /// 예: `.525`
  String get winRateText => trimLeadingZero(winRate);

  /// 예: `.262`
  String get battingAverageText => trimLeadingZero(battingAverage);

  /// 예: `1위`
  String get rankLabel => '$rank위';

  /// 팀 상세 위쪽 면의 승패. 예: `74승 68패` (지금 앱처럼 무승부는 적지 않는다).
  String get winLossText => '$wins승 $losses패';

  /// 비시즌 홈 위쪽 면의 결산 한 줄 (KAN-179 예상도 offDec). 예:
  /// `승률 .603 · 팀 타율 .278 · 평균자책 3.79 · 득점 788`
  String get reviewStatsLine => '$reviewShortStatsLine · 득점 $runsScored';

  /// 개막 준비 홈의 결산 줄 둘째 줄 (예상도 offJan). 예:
  /// `승률 .603 · 팀 타율 .278 · 평균자책 3.79`
  String get reviewShortStatsLine =>
      '승률 $winRateText · 팀 타율 $battingAverageText · 평균자책 $era';

  /// 개막 준비 홈의 결산 줄 첫 줄. 예: `1위 · 85승 56패 3무`
  String get reviewTitle => '$rankLabel · $recordText';

  /// 예: `4위 · 게임차 11.0`. 게임차가 없거나 0이면 순위만.
  String get rankText {
    final gb = gamesBehind.trim();
    if (gb.isEmpty || gb == '-' || gb == '0' || gb == '0.0') return '$rank위';
    return '$rank위 · 게임차 $gb';
  }

  @override
  List<Object?> get props => [
    teamCode,
    teamName,
    rank,
    wins,
    losses,
    draws,
    winRate,
    gamesBehind,
    battingAverage,
    era,
    runsScored,
    runsAllowed,
    recentForm,
  ];
}

/// 순위 순으로 앞의 [count]팀 (비시즌 홈 리그 결산).
List<TeamSummary> topTeamsByRank(List<TeamSummary> teams, {int count = 3}) =>
    ([...teams]..sort((a, b) => a.rank.compareTo(b.rank))).take(count).toList();

/// 시즌 마지막 경기 승자 [winnerTeamCode]가 순위 1위 팀과 같을 때만 우승팀으로
/// 본다. 지금 순위는 포스트시즌 뒤 최종 순위(우승팀 1위)라 마지막 경기가 한국시리즈
/// 끝 경기면 둘이 같다. 정규시즌 마지막 날의 아무 경기 승자를 우승팀으로 잘못
/// 보이지 않으려는 확인이다. 다르면 null.
TeamSummary? championOf(List<TeamSummary> teams, String? winnerTeamCode) {
  if (winnerTeamCode == null) return null;
  final first = topTeamsByRank(teams, count: 1).firstOrNull;
  return first?.teamCode == winnerTeamCode ? first : null;
}
