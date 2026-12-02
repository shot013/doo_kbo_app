import 'package:equatable/equatable.dart';

import '../../../../core/utils/team_name.dart';
import 'game_status.dart';

class Game extends Equatable {
  const Game({
    required this.id,
    required this.seasonYear,
    required this.gameDate,
    required this.scheduledAt,
    required this.stadium,
    required this.homeTeamCode,
    required this.homeTeamName,
    required this.awayTeamCode,
    required this.awayTeamName,
    required this.homeScore,
    required this.awayScore,
    required this.homeStarterPitcher,
    required this.awayStarterPitcher,
    required this.currentInning,
    required this.status,
  });

  final String id;
  final int seasonYear;
  final String gameDate;
  final DateTime scheduledAt;
  final String? stadium;
  final String homeTeamCode;
  final String homeTeamName;
  final String awayTeamCode;
  final String awayTeamName;
  final int? homeScore;
  final int? awayScore;
  final String? homeStarterPitcher;
  final String? awayStarterPitcher;
  final String? currentInning;
  final GameStatus status;

  String get homeTeamVisibleName => shortTeamName(homeTeamName);
  String get awayTeamVisibleName => shortTeamName(awayTeamName);

  /// 경기 중인지.
  bool get isLive => status == GameStatus.inProgress;

  /// 점수를 보일 수 있는지: 경기 중이거나 끝났고 두 팀 점수가 모두 있다.
  bool get hasScore =>
      (isLive || status == GameStatus.finished) &&
      homeScore != null &&
      awayScore != null;

  @override
  List<Object?> get props => [
    id,
    seasonYear,
    gameDate,
    scheduledAt,
    stadium,
    homeTeamCode,
    homeTeamName,
    awayTeamCode,
    awayTeamName,
    homeScore,
    awayScore,
    homeStarterPitcher,
    awayStarterPitcher,
    currentInning,
    status,
  ];
}
