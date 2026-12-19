import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/record/domain/entities/batter_record.dart';
import 'package:jikgwan/features/record/domain/entities/pitcher_record.dart';
import 'package:jikgwan/features/record/domain/entities/season_leaders.dart';

BatterRecord _batter(String name, String avg, int hr, {String team = 'SS'}) =>
    BatterRecord(
      rank: 1,
      playerId: null,
      playerName: name,
      teamCode: team,
      teamName: '삼성 라이온즈',
      avg: avg,
      games: 140,
      homeRuns: hr,
      rbi: 80,
    );

PitcherRecord _pitcher(String name, String era, int wins) => PitcherRecord(
  rank: 1,
  playerId: null,
  playerName: name,
  teamCode: 'HH',
  teamName: '한화 이글스',
  era: era,
  games: 30,
  wins: wins,
  losses: 5,
  saves: 0,
);

void main() {
  test('takes the first for rate stats and the most for counting stats', () {
    final leaders = SeasonLeaders.of(
      batters: [
        _batter('김타율', '0.342', 20),
        _batter('이홈런', '0.301', 41, team: 'HT'),
        _batter('박동률', '0.290', 41),
      ],
      pitchers: [_pitcher('박자책', '2.31', 12), _pitcher('최다승', '3.10', 17)],
    );

    expect(
      leaders.leaders.map((l) => '${l.title}:${l.value}:${l.playerName}'),
      ['타율 1위:.342:김타율', '홈런 1위:41:이홈런', '평균자책 1위:2.31:박자책', '승 1위:17:최다승'],
    );
    expect(leaders.leaders[1].playerLabel, '이홈런 · KIA');
    expect(leaders.leaders.map((l) => l.category), ['타율', '홈런', '평균자책', '승']);
  });

  test('is empty without records', () {
    expect(
      SeasonLeaders.of(batters: const [], pitchers: const []).isEmpty,
      true,
    );
  });
}
