import 'package:equatable/equatable.dart';

import '../../../../core/utils/team_name.dart';

class BatterRecord extends Equatable {
  const BatterRecord({
    required this.rank,
    required this.playerId,
    required this.playerName,
    required this.teamCode,
    required this.teamName,
    required this.avg,
    required this.games,
    required this.homeRuns,
    required this.rbi,
  });

  final int rank;
  final int? playerId;
  final String playerName;
  final String teamCode;
  final String teamName;
  final String avg;
  final int games;
  final int homeRuns;
  final int rbi;

  /// 기록 표 이름 아래 짧은 팀명. 예: `LG 트윈스` → `LG`.
  String get teamVisibleName => shortTeamName(teamName);

  @override
  List<Object?> get props => [
    rank,
    playerId,
    playerName,
    teamCode,
    teamName,
    avg,
    games,
    homeRuns,
    rbi,
  ];
}
