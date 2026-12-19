import '../../../../core/constants/player_position.dart';
import '../../domain/entities/player_detail.dart';
import '../../domain/entities/player_monthly_stat.dart';
import '../../domain/entities/player_stat_line.dart';
import '../../domain/entities/player_vs_batter_stat.dart';
import '../../domain/entities/player_vs_pitcher_stat.dart';
import '../../domain/entities/player_vs_team_stat.dart';

final class PlayerDetailModel extends PlayerDetail {
  const PlayerDetailModel({
    required super.id,
    required super.name,
    required super.teamCode,
    required super.teamName,
    required super.position,
    required super.backNumber,
    required super.statLines,
    required super.vsTeamStats,
    required super.vsPitcherStats,
    required super.vsBatterStats,
    super.seasonYear,
    super.monthlyBattingStats,
    super.monthlyPitchingStats,
  });

  factory PlayerDetailModel.fromJson(Map<String, dynamic> json) {
    final statLinesJson = json['statLines'] as List<dynamic>? ?? const [];
    final vsTeamStatsJson = json['vsTeamStats'] as List<dynamic>? ?? const [];
    final vsPitcherStatsJson =
        json['vsPitcherStats'] as List<dynamic>? ?? const [];
    final vsBatterStatsJson =
        json['vsBatterStats'] as List<dynamic>? ?? const [];
    final monthlyBattingJson =
        json['monthlyBattingStats'] as List<dynamic>? ?? const [];
    final monthlyPitchingJson =
        json['monthlyPitchingStats'] as List<dynamic>? ?? const [];
    return PlayerDetailModel(
      id: json['id'] as String,
      name: json['name'] as String,
      teamCode: json['teamCode'] as String,
      teamName: json['teamName'] as String,
      position: PlayerPosition.values.byName(json['position'] as String),
      backNumber: json['backNumber'] as int,
      statLines: statLinesJson
          .map(
            (entry) => PlayerStatLine(
              label: (entry as Map<String, dynamic>)['label'] as String,
              value: entry['value'] as String,
            ),
          )
          .toList(),
      vsTeamStats: vsTeamStatsJson
          .map(
            (entry) => PlayerVsTeamStat(
              teamCode: (entry as Map<String, dynamic>)['teamCode'] as String,
              teamName: entry['teamName'] as String,
              games: entry['games'] as int,
              avg: entry['avg'] as String,
            ),
          )
          .toList(),
      vsPitcherStats: vsPitcherStatsJson
          .map(
            (entry) => PlayerVsPitcherStat(
              pitcherId: (entry as Map<String, dynamic>)['pitcherId'] as int,
              pitcherName: entry['pitcherName'] as String,
              pitcherTeamCode: entry['pitcherTeamCode'] as String,
              atBats: entry['atBats'] as int,
              hits: entry['hits'] as int,
              avg: entry['avg'] as String,
            ),
          )
          .toList(),
      vsBatterStats: vsBatterStatsJson
          .map(
            (entry) => PlayerVsBatterStat(
              batterId: (entry as Map<String, dynamic>)['batterId'] as int,
              batterName: entry['batterName'] as String,
              batterTeamCode: entry['batterTeamCode'] as String,
              atBats: entry['atBats'] as int,
              strikeouts: entry['strikeouts'] as int,
              strikeoutRate: entry['strikeoutRate'] as String,
            ),
          )
          .toList(),
      seasonYear: json['seasonYear'] as int?,
      monthlyBattingStats: monthlyBattingJson
          .map((entry) => _monthlyBatting(entry as Map<String, dynamic>))
          .toList(),
      monthlyPitchingStats: monthlyPitchingJson
          .map((entry) => _monthlyPitching(entry as Map<String, dynamic>))
          .toList(),
    );
  }
}

List<int> _months(Map<String, dynamic> json) => [
  for (final month in json['months'] as List<dynamic>? ?? const [])
    month as int,
];

PlayerMonthlyBattingStat _monthlyBatting(Map<String, dynamic> json) =>
    PlayerMonthlyBattingStat(
      months: _months(json),
      label: json['label'] as String,
      games: json['games'] as int,
      atBats: json['atBats'] as int,
      hits: json['hits'] as int,
      avg: json['avg'] as String?,
      lowSample: json['lowSample'] as bool? ?? false,
    );

PlayerMonthlyPitchingStat _monthlyPitching(Map<String, dynamic> json) =>
    PlayerMonthlyPitchingStat(
      months: _months(json),
      label: json['label'] as String,
      games: json['games'] as int,
      inningsPitched: json['inningsPitched'] as String,
      earnedRuns: json['earnedRuns'] as int,
      era: json['era'] as String?,
      lowSample: json['lowSample'] as bool? ?? false,
    );
