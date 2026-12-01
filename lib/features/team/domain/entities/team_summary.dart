import 'package:equatable/equatable.dart';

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
  String get winRateText => _trimLeadingZero(winRate);

  /// 예: `.262`
  String get battingAverageText => _trimLeadingZero(battingAverage);

  /// 예: `4위 · 게임차 11.0`. 게임차가 없거나 0이면 순위만.
  String get rankText {
    final gb = gamesBehind.trim();
    if (gb.isEmpty || gb == '-' || gb == '0' || gb == '0.0') return '$rank위';
    return '$rank위 · 게임차 $gb';
  }

  static String _trimLeadingZero(String value) =>
      value.startsWith('0.') ? value.substring(1) : value;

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
