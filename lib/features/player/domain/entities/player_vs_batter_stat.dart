import 'package:equatable/equatable.dart';

import '../../../../core/constants/kbo_teams.dart';

/// 상대 타자별 기록 한 줄 (투수 전용).
class PlayerVsBatterStat extends Equatable {
  const PlayerVsBatterStat({
    required this.batterId,
    required this.batterName,
    required this.batterTeamCode,
    required this.atBats,
    required this.strikeouts,
    required this.strikeoutRate,
  });

  final int batterId;
  final String batterName;
  final String batterTeamCode;
  final int atBats;
  final int strikeouts;
  final String strikeoutRate;

  /// 상대 기록 줄 제목. 예: `KIA전`.
  String get title => '${kboTeamVisibleName(batterTeamCode)}전';

  /// 예: `김도영 · 10타수 3삼진`.
  String get subtitle => '$batterName · $atBats타수 $strikeouts삼진';

  /// 삼진율을 백분율로. 서버 `0.300` → `30.0%` (예상도 playerScrolled-pit).
  /// 숫자가 아니면 받은 글자 그대로.
  String get valueText {
    final rate = double.tryParse(strikeoutRate);
    return rate == null ? strikeoutRate : '${(rate * 100).toStringAsFixed(1)}%';
  }

  @override
  List<Object?> get props => [
    batterId,
    batterName,
    batterTeamCode,
    atBats,
    strikeouts,
    strikeoutRate,
  ];
}
