import 'package:equatable/equatable.dart';

import '../../../../core/utils/rate_label.dart';
import '../../../../core/utils/team_name.dart';

/// 상대 구단별 기록 한 줄 (타자는 상대 타율, 투수는 피안타율).
class PlayerVsTeamStat extends Equatable {
  const PlayerVsTeamStat({
    required this.teamCode,
    required this.teamName,
    required this.games,
    required this.avg,
  });

  final String teamCode;
  final String teamName;
  final int games;
  final String avg;

  /// 상대 기록 줄 제목. 예: `LG전`.
  String get title => '${shortTeamName(teamName)}전';

  /// 예: `16경기`.
  String get subtitle => '$games경기';

  /// 예: `.341`.
  String get valueText => trimLeadingZero(avg);

  @override
  List<Object?> get props => [teamCode, teamName, games, avg];
}
