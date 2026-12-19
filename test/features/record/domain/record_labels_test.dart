import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/record/domain/entities/batter_record.dart';
import 'package:jikgwan/features/record/domain/entities/pitcher_record.dart';
import 'package:jikgwan/features/record/domain/entities/record_category.dart';

void main() {
  test('record rows show the short team name', () {
    const batter = BatterRecord(
      rank: 1,
      playerId: 1,
      playerName: '김도영',
      teamCode: 'HT',
      teamName: 'KIA 타이거즈',
      avg: '.347',
      games: 140,
      homeRuns: 38,
      rbi: 109,
    );
    const pitcher = PitcherRecord(
      rank: 1,
      playerId: 2,
      playerName: '쿠에바스',
      teamCode: 'KT',
      teamName: 'kt wiz',
      era: '3.11',
      games: 30,
      wins: 12,
      losses: 7,
      saves: 0,
    );
    expect(batter.teamVisibleName, 'KIA');
    expect(pitcher.teamVisibleName, 'KT');
  });

  test('record categories name their tab and ranking', () {
    expect(RecordCategory.batting.tabLabel, '타자');
    expect(RecordCategory.batting.rankingTitle, '타율 순위');
    expect(RecordCategory.pitching.tabLabel, '투수');
    expect(RecordCategory.pitching.rankingTitle, '평균자책 순위');
  });
}
