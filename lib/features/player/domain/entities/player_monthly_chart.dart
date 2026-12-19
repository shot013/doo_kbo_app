import 'dart:math' as math;

import 'package:equatable/equatable.dart';

import '../../../../core/utils/rate_label.dart';
import 'player_monthly_stat.dart';

/// 그래프 한 칸의 상태. 값이 없는 칸은 세 가지로 나눠 보인다(리뷰 1차 A).
enum MonthlyChartState {
  /// 값이 있다.
  value,

  /// 그 시즌에서 아직 오지 않은 달. 달 이름만 흐리게 둔다.
  upcoming,

  /// 출전이 없다. 맨 아래에 "–".
  noGames,

  /// 경기는 나왔지만 타수·아웃이 0이라 값이 없다. 맨 아래에 "–".
  noRecord,
}

/// 그래프에 그릴 한 칸. 높이 [position]은 값 띠의 아래 끝 0, 위 끝 1이다.
class MonthlyChartPoint extends Equatable {
  const MonthlyChartPoint({
    required this.stat,
    required this.state,
    required this.position,
    required this.overflow,
    required this.labelAbove,
  });

  final PlayerMonthlyStat stat;
  final MonthlyChartState state;

  /// 값 띠 안의 높이(0~1). 값이 없으면 null.
  final double? position;

  /// 값이 위 끝 한도를 넘어 맨 위에 세모로 붙인 칸.
  final bool overflow;

  /// 값 글자를 점 위에 둘지(아니면 아래).
  final bool labelAbove;

  bool get hasValue => state == MonthlyChartState.value;

  /// 속이 빈 점(또는 빈 세모)으로 그릴 칸.
  bool get hollow => hasValue && stat.lowSample;

  @override
  List<Object?> get props => [stat, state, position, overflow, labelAbove];
}

/// 선수 상세 월별 타율·평균자책 그래프(KAN-177, 확정 예상도 04-spec)의 표시 모델.
/// 세로 범위, 값이 튀는 달, 값 글자 위아래, 안내 문구를 여기서 정하고
/// 위젯은 그리기만 한다.
class PlayerMonthlyChart extends Equatable {
  const PlayerMonthlyChart._({
    required this.isPitching,
    required this.seasonYear,
    required this.seasonValueText,
    required this.seasonPosition,
    required this.ceiling,
    required this.points,
  });

  /// 칸이 비어 있으면(그 시즌 출전 없음) null을 돌려 카드를 숨긴다.
  ///
  /// [seasonValueText]는 시즌 기록 카드의 타율·평균자책(`-`이면 점선을 그리지 않는다).
  /// [now]로 그 시즌의 아직 오지 않은 달을 가린다(한국 시간 기준).
  static PlayerMonthlyChart? build({
    required List<PlayerMonthlyStat> stats,
    required bool isPitching,
    required int seasonYear,
    required String? seasonValueText,
    required DateTime now,
  }) {
    if (stats.isEmpty) return null;

    final seasonValue = seasonValueText == null
        ? null
        : double.tryParse(seasonValueText);
    final today = now.toUtc().add(const Duration(hours: 9));
    final ceiling = isPitching
        ? math.max(9.0, (seasonValue ?? 0) * 2)
        : math.max(0.5, (seasonValue ?? 0) * 1.6);
    final minSpan = isPitching ? 1.2 : 0.06;

    final states = [
      for (final stat in stats) _stateOf(stat, seasonYear, today),
    ];
    final values = [
      for (var i = 0; i < stats.length; i++)
        states[i] == MonthlyChartState.value ? stats[i].value : null,
    ];

    final inRange = [
      for (final value in values)
        if (value != null) math.min(value, ceiling),
      ?seasonValue,
    ];
    var low = inRange.isEmpty ? 0.0 : inRange.reduce(math.min);
    var high = inRange.isEmpty ? minSpan : inRange.reduce(math.max);
    if (high - low < minSpan) {
      final middle = (high + low) / 2;
      low = middle - minSpan / 2;
      high = middle + minSpan / 2;
      if (low < 0) {
        high -= low;
        low = 0;
      }
    }
    double positionOf(double value) =>
        ((math.min(value, ceiling) - low) / (high - low)).clamp(0.0, 1.0);

    final points = <MonthlyChartPoint>[];
    for (var i = 0; i < stats.length; i++) {
      final value = values[i];
      final overflow = value != null && value > ceiling;
      points.add(
        MonthlyChartPoint(
          stat: stats[i],
          state: states[i],
          position: value == null ? null : positionOf(value),
          overflow: overflow,
          labelAbove: value == null || overflow || _isAboveNeighbors(values, i),
        ),
      );
    }

    return PlayerMonthlyChart._(
      isPitching: isPitching,
      seasonYear: seasonYear,
      seasonValueText: seasonValue == null ? null : seasonValueText,
      seasonPosition: seasonValue == null ? null : positionOf(seasonValue),
      ceiling: ceiling,
      points: points,
    );
  }

  final bool isPitching;
  final int seasonYear;

  /// 시즌 값 글자. 없으면 점선과 맨 위 줄의 시즌 값을 그리지 않는다.
  final String? seasonValueText;

  /// 시즌 점선의 높이(0~1).
  final double? seasonPosition;

  /// 값 띠의 위 끝 한도. 넘는 달은 맨 위에 세모로 붙인다.
  final double ceiling;

  final List<MonthlyChartPoint> points;

  String get valueName => isPitching ? '평균자책' : '타율';

  String get title => '월별 $valueName';

