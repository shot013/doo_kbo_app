import 'package:flutter_test/flutter_test.dart';
import 'package:jikgwan/features/game/domain/entities/game_result.dart';
import 'package:jikgwan/features/game_summary/domain/entities/summary_game_list.dart';

GameResult _result(String id, {String home = 'LG', String away = 'OB'}) =>
    GameResult(
      gameId: id,
      gameDate: '2026-04-17',
      stadium: '잠실',
      homeTeamCode: home,
      homeTeamName: home == 'LG' ? 'LG 트윈스' : 'KT 위즈',
      awayTeamCode: away,
      awayTeamName: away == 'OB' ? '두산 베어스' : '삼성 라이온즈',
      homeScore: 5,
      awayScore: 3,
      bestPerformer: null,
      pitchers: const [],
    );

void main() {
  test('chip labels put the away team first and number doubleheaders', () {
    final list = SummaryGameList([
      _result('g2'),
      _result('g1'),
      _result('g3', home: 'KT', away: 'SS'),
    ]);
    expect(list.chipLabel(list.games[2]), '삼성 3:5 KT');
    expect(list.chipLabel(list.games[0]), '두산 3:5 LG (2)');
    expect(list.chipLabel(list.games[1]), '두산 3:5 LG (1)');
  });

  test('dateLabel is the month and day with the weekday', () {
    expect(SummaryGameList([_result('g1')]).dateLabel, '04.17 (금)');
    expect(SummaryGameList(const []).dateLabel, '');
  });
}
