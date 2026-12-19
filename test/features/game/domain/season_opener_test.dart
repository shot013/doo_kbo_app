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

  test('hero lines name the favorite team opener (KAN-179)', () {
    expect(opener.heroDateTime('LG'), startsWith('03.27 (토)'));
    expect(opener.heroCaption('LG'), '개막전 · 잠실 두산전');
    expect(opener.heroCaption('KT'), '개막전 2경기');
    expect(opener.heroCaption(null), '개막전 2경기');
    final noStadium = SeasonOpener.fromGames(2027, [
      testGame('a', date: '2027-03-27', stadium: null),
    ])!;
    expect(noStadium.heroCaption('LG'), '개막전 · 두산전');
  });

  test('no schedule is null', () {
    expect(SeasonOpener.fromGames(2027, const []), isNull);
  });

  group('opening prep (KAN-174)', () {
    test('starts on January 1 of the season year until opening day', () {
      expect(opener.isOpeningPrep('2026-12-31'), isFalse);
      expect(opener.isOpeningPrep('2027-01-01'), isTrue);
      expect(opener.isOpeningPrep('2027-03-27'), isTrue);
      expect(opener.isOpeningPrep('2027-03-28'), isFalse);
      expect(isOpeningPrepSeason('2026-12-31', 2027), isFalse);
      expect(isOpeningPrepSeason('2027-01-01', 2027), isTrue);
    });

    test('countdown title changes on opening day', () {
      expect(opener.countdownTitle('2027-01-01'), '2027 시즌 개막까지');
      expect(opener.countdownTitle('2027-03-27'), '2027 시즌 개막');
    });

    test('date label uses two digit months', () {
      expect(opener.dateLabel, '03.27 (토)');
    });

    test('caption puts the favorite team first with the stadium', () {
      expect(opener.countdownCaption('LG'), 'LG vs 두산 · 잠실');
      expect(opener.countdownCaption('OB'), '두산 vs LG · 잠실');
      expect(opener.countdownCaption('KT'), '개막전 2경기');
      expect(opener.countdownCaption(null), '개막전 2경기');
    });

    test('other games leave out the favorite team game', () {
      expect(opener.isOpeningGame(opener.games.first), isTrue);
      expect(opener.isOpeningGame(testGame('c', date: '2027-03-28')), isFalse);
      expect(opener.gameOf('LG')?.id, 'a');
      expect(opener.gameOf(null), isNull);
      expect(opener.otherGames('LG').map((g) => g.id), ['b']);
      expect(opener.otherGames('KT').map((g) => g.id), ['a', 'b']);
      expect(opener.otherGames(null).map((g) => g.id), ['a', 'b']);
    });
  });
}
