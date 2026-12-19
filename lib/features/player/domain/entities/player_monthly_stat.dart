import 'package:equatable/equatable.dart';

import '../../../../core/utils/innings_label.dart';
import '../../../../core/utils/rate_label.dart';

/// 선수 상세 월별 그래프의 한 칸(KAN-177). 서버(KAN-176)가 늘 여섯 칸
/// (`3~4월`, `5월`, `6월`, `7월`, `8월`, `9~10월`)을 주고, 그 시즌 출전이
/// 하나도 없으면 빈 배열을 준다.
sealed class PlayerMonthlyStat extends Equatable {
  const PlayerMonthlyStat({
    required this.months,
    required this.label,
    required this.games,
    required this.lowSample,
  });

  final List<int> months;
  final String label;
  final int games;

  /// 출전했지만 표본이 적은 칸(타자 20타수, 투수 5이닝 미만). 서버가 판단한다.
  final bool lowSample;

  /// 타율 또는 평균자책 문자열. 출전이 없거나 타수·아웃이 0이면 null.
  String? get valueText;

  /// 그래프 점 옆 글자. 타율은 앞의 0을 뗀다. 예: `.287`, `3.12`.
  String? get valueLabel => valueText;

  /// 값 이름. 예: `타율`, `평균자책`.
  String get valueName;

  /// 그 달의 기록 근거. 예: `87타수 31안타`, `28⅓이닝 · 7자책`.
  String get basis;

  /// [basis]를 화면 읽기 프로그램이 읽을 말로. 예: `28과 3분의 1이닝 7자책`.
  String get spokenBasis => basis;

  /// 경기는 나왔지만 값이 없는 칸의 설명. 예: `타수 없음`.
  String get emptyBasis;

  double? get value {
    final text = valueText;
    return text == null ? null : double.tryParse(text);
  }

  /// 그래프 밑 줄에 보일 근거. 예: `23경기 · 87타수 31안타`.
  String get detail => '$games경기 · $basis';

  /// 그래프 아래 고른 달 줄의 숫자(KAN-179 A5). 예: `80타수 23안타`, `4이닝 2자책`.
  String get shortBasis => basis;
}

class PlayerMonthlyBattingStat extends PlayerMonthlyStat {
  const PlayerMonthlyBattingStat({
    required super.months,
    required super.label,
    required super.games,
    required super.lowSample,
    required this.atBats,
    required this.hits,
    required this.avg,
  });

  final int atBats;
  final int hits;
  final String? avg;

  @override
  String? get valueText => avg;

  @override
  String? get valueLabel => avg == null ? null : trimLeadingZero(avg!);

  @override
  String get valueName => '타율';

  @override
  String get basis => '$atBats타수 $hits안타';

  @override
  String get emptyBasis => '타수 없음';

  @override
  List<Object?> get props => [
    months,
    label,
    games,
    lowSample,
    atBats,
    hits,
    avg,
  ];
}

class PlayerMonthlyPitchingStat extends PlayerMonthlyStat {
  const PlayerMonthlyPitchingStat({
    required super.months,
    required super.label,
    required super.games,
    required super.lowSample,
    required this.inningsPitched,
    required this.earnedRuns,
    required this.era,
  });

  /// KBO 표기(`9.2` = 9⅔이닝).
  final String inningsPitched;
  final int earnedRuns;
  final String? era;

  @override
  String? get valueText => era;

  @override
  String get valueName => '평균자책';

  @override
  String get basis => '${formatInnings(inningsPitched)}이닝 · $earnedRuns자책';

  @override
  String get spokenBasis => '${spokenInnings(inningsPitched)}이닝 $earnedRuns자책';

  @override
  String get shortBasis => '${formatInnings(inningsPitched)}이닝 $earnedRuns자책';

  @override
  String get emptyBasis => '이닝 없음';

  @override
  List<Object?> get props => [
    months,
    label,
    games,
    lowSample,
    inningsPitched,
    earnedRuns,
    era,
  ];
}