  /// 카드 제목 오른쪽 글자 (KAN-179 예상도 player-*). 시즌 연도는 위쪽 면에 있다.
  String get headerNote => isPitching ? '낮을수록 좋아요 · 정규시즌' : '정규시즌';

  /// 처음 열 때 골라 둘 칸 (A5): 값이 있는 가장 최근 달, 없으면 아직 오지 않은
  /// 달 앞의 마지막 칸, 그것도 없으면 첫 칸.
  int get initialSelection {
    final withValue = points.lastIndexWhere((point) => point.hasValue);
    if (withValue >= 0) return withValue;
    final played = points.lastIndexWhere(
      (point) => point.state != MonthlyChartState.upcoming,
    );
    return played >= 0 ? played : 0;
  }

  /// [index]와 다음 칸을 잇는 선이 있는지. 값이 있는 이웃끼리만 잇는다.
  bool connectsToNext(int index) =>
      index + 1 < points.length &&
      points[index].hasValue &&
      points[index + 1].hasValue;

  /// [index]와 다음 칸을 잇는 선을 점선으로 그릴지(표본 적음 또는 값이 튐).
  bool dottedToNext(int index) {
    bool weak(MonthlyChartPoint point) =>
        point.stat.lowSample || point.overflow;
    return weak(points[index]) || weak(points[index + 1]);
  }

  /// 고른 달 줄의 앞 글자(굵게). 예: `9~10월`.
  String selectedMonth(int index) => points[index].stat.label;

  /// 고른 달 줄의 숫자. 예: `80타수 23안타`, `4이닝 2자책 · 이닝 적음`,
  /// 값이 없는 달은 `출전 기록이 없어요`처럼 그 상태.
  String selectedDetail(int index) {
    final point = points[index];
    return switch (point.state) {
      MonthlyChartState.value =>
        point.hollow
            ? '${point.stat.shortBasis} · $_sampleName 적음'
            : point.stat.shortBasis,
      MonthlyChartState.upcoming => '아직 경기 전이에요',
      MonthlyChartState.noGames => '출전 기록이 없어요',
      MonthlyChartState.noRecord =>
        '${point.stat.games}경기 · ${point.stat.emptyBasis}',
    };
  }

  /// 화면 읽기 프로그램이 한 칸씩 읽을 문장.
  String semanticsLabel(int index) {
    final point = points[index];
    final stat = point.stat;
    final text = switch (point.state) {
      MonthlyChartState.value =>
        '${stat.label}, $valueName ${stat.valueText}, ${stat.spokenBasis}',
      MonthlyChartState.upcoming => '${stat.label}, 아직 경기 전',
      MonthlyChartState.noGames => '${stat.label}, 출전 기록 없음',
      MonthlyChartState.noRecord =>
        '${stat.label}, ${stat.games}경기, ${stat.emptyBasis}',
    };
    return point.hollow ? '$text, $_sampleShort 적은 달' : text;
  }

  String get _sampleShort => isPitching ? '이닝이' : '타수가';

  String get _sampleName => isPitching ? '이닝' : '타수';

  /// 위 끝 한도 글자. 예: `.500`, `9.00`.
  String get _ceilingText => isPitching
      ? ceiling.toStringAsFixed(2)
      : ceiling.toStringAsFixed(3).replaceFirst(RegExp(r'^0'), '');

  /// 카드 맨 아래 범례 (A5). 시즌 점선은 시즌 값이 있을 때, 빈 점·세모는 그래프에
  /// 그런 달이 있을 때만. 예: `시즌 .312`, `타수 적은 달`, `.500 넘는 달`.
  List<MonthlyChartLegend> get legend => [
    if (seasonValueText case final season?)
      MonthlyChartLegend(
        MonthlyChartLegendMark.seasonLine,
        '시즌 ${isPitching ? season : trimLeadingZero(season)}',
      ),
    if (points.any((point) => point.hollow))
      MonthlyChartLegend(MonthlyChartLegendMark.hollowDot, '$_sampleName 적은 달'),
    if (points.any((point) => point.overflow))
      MonthlyChartLegend(MonthlyChartLegendMark.triangle, '$_ceilingText 넘는 달'),
  ];

  @override
  List<Object?> get props => [
    isPitching,
    seasonYear,
    seasonValueText,
    seasonPosition,
    ceiling,
    points,
  ];
}

enum MonthlyChartLegendMark { seasonLine, hollowDot, triangle }

class MonthlyChartLegend extends Equatable {
  const MonthlyChartLegend(this.mark, this.text);

  final MonthlyChartLegendMark mark;
  final String text;

  @override
  List<Object?> get props => [mark, text];
}

MonthlyChartState _stateOf(
  PlayerMonthlyStat stat,
  int seasonYear,
  DateTime todayKst,
) {
  if (stat.value != null) return MonthlyChartState.value;
  if (stat.games > 0) return MonthlyChartState.noRecord;
  final notYet =
      seasonYear > todayKst.year ||
      (seasonYear == todayKst.year && stat.months.first > todayKst.month);
  return notYet ? MonthlyChartState.upcoming : MonthlyChartState.noGames;
}

/// 양옆 달 값의 평균보다 크거나 같으면 위, 작으면 아래. 한쪽만 있으면 그 달과 비교, 혼자면 위.
bool _isAboveNeighbors(List<double?> values, int index) {
  final value = values[index]!;
  final neighbors = [
    if (index > 0) ?values[index - 1],
    if (index + 1 < values.length) ?values[index + 1],
  ];
  if (neighbors.isEmpty) return true;
  final average = neighbors.reduce((a, b) => a + b) / neighbors.length;
  return value >= average;
}
