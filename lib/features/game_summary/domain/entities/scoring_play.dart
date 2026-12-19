import 'package:equatable/equatable.dart';

import 'inning_half.dart';

/// 득점 장면. 점수가 난 순서대로 온다.
class ScoringPlay extends Equatable {
  const ScoringPlay({
    required this.inning,
    required this.half,
    required this.teamCode,
    required this.description,
    required this.homeScore,
    required this.awayScore,
    required this.isReversal,
    required this.isTying,
  });

  final int inning;
  final InningHalf? half;
  final String teamCode;
  final String description;

  /// 이 득점 뒤의 점수.
  final int homeScore;
  final int awayScore;

  /// 득점으로 리드한 팀이 바뀌었는지.
  final bool isReversal;

  /// 득점으로 동점이 됐는지.
  final bool isTying;

  /// 점수 앞 강조 글자. `역전`, `동점`, 없으면 null.
  String? get tag => isReversal
      ? '역전'
      : isTying
      ? '동점'
      : null;

  /// 이닝 칸 윗줄 숫자. 예: `6`
  String get inningNumberText => '$inning';

  /// 이닝 칸 아랫줄 초·말. 모르면 빈 문자열.
  String get halfText => half?.label ?? '';

  /// 그 뒤 점수, 원정:홈 순서 (KAN-179 예상도 full/04). 예: `3:4`
  String get scoreText => '$awayScore:$homeScore';

  /// 설명 아래 줄. 예: `점수 3:4`
  String get scoreLine => '점수 $scoreText';

  @override
  List<Object?> get props => [
    inning,
    half,
    teamCode,
    description,
    homeScore,
    awayScore,
    isReversal,
    isTying,
  ];
}
