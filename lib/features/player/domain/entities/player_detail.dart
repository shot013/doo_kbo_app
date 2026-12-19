import 'package:equatable/equatable.dart';

import '../../../../core/constants/player_position.dart';
import 'player_monthly_chart.dart';
import 'player_monthly_stat.dart';
import 'player_stat_line.dart';
import 'player_vs_batter_stat.dart';
import 'player_vs_pitcher_stat.dart';
import 'player_vs_team_stat.dart';

class PlayerDetail extends Equatable {
  const PlayerDetail({
    required this.id,
    required this.name,
    required this.teamCode,
    required this.teamName,
    required this.position,
    required this.backNumber,
    required this.statLines,
    required this.vsTeamStats,
    required this.vsPitcherStats,
    required this.vsBatterStats,
    this.seasonYear,
    this.monthlyBattingStats = const [],
    this.monthlyPitchingStats = const [],
  });

  final String id;
  final String name;
  final String teamCode;
  final String teamName;
  final PlayerPosition position;
  final int backNumber;
  final List<PlayerStatLine> statLines;
  final List<PlayerVsTeamStat> vsTeamStats;

  /// 상대 투수별 기록. 타자일 때만 값이 채워진다.
  final List<PlayerVsPitcherStat> vsPitcherStats;

  /// 상대 타자별 기록. 투수일 때만 값이 채워진다.
  final List<PlayerVsBatterStat> vsBatterStats;

  /// 응답이 담은 시즌(서버 SeasonService가 정한 값). 예전 서버는 주지 않는다.
  final int? seasonYear;

  /// 월별 타율 여섯 칸. 타자일 때만 채워지고, 그 시즌 출전이 없으면 빈 배열.
  final List<PlayerMonthlyBattingStat> monthlyBattingStats;

  /// 월별 평균자책 여섯 칸. 투수일 때만 채워지고, 그 시즌 출전이 없으면 빈 배열.
  final List<PlayerMonthlyPitchingStat> monthlyPitchingStats;

  bool get isPitcher => position == PlayerPosition.pitcher;

  /// 월별 그래프. 월별 기록이 없으면 null(카드를 숨긴다).
  /// 점선은 시즌 기록 카드의 값을 그대로 쓴다(월별 합산으로 다시 계산하지 않음).
  PlayerMonthlyChart? monthlyChart(DateTime now) {
    final seasonLabel = isPitcher ? '평균자책' : '타율';
    String? seasonValue;
    for (final line in statLines) {
      if (line.label == seasonLabel) seasonValue = line.value;
    }
    return PlayerMonthlyChart.build(
      stats: isPitcher ? monthlyPitchingStats : monthlyBattingStats,
      isPitching: isPitcher,
      seasonYear: seasonYear ?? fallbackSeasonYear(now),
      seasonValueText: seasonValue,
      now: now,
    );
  }

  /// 서버가 시즌을 주지 않을 때의 대신 값. 한국 시간 3월 전이면 지난 시즌.
  static int fallbackSeasonYear(DateTime now) {
    final today = now.toUtc().add(const Duration(hours: 9));
    return today.month < 3 ? today.year - 1 : today.year;
  }

  @override
  List<Object?> get props => [
    id,
    name,
    teamCode,
    teamName,
    position,
    backNumber,
    statLines,
    vsTeamStats,
    vsPitcherStats,
    vsBatterStats,
    seasonYear,
    monthlyBattingStats,
    monthlyPitchingStats,
  ];
}
