import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/player/domain/entities/player_monthly_chart.dart';
import 'package:jikgwan/features/player/domain/entities/player_monthly_stat.dart';

const _labels = ['3~4월', '5월', '6월', '7월', '8월', '9~10월'];
const _months = [
  [3, 4],
  [5],
  [6],
  [7],
  [8],
  [9, 10],
];

/// (경기, 타수, 안타) 여섯 칸.
List<PlayerMonthlyBattingStat> _batting(List<(int, int, int)> rows) => [
  for (final (i, (games, atBats, hits)) in rows.indexed)
    PlayerMonthlyBattingStat(
      months: _months[i],
      label: _labels[i],
      games: games,
      atBats: atBats,
      hits: hits,
      avg: atBats == 0 ? null : (hits / atBats).toStringAsFixed(3),
      lowSample: games > 0 && atBats < 20,
    ),
];

/// (경기, 아웃, 자책) 여섯 칸.
List<PlayerMonthlyPitchingStat> _pitching(List<(int, int, int)> rows) => [
  for (final (i, (games, outs, earnedRuns)) in rows.indexed)
    PlayerMonthlyPitchingStat(
      months: _months[i],
      label: _labels[i],
      games: games,
      inningsPitched: '${outs ~/ 3}.${outs % 3}',
      earnedRuns: earnedRuns,
      era: outs == 0 ? null : (earnedRuns * 27 / outs).toStringAsFixed(2),
      lowSample: games > 0 && outs < 15,
    ),
];

final _afterSeason = DateTime.utc(2026, 12, 19);

