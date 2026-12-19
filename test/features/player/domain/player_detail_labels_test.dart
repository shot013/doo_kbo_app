import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/core/constants/player_position.dart';
import 'package:jikgwan/features/player/domain/entities/player_detail.dart';
import 'package:jikgwan/features/player/domain/entities/player_stat_line.dart';
import 'package:jikgwan/features/player/domain/entities/player_vs_batter_stat.dart';
import 'package:jikgwan/features/player/domain/entities/player_vs_pitcher_stat.dart';
import 'package:jikgwan/features/player/domain/entities/player_vs_team_stat.dart';

PlayerDetail _player({
  required PlayerPosition position,
  required List<(String, String)> lines,
  int? seasonYear = 2026,
  List<PlayerVsBatterStat> vsBatterStats = const [],
}) => PlayerDetail(
  id: '1',
  name: '문현빈',
  teamCode: 'HH',
  teamName: '한화 이글스',
  position: position,
  backNumber: 51,
  statLines: [
    for (final (label, value) in lines)
      PlayerStatLine(label: label, value: value),
  ],
  vsTeamStats: const [],
  vsPitcherStats: const [],
  vsBatterStats: vsBatterStats,
  seasonYear: seasonYear,
);

// 서버가 주는 기록 줄 순서 그대로.
const _batterLines = [
  ('타율', '0.312'),
  ('경기', '138'),
  ('타점', '98'),
  ('홈런', '15'),
];
const _pitcherLines = [
  ('평균자책', '2.89'),
  ('경기', '27'),
  ('승', '13'),
  ('패', '5'),
  ('세이브', '0'),
  ('이닝', '156.1'),
  ('탈삼진', '132'),
];

void main() {
  final now = DateTime.utc(2026, 12, 19);

  test('타자 위쪽 면: 큰 타율, 이름 아래 줄, 경기·홈런·타점 순서', () {
    final player = _player(
      position: PlayerPosition.outfielder,
      lines: _batterLines,
    );
    expect(player.teamVisibleName, '한화');
    expect(player.heroStat?.displayValue, '.312');
    expect(player.heroStatCaption(now), '2026 타율');
    expect(player.collapsedStatText, '타율 .312');
    expect(player.heroMeta, '한화 이글스 · 외야수 · No.51');
    expect(player.heroSubStats.map((line) => line.label), ['경기', '홈런', '타점']);
    expect(player.vsTeamTitle, '구단별 안타율');
    expect(player.vsPlayerTabLabel, '상대 투수별');
    expect(player.vsPlayerTitle, '상대 투수별 안타율');
    expect(player.hasVsPlayerStats, isFalse);
  });

  test('투수 위쪽 면: 경기 수는 이름 아래로, 승·패는 한 칸으로', () {
    final player = _player(
      position: PlayerPosition.pitcher,
      lines: _pitcherLines,
      vsBatterStats: const [
        PlayerVsBatterStat(
          batterId: 5,
          batterName: '김도영',
          batterTeamCode: 'HT',
          atBats: 10,
          strikeouts: 3,
          strikeoutRate: '0.300',
        ),
      ],
    );
    expect(player.heroStatCaption(now), '2026 평균자책');
    expect(player.collapsedStatText, '평균자책 2.89');
    expect(player.heroMeta, '한화 이글스 · 투수 · No.51 · 27경기');
    expect(
      player.heroSubStats.map((line) => '${line.label} ${line.displayValue}'),
      ['승패 13승 5패', '세이브 0', '이닝 156⅓', '탈삼진 132'],
    );
    expect(player.vsTeamTitle, '구단별 피안타율');
    expect(player.vsPlayerTabLabel, '상대 타자별');
    expect(player.hasVsPlayerStats, isTrue);
  });

  test('모르는 기록 줄은 받은 순서대로 뒤에 붙는다', () {
    final player = _player(
      position: PlayerPosition.infielder,
      lines: const [
        ('타율', '0.300'),
        ('도루', '11'),
        ('경기', '99'),
        ('출루율', '.370'),
        ('홈런', '6'),
      ],
    );
    expect(player.heroSubStats.map((line) => line.label), [
      '경기',
      '홈런',
      '도루',
      '출루율',
    ]);
  });

  test('시즌 연도가 없으면 오늘 기준 시즌, 기록 줄이 없으면 큰 기록 없음', () {
    final player = _player(
      position: PlayerPosition.catcher,
      lines: const [],
      seasonYear: null,
    );
    expect(player.heroStat, isNull);
    expect(player.heroStatCaption(now), isNull);
    expect(player.collapsedStatText, isNull);
    expect(player.heroSubStats, isEmpty);
  });

  test('상대 기록 줄 글자', () {
    const team = PlayerVsTeamStat(
      teamCode: 'LG',
      teamName: 'LG 트윈스',
      games: 16,
      avg: '0.341',
    );
    expect(team.title, 'LG전');
    expect(team.subtitle, '16경기');
    expect(team.valueText, '.341');

    const pitcher = PlayerVsPitcherStat(
      pitcherId: 1,
      pitcherName: '임찬규',
      pitcherTeamCode: 'LG',
      atBats: 10,
      hits: 4,
      avg: '0.400',
    );
    expect(pitcher.title, 'LG전');
    expect(pitcher.subtitle, '임찬규 · 10타수 4안타');
    expect(pitcher.valueText, '.400');

    const batter = PlayerVsBatterStat(
      batterId: 5,
      batterName: '김도영',
      batterTeamCode: 'HT',
      atBats: 10,
      strikeouts: 3,
      strikeoutRate: '0.300',
    );
    expect(batter.title, 'KIA전');
    expect(batter.subtitle, '김도영 · 10타수 3삼진');
    expect(batter.valueText, '30.0%');
  });
}
