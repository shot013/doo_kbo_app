import 'package:equatable/equatable.dart';

import '../../../../core/constants/player_position.dart';
import '../../../../core/utils/team_name.dart';

class PlayerSummary extends Equatable {
  const PlayerSummary({
    required this.id,
    required this.name,
    required this.teamCode,
    required this.teamName,
    required this.position,
    required this.backNumber,
    required this.primaryStat,
  });

  final String id;
  final String name;
  final String teamCode;
  final String teamName;
  final PlayerPosition position;
  final int backNumber;

  /// 목록에 노출할 대표 스탯 한 줄. 예: "타율 .320", "평균자책 3.21"
  final String primaryStat;

  /// 선수 탭 목록 둘째 줄. 예: `LG · 외야수 · No.51` (KAN-179 예상도 players).
  String get listSubtitle =>
      '${shortTeamName(teamName)} · ${position.displayName} · No.$backNumber';

  /// 검색어가 이름에서 처음 나오는 자리(대소문자 무시, 앞뒤 공백 무시).
  /// 목록에서 그 글자를 강조한다. 없거나 검색어가 비면 null.
  ({int start, int end})? nameMatch(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return null;
    final start = name.toLowerCase().indexOf(q);
    if (start < 0) return null;
    return (start: start, end: start + q.length);
  }

  @override
  List<Object?> get props => [
    id,
    name,
    teamCode,
    teamName,
    position,
    backNumber,
    primaryStat,
  ];
}
