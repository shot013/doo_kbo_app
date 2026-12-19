import 'package:equatable/equatable.dart';

import '../../../../core/utils/team_name.dart';

class PitcherRecord extends Equatable {
  const PitcherRecord({
    required this.rank,
    required this.playerId,
    required this.playerName,
    required this.teamCode,
    required this.teamName,
    required this.era,
    required this.games,
    required this.wins,
    required this.losses,
    required this.saves,
  });

  final int rank;
  final int? playerId;
  final String playerName;
  final String teamCode;
  final String teamName;
  final String era;
  final int games;
  final int wins;
  final int losses;
  final int saves;

  /// 기록 표의 승패 칸. 예: `13승 10패`
  String get winLossText => '$wins승 $losses패';

  /// 기록 표 이름 아래 짧은 팀명. 예: `LG 트윈스` → `LG`.
  String get teamVisibleName => shortTeamName(teamName);

  @override
  List<Object?> get props => [
    rank,
    playerId,
    playerName,
    teamCode,
    teamName,
    era,
    games,
    wins,
    losses,
    saves,
  ];
}
