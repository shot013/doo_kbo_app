import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/game/domain/entities/season_opener.dart';

import '../../attendance/attendance_test_helpers.dart';

void main() {
  final opener = SeasonOpener.fromGames(2027, [
    testGame(
      'a',
      date: '2027-03-27',
      home: 'OB',
      homeName: '두산 베어스',
      away: 'LG',
      awayName: 'LG 트윈스',
    ),
    testGame(
      'b',
      date: '2027-03-27',
      home: 'HH',
      homeName: '한화 이글스',
      away: 'SK',
      awayName: 'SSG 랜더스',
    ),
    testGame('c', date: '2027-03-28'),
  ])!;

  test('keeps only the opening day games', () {
    expect(opener.date, '2027-03-27');
    expect(opener.games.map((g) => g.id), ['a', 'b']);
  });

  test('counts down to opening day', () {
    expect(opener.dDayText('2026-12-01'), 'D-116');
    expect(opener.dDayText('2027-03-27'), 'D-DAY');
    expect(opener.dDayText('2027-03-28'), isNull);
  });

  test('shows the favorite team opener or the game count', () {
    expect(opener.matchupText('LG'), '3.27 (토) LG vs 두산');
    expect(opener.matchupText('KT'), '3.27 (토) 개막전 2경기');
  });

  test('no schedule is null', () {
    expect(SeasonOpener.fromGames(2027, const []), isNull);
  });
}