void main() {
  test('월별 기록이 없으면 카드를 숨긴다(null)', () {
    expect(
      PlayerMonthlyChart.build(
        stats: const [],
        isPitching: false,
        seasonYear: 2026,
        seasonValueText: '0.312',
        now: _afterSeason,
      ),
      isNull,
    );
  });

  test('제목, 제목 옆 글자, 시즌 범례', () {
    final chart = PlayerMonthlyChart.build(
      stats: _pitching(List.filled(6, (5, 84, 10))),
      isPitching: true,
      seasonYear: 2026,
      seasonValueText: '3.42',
      now: _afterSeason,
    )!;
    expect(chart.title, '월별 평균자책');
    expect(chart.headerNote, '낮을수록 좋아요 · 정규시즌');
    expect(chart.legend, const [
      MonthlyChartLegend(MonthlyChartLegendMark.seasonLine, '시즌 3.42'),
    ]);
  });

  test('타자는 제목 옆에 정규시즌만, 시즌 타율은 앞 0을 뗀다', () {
    final chart = PlayerMonthlyChart.build(
      stats: _batting(List.filled(6, (20, 80, 24))),
      isPitching: false,
      seasonYear: 2026,
      seasonValueText: '0.312',
      now: _afterSeason,
    )!;
    expect(chart.headerNote, '정규시즌');
    expect(chart.legend.map((item) => item.text), ['시즌 .312']);
  });

  test('처음에는 값이 있는 가장 최근 달이 골라져 있고 그 달 숫자가 보인다 (A5)', () {
    final chart = PlayerMonthlyChart.build(
      stats: _batting([
        (20, 80, 24),
        (22, 84, 21),
        (23, 87, 31),
        (0, 0, 0),
        (0, 0, 0),
        (0, 0, 0),
      ]),
      isPitching: false,
      seasonYear: 2026,
      seasonValueText: '0.290',
      // 한국 시간 7월 15일. 7월은 출전 없음, 8월부터는 아직 오지 않은 달.
      now: DateTime.utc(2026, 7, 15),
    )!;
    expect(chart.initialSelection, 2);
    expect(chart.selectedMonth(2), '6월');
    expect(chart.selectedDetail(2), '87타수 31안타');
  });

  test('값이 있는 달이 없으면 아직 오지 않은 달 앞의 마지막 칸을 고른다', () {
    final chart = PlayerMonthlyChart.build(
      stats: _batting([
        (0, 0, 0),
        (3, 0, 0),
        (0, 0, 0),
        (0, 0, 0),
        (0, 0, 0),
        (0, 0, 0),
      ]),
      isPitching: false,
      seasonYear: 2026,
      seasonValueText: '-',
      now: DateTime.utc(2026, 5, 20),
    )!;
    expect(chart.initialSelection, 1);
    expect(chart.selectedDetail(1), '3경기 · 타수 없음');
  });

  test('시즌 값이 "-"면 점선과 시즌 값을 그리지 않는다', () {
    final chart = PlayerMonthlyChart.build(
      stats: _batting(List.filled(6, (20, 80, 24))),
      isPitching: false,
      seasonYear: 2026,
      seasonValueText: '-',
      now: _afterSeason,
    )!;
    expect(chart.legend, isEmpty);
    expect(chart.seasonPosition, isNull);
  });

  test('값이 없는 칸을 아직 경기 전, 출전 없음, 타수 없음으로 나눈다', () {
    final chart = PlayerMonthlyChart.build(
      stats: _batting([
        (20, 80, 24),
        (0, 0, 0),
        (6, 0, 0),
        (0, 0, 0),
        (0, 0, 0),
        (0, 0, 0),
      ]),
      isPitching: false,
      seasonYear: 2026,
      seasonValueText: '0.300',
      // 한국 시간 6월 15일. 7월부터는 아직 오지 않은 달.
      now: DateTime.utc(2026, 6, 14, 16),
    )!;
    expect(chart.points.map((point) => point.state), [
      MonthlyChartState.value,
      MonthlyChartState.noGames,
      MonthlyChartState.noRecord,
      MonthlyChartState.upcoming,
      MonthlyChartState.upcoming,
      MonthlyChartState.upcoming,
    ]);
    expect(chart.selectedDetail(1), '출전 기록이 없어요');
    expect(chart.selectedDetail(2), '6경기 · 타수 없음');
    expect(chart.selectedDetail(3), '아직 경기 전이에요');
    expect(chart.semanticsLabel(2), '6월, 6경기, 타수 없음');
    expect(chart.semanticsLabel(3), '7월, 아직 경기 전');
  });

  test('시즌이 끝났으면 출전 없는 달은 모두 출전 없음이다', () {
    final chart = PlayerMonthlyChart.build(
      stats: _batting([
        (0, 0, 0),
        (0, 0, 0),
        (0, 0, 0),
        (0, 0, 0),
        (0, 0, 0),
        (9, 7, 2),
      ]),
      isPitching: false,
      seasonYear: 2026,
      seasonValueText: '0.286',
      now: DateTime.utc(2027, 2, 1),
    )!;
    expect(
      chart.points.take(5).map((point) => point.state),
      everyElement(MonthlyChartState.noGames),
    );
    expect(chart.connectsToNext(4), isFalse);
  });

  test('값이 있는 이웃끼리만 잇고, 표본 적은 달로 가는 선은 점선', () {
    final chart = PlayerMonthlyChart.build(
      stats: _batting([
        (5, 15, 6),
        (20, 80, 20),
        (0, 0, 0),
        (0, 0, 0),
        (21, 70, 19),
        (18, 61, 16),
      ]),
      isPitching: false,
      seasonYear: 2026,
      seasonValueText: '0.268',
      now: _afterSeason,
    )!;
    expect(chart.points.first.hollow, isTrue);
    expect(chart.connectsToNext(0), isTrue);
    expect(chart.dottedToNext(0), isTrue);
    expect(chart.connectsToNext(1), isFalse);
    expect(chart.connectsToNext(3), isFalse);
    expect(chart.connectsToNext(4), isTrue);
    expect(chart.dottedToNext(4), isFalse);
    expect(chart.selectedDetail(0), '15타수 6안타 · 타수 적음');
    expect(chart.legend.map((item) => item.mark), [
      MonthlyChartLegendMark.seasonLine,
      MonthlyChartLegendMark.hollowDot,
    ]);
    expect(chart.legend[1].text, '타수 적은 달');
    expect(chart.semanticsLabel(0), '3~4월, 타율 0.400, 15타수 6안타, 타수가 적은 달');
  });

  test('세로 범위는 가장 작은 값이 아래 끝, 가장 큰 값이 위 끝', () {
    final chart = PlayerMonthlyChart.build(
      stats: _batting([
        (24, 100, 28),
        (22, 100, 34),
        (23, 100, 30),
        (23, 100, 36),
        (21, 100, 30),
        (18, 100, 29),
      ]),
      isPitching: false,
      seasonYear: 2026,
      seasonValueText: '0.312',
      now: _afterSeason,
    )!;
    expect(chart.points[0].position, 0);
    expect(chart.points[3].position, 1);
    expect(chart.seasonPosition, closeTo(0.4, 1e-9));
  });

  test('값이 모두 비슷하면 최소 폭(타율 0.060)을 둔다', () {
    final chart = PlayerMonthlyChart.build(
      stats: _batting([
        (24, 1000, 300),
        (22, 1000, 301),
        (23, 1000, 302),
        (23, 1000, 300),
        (21, 1000, 301),
        (18, 1000, 300),
      ]),
      isPitching: false,
      seasonYear: 2026,
      seasonValueText: '0.301',
      now: _afterSeason,
    )!;
    final positions = [for (final point in chart.points) point.position!];
    expect(positions.reduce((a, b) => a > b ? a : b), lessThan(0.6));
    expect(positions.reduce((a, b) => a < b ? a : b), greaterThan(0.4));
  });

  test('평균자책이 한도(9.00과 시즌 값 2배 중 큰 값)를 넘으면 맨 위 세모', () {
    final chart = PlayerMonthlyChart.build(
      stats: _pitching([
        (5, 85, 11),
        (5, 84, 9),
        (4, 5, 5),
        (5, 85, 5),
        (5, 81, 11),
        (4, 69, 14),
      ]),
      isPitching: true,
      seasonYear: 2026,
      seasonValueText: '4.15',
      now: _afterSeason,
    )!;
    final june = chart.points[2];
    expect(june.stat.valueText, '27.00');
    expect(june.overflow, isTrue);
    expect(june.hollow, isTrue);
    expect(june.position, 1);
    expect(june.labelAbove, isTrue);
    expect(chart.dottedToNext(1), isTrue);
    expect(chart.dottedToNext(2), isTrue);
    expect(chart.dottedToNext(3), isFalse);
    expect(chart.legend.map((item) => item.text), [
      '시즌 4.15',
      '이닝 적은 달',
      '9.00 넘는 달',
    ]);
    expect(june.stat.valueLabel, '27.00');
    expect(chart.selectedDetail(2), '1²⁄₃이닝 5자책 · 이닝 적음');
    expect(chart.semanticsLabel(3), '7월, 평균자책 1.59, 28과 3분의 1이닝 5자책');
  });

  test('표본이 충분한데 값이 튀면 넘는 달 범례만 붙는다', () {
    final chart = PlayerMonthlyChart.build(
      stats: _pitching([
        (5, 85, 11),
        (5, 60, 30),
        (5, 84, 9),
        (5, 85, 5),
        (5, 81, 11),
        (4, 69, 14),
      ]),
      isPitching: true,
      seasonYear: 2026,
      seasonValueText: '4.15',
      now: _afterSeason,
    )!;
    expect(chart.points[1].overflow, isTrue);
    expect(chart.points[1].hollow, isFalse);
    expect(chart.legend.map((item) => item.mark), [
      MonthlyChartLegendMark.seasonLine,
      MonthlyChartLegendMark.triangle,
    ]);
    expect(chart.selectedDetail(1), '20이닝 30자책');
  });

  test('값 글자는 양옆 평균보다 크거나 같으면 위, 작으면 아래, 혼자면 위', () {
    final chart = PlayerMonthlyChart.build(
      stats: _batting([
        (24, 1000, 287),
        (22, 1000, 341),
        (23, 1000, 298),
        (0, 0, 0),
        (21, 1000, 301),
        (0, 0, 0),
      ]),
      isPitching: false,
      seasonYear: 2026,
      seasonValueText: '0.312',
      now: _afterSeason,
    )!;
    expect(chart.points.map((point) => point.labelAbove).take(3), [
      false,
      true,
      false,
    ]);
    expect(chart.points[4].labelAbove, isTrue);
  });
}
