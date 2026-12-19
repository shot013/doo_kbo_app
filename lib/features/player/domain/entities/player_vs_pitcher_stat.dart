import 'package:equatable/equatable.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/utils/rate_label.dart';

/// 상대 투수별 기록 한 줄 (타자 전용).
class PlayerVsPitcherStat extends Equatable {
  const PlayerVsPitcherStat({
    required this.pitcherId,
    required this.pitcherName,
    required this.pitcherTeamCode,
    required this.atBats,
    required this.hits,
    required this.avg,
  });

  final int pitcherId;
  final String pitcherName;
  final String pitcherTeamCode;
  final int atBats;
  final int hits;
  final String avg;

  /// 상대 기록 줄 제목. 예: `LG전`.
  String get title => '${kboTeamVisibleName(pitcherTeamCode)}전';

  /// 예: `임찬규 · 10타수 4안타`.
  String get subtitle => '$pitcherName · $atBats타수 $hits안타';

  /// 예: `.400`.
  String get valueText => trimLeadingZero(avg);

  @override
  List<Object?> get props => [
    pitcherId,
    pitcherName,
    pitcherTeamCode,
    atBats,
    hits,
    avg,
  ];
}
